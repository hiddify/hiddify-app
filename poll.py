import json, os, re, time, urllib.request
src = open("scan.py").read().split("\njobs = []")[0]
exec(src)
START = 1798804800  # 2027-01-01 12:00 UTC: older reports are from before the test
todo = [l.split() for l in open("poll.txt")]
end = time.time() + 60 * int(os.environ.get("MINUTES", "20"))
seen = {}
while todo:
    for item in list(todo):
        digest, name = item
        r = call("GET", f"{API}/files/{digest}")
        if not r:
            seen[name] = "no report"; continue
        a = r["data"]["attributes"]; res = a.get("last_analysis_results", {})
        bad = [f"{e}={x['result']}" for e, x in res.items() if x["category"] in ("malicious", "suspicious")]
        k = res.get("Kaspersky", {})
        n = sum(x["category"] in ("malicious", "suspicious", "undetected", "harmless") for x in res.values())
        date = a.get("last_analysis_date", 0)
        seen[name] = f"{len(bad)}/{n} {bad} kaspersky={k.get('category')} db={k.get('engine_update')} scanned={time.strftime('%m-%d %H:%M', time.gmtime(date))} {'NEW' if date >= START else 'OLD'}"
        if date >= START and res:
            todo.remove(item)
    if time.time() > end: break
    time.sleep(60)
for n, s in seen.items(): print("RESULT", n, s)
