"""Scan each file of a folder now (never an older result) and print who flags it."""
import hashlib, json, os, pathlib, sys, time, urllib.error, urllib.request, uuid

API = "https://www.virustotal.com/api/v3"
last = 0.0


def call(method, url, data=None, headers=None):
    global last
    for attempt in range(8):
        time.sleep(max(0, 16 - (time.time() - last)))  # the key allows 4 requests a minute
        last = time.time()
        request = urllib.request.Request(url, data=data, method=method, headers={"x-apikey": os.environ["VT_KEY"], **(headers or {})})
        try:
            with urllib.request.urlopen(request, timeout=900) as response:
                return json.load(response)
        except urllib.error.HTTPError as error:
            if error.code == 404:
                return None
            print("  http", error.code, flush=True)
            if error.code not in (409, 429, 500, 502, 503, 504):
                raise
            time.sleep(60)
        except OSError as error:
            print("  ", type(error).__name__, flush=True)
            time.sleep(30)
    raise SystemExit("VirusTotal does not answer")


def submit(path, digest):
    if call("GET", f"{API}/files/{digest}"):
        return call("POST", f"{API}/files/{digest}/analyse", b"")["data"]["id"]
    target = call("GET", f"{API}/files/upload_url")["data"]
    boundary = uuid.uuid4().hex
    body = (f'--{boundary}\r\nContent-Disposition: form-data; name="file"; filename="{path.name}"\r\n'
            "Content-Type: application/octet-stream\r\n\r\n").encode() + path.read_bytes() + f"\r\n--{boundary}--\r\n".encode()
    return call("POST", target, body, {"Content-Type": f"multipart/form-data; boundary={boundary}"})["data"]["id"]


jobs = []
for path in sorted(pathlib.Path(sys.argv[1]).iterdir()):
    digest = hashlib.sha256(path.read_bytes()).hexdigest()
    try:
        jobs.append((path.name, digest, submit(path, digest)))
        print("sent", path.name, digest, flush=True)
    except Exception as error:
        print("RESULT", path.name, "not sent:", error, flush=True)

end = time.time() + 75 * 60
while jobs and time.time() < end:
    for job in list(jobs):
        name, digest, analysis = job
        report = call("GET", f"{API}/analyses/{analysis}")
        if not report or report["data"]["attributes"]["status"] != "completed":
            continue
        jobs.remove(job)
        results = report["data"]["attributes"]["results"]
        bad = [f"{e}={r['result']}" for e, r in results.items() if r["category"] in ("malicious", "suspicious")]
        done = sum(r["category"] in ("malicious", "suspicious", "undetected", "harmless") for r in results.values())
        k = results.get("Kaspersky", {})
        print(f"RESULT {name} {len(bad)}/{done} {bad} kaspersky={k.get('category')} db={k.get('engine_update')} {digest}", flush=True)
for name, digest, _ in jobs:
    print("RESULT", name, "still pending", digest)
