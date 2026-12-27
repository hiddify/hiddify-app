#!/usr/bin/env python3
"""Generates the config editor's assets from hiddify-sing-box.

Run from the app repo root (or `make config-editor-assets`):

    python3 tool/config_editor/gen_config_editor_assets.py

Reads  hiddify-core/hiddify-sing-box/docs/schema.json (or --schema <file>) and the markdown docs next to it.
       Regenerate the schema with `make schema` in hiddify-sing-box when its options change.
Writes assets/config_editor/config_schema.json      only the Outbound and Endpoint defs and what they use
       assets/config_editor/config_field_docs.json  English labels and descriptions keyed by JSON path

Field keys: `<type>.<path>` for a protocol's own field (`vless.uuid`), `*.<path>` for a shared
one (`*.tls.server_name`). The path is the JSON property names from the outbound or endpoint
object, joined by `.`; array items add no segment. Inside an object picked by its `type` (the V2Ray
transport), the segment names the variant: `*.transport[ws].path`. The app looks a field up as
`<type>.<disc path>`, `<type>.<plain path>`, `*.<disc path>`, `*.<plain path>`.

tool/config_editor/field_docs.manual.json is merged on top, attribute by attribute.
"""

import json
import os
import re
import sys

ROOT = os.getcwd()
SING_BOX = os.path.join(ROOT, "hiddify-core", "hiddify-sing-box")
DOCS = os.path.join(SING_BOX, "docs")
SCHEMA_IN = os.path.join(DOCS, "schema.json")
if "--schema" in sys.argv:  # a schema generated elsewhere: `sing-box schema -o <file>`
    SCHEMA_IN = sys.argv[sys.argv.index("--schema") + 1]
SCHEMA_OUT = os.path.join(ROOT, "assets", "config_editor", "config_schema.json")
DOCS_OUT = os.path.join(ROOT, "assets", "config_editor", "config_field_docs.json")
MANUAL = os.path.join(os.path.dirname(os.path.abspath(__file__)), "field_docs.manual.json")

MAX_DESCRIPTION = 700

# ---------------------------------------------------------------------------------------------
# Schema
# ---------------------------------------------------------------------------------------------


def load_schema():
    with open(SCHEMA_IN, encoding="utf-8") as f:
        return json.load(f)["$defs"]


def collect_refs(node, out):
    if isinstance(node, dict):
        for key, value in node.items():
            if key == "$ref" and isinstance(value, str):
                out.add(value.rsplit("/", 1)[-1])
            else:
                collect_refs(value, out)
    elif isinstance(node, list):
        for value in node:
            collect_refs(value, out)


def trim_schema(defs):
    needed, stack = set(), ["Outbound", "Endpoint"]
    while stack:
        name = stack.pop()
        if name in needed:
            continue
        needed.add(name)
        refs = set()
        collect_refs(defs[name], refs)
        stack.extend(refs - needed)
    return {"$defs": {name: defs[name] for name in sorted(needed)}}


def variants(node):
    """The protocol variants of Outbound or Endpoint, nested oneOfs flattened."""
    for variant in node.get("oneOf", []):
        if "oneOf" in variant and "properties" not in variant:
            yield from variants(variant)
        else:
            yield variant


def variant_type(variant):
    type_node = variant.get("properties", {}).get("type", {})
    if "const" in type_node:
        return type_node["const"]
    enum = type_node.get("enum") or []
    return enum[0] if enum else None


def discriminated(nodes, defs):
    """The `type` const of each oneOf branch, or None when the branches are not picked by `type`."""
    result = []
    for branch in nodes:
        branch = resolve(branch, defs)[0]
        const = branch.get("properties", {}).get("type", {}).get("const")
        if not isinstance(const, str):
            return None
        result.append((const, branch))
    return result


def resolve(node, defs):
    names = []
    while isinstance(node, dict) and "$ref" in node:
        name = node["$ref"].rsplit("/", 1)[-1]
        names.append(name)
        node = defs[name]
    return node, names


def plain(path):
    return re.sub(r"\[[^\]]*\]", "", path)


class Walker:
    """Every property path of one protocol, with the variant written in a discriminated segment."""

    def __init__(self, defs):
        self.defs = defs

    def paths(self, variant):
        out = {}
        self.walk(variant, "", out, (), 0)
        out.pop("type", None)
        return out

    def walk(self, node, path, out, stack, depth):
        node, names = resolve(node, self.defs)
        if any(name in stack for name in names) or depth > 8:
            return
        stack = stack + tuple(names)
        if not isinstance(node, dict):
            return
        for key, child in (node.get("properties") or {}).items():
            child_path = f"{path}.{key}" if path else key
            out.setdefault(child_path, child)
            self.walk(child, child_path, out, stack, depth + 1)
        for branch in node.get("anyOf") or []:
            self.walk(branch, path, out, stack, depth + 1)
        one_of = node.get("oneOf") or []
        if one_of:
            picked = discriminated(one_of, self.defs) if path else None
            if picked:
                for const, branch in picked:
                    self.walk(branch, f"{path}[{const}]", out, stack, depth + 1)
                    # the shared form of each field too, for `*.transport.headers`
                out.setdefault(f"{path}.type", {"type": "string"})
            else:
                for branch in one_of:
                    self.walk(branch, path, out, stack, depth + 1)
        if isinstance(node.get("items"), dict):
            self.walk(node["items"], path, out, stack, depth + 1)


def protocol_paths(defs):
    """{type: {"kind": ..., "paths": {disc_path: node}, "required": [...]}}"""
    walker = Walker(defs)
    result = {}
    for kind, def_name in (("outbound", "Outbound"), ("endpoint", "Endpoint")):
        for variant in variants(defs[def_name]):
            type_name = variant_type(variant)
            if not type_name or type_name == "hinvalid":
                continue
            entry = result.setdefault(type_name, {"kind": kind, "paths": {}, "required": set()})
            for path, node in walker.paths(variant).items():
                entry["paths"].setdefault(path, node)
            entry["required"].update(r for r in variant.get("required", []) if r != "type")
    return result


# ---------------------------------------------------------------------------------------------
# Markdown
# ---------------------------------------------------------------------------------------------

DROP_ADMONITION = re.compile(r"deprecated|removed|since|changes in|not recommended|added in", re.I)


def clean(text):
    """Plain English text from a markdown body."""
    lines = text.split("\n")
    out = []
    i = 0
    while i < len(lines):
        line = lines[i]
        stripped = line.strip()
        # code fences
        if stripped.startswith("```"):
            i += 1
            while i < len(lines) and not lines[i].strip().startswith("```"):
                i += 1
            i += 1
            continue
        # admonitions: `!!! kind "title"` with an indented body
        admonition = re.match(r"^(!!!|\?\?\?)\+?\s*(\w+)(?:\s+\"([^\"]*)\")?", stripped)
        if admonition:
            title = admonition.group(3) or ""
            drop = bool(DROP_ADMONITION.search(title)) or admonition.group(2) in ("failure",)
            i += 1
            body = []
            while i < len(lines) and (lines[i].startswith("    ") or not lines[i].strip()):
                body.append(lines[i][4:] if lines[i].startswith("    ") else "")
                i += 1
            if not drop:
                out.extend(body)
            continue
        out.append(line)
        i += 1
    text = "\n".join(out)
    text = re.sub(r"</?(?:a|b|br|i|em|strong|span|div|p|img|sup|sub|code|kbd|details|summary|small|u)\b[^>]*>", "", text)  # HTML, not `<name>`
    text = re.sub(r"==[^=\n]+==", "", text)  # ==Required==, ==Client only==
    text = re.sub(r":material-[\w-]+:", "", text)
    text = re.sub(r"!\[[^\]]*\]\([^)]*\)", "", text)  # images
    text = re.sub(r"\[([^\]]+)\]\([^)]*\)", r"\1", text)  # links
    text = re.sub(r"\[([^\]]+)\]\[[^\]]*\]", r"\1", text)
    text = re.sub(r"(?im)^\s*(only )?(available|supported) since sing-box [\d.]+\.?\s*$", "", text)
    text = re.sub(r"(?i)\bsince sing-box [\d.]+,?\s*", "", text)
    text = tables_to_lines(text)
    # bullets as lines, other wrapped lines joined
    paragraphs = []
    for block in re.split(r"\n\s*\n", text):
        rows = [r.strip() for r in block.split("\n") if r.strip()]
        if not rows:
            continue
        merged = []
        for row in rows:
            bullet = re.match(r"^[*\-+]\s+(.*)$", row) or re.match(r"^\d+\.\s+(.*)$", row)
            if bullet:
                merged.append("• " + bullet.group(1))
            elif row.startswith("§"):
                merged.append(row[1:])
            elif merged and not merged[-1].startswith("• ") and not merged[-1].endswith(":"):
                merged[-1] += " " + row
            elif merged and merged[-1].startswith("• ") and not row.startswith("• "):
                merged[-1] += " " + row
            else:
                merged.append(row)
        paragraphs.append("\n".join(merged))
    text = "\n".join(p for p in paragraphs if p)
    text = re.sub(r"[ \t]+", " ", text).strip()
    return cap(text)


def split_row(row):
    """The cells of a table row; `\\|` inside a cell is a pipe, not a border."""
    return [c.strip().replace("\\|", "|") for c in re.split(r"(?<!\\)\|", row.strip().strip("|"))]


def is_separator(cells):
    return all(re.fullmatch(r":?-+:?", c) for c in cells if c)


def tables_to_lines(text):
    """A markdown table becomes `value: meaning` lines (marked with § so they stay lines)."""
    lines = text.split("\n")
    out = []
    for i, line in enumerate(lines):
        s = line.strip()
        if s.startswith("|") and s.endswith("|"):
            cells = split_row(s)
            if is_separator(cells):
                continue
            following = lines[i + 1].strip() if i + 1 < len(lines) else ""
            if following.startswith("|") and is_separator(split_row(following)):
                continue  # the header row
            if len(cells) >= 2:
                out.append(f"§{cells[0]}: {cells[-1]}")
                continue
        out.append(line)
    return "\n".join(out)


def cap(text):
    if len(text) <= MAX_DESCRIPTION:
        return text
    cut = text[:MAX_DESCRIPTION]
    end = max(cut.rfind(". "), cut.rfind(".\n"), cut.rfind("\n"))
    if end > MAX_DESCRIPTION // 3:
        return cut[: end + 1].strip()
    return cut.rsplit(" ", 1)[0].strip() + "…"


def read(path):
    with open(path, encoding="utf-8") as f:
        return f.read()


def strip_fences(text):
    return re.sub(r"```.*?```", "", text, flags=re.S)


def heading_fields(text):
    """Upstream style: `### Section` then `#### field` with a body. Yields (section, names, body, required)."""
    section = ""
    lines = text.split("\n")
    i = 0
    in_fence = False
    current = None
    body = []

    def flush():
        if current is not None:
            raw = "\n".join(body)
            yield current[0], current[1], raw

    results = []
    for line in lines:
        if line.strip().startswith("```"):
            in_fence = not in_fence
        heading = None if in_fence else re.match(r"^(#{1,6})\s+(.*?)\s*$", line)
        if heading:
            results.extend(flush())
            current = None
            body = []
            level = len(heading.group(1))
            title = heading.group(2)
            if level <= 3:
                section = title
            elif level == 4:
                names = split_names(title)
                if names:
                    current = (section, names)
            continue
        if current is not None:
            body.append(line)
    results.extend(flush())
    for section, names, raw in results:
        required = "==Required==" in raw
        yield section, names, clean(raw), required


def split_names(title):
    title = title.replace("`", "").strip()
    names = [n.strip() for n in title.split(",")]
    if all(re.fullmatch(r"[A-Za-z_][\w.\-]*", n) for n in names):
        return names
    return []


def table_fields(text):
    """Hiddify style: tables whose first column is `Field`. Yields (heading, names, meaning, required)."""
    heading = ""
    in_fence = False
    header = None
    previous = ""
    for line in text.split("\n"):
        s, previous = line.strip(), previous
        blank_before = not previous
        previous = line.strip()
        if s.startswith("```"):
            in_fence = not in_fence
            continue
        if in_fence:
            continue
        h = re.match(r"^(#{2,6})\s+(.*?)\s*$", s)
        if h:
            heading = h.group(2)
            header = None
            continue
        if not (s.startswith("|") and s.endswith("|")):
            header = None
            lead = re.match(r"^`([A-Za-z_][\w.]*)`", s)
            if lead and blank_before:
                heading = f"`{lead.group(1)}`"  # "`xmux` fields (all ranges)." before a table
            continue
        cells = split_row(s)
        if header is None:
            header = [c.lower() for c in cells]
            if not header or header[0] not in ("field", "option", "key"):
                header = ["-"]
            continue
        if header == ["-"] or all(re.fullmatch(r":?-+:?", c) for c in cells if c):
            continue
        names = cell_names(cells[0])
        if not names:
            continue
        meaning = cells[-1]
        default = ""
        if "default" in header:
            idx = header.index("default")
            if idx < len(cells):
                default = cells[idx]
        required = default.strip().lower() == "required" or meaning.lower().startswith("required")
        yield heading, names, clean(meaning), required


def cell_names(cell):
    names = re.findall(r"`([^`]+)`", cell)
    out = []
    # `i1` … `i5`, `s1`–`s4`
    span = re.fullmatch(r"\s*`(\w*?)(\d+)`\s*(?:…|\.\.\.|–|-|to)\s*`\1(\d+)`\s*", cell)
    if span:
        return [f"{span.group(1)}{n}" for n in range(int(span.group(2)), int(span.group(3)) + 1)]
    for name in names:
        if re.fullmatch(r"[A-Za-z_][\w.\-]*", name):
            out.append(name)
    return out


def heading_prefix(heading):
    names = re.findall(r"`([^`]+)`", heading)
    if len(names) == 1 and re.fullmatch(r"[A-Za-z_][\w.]*", names[0]):
        return names[0]
    word = heading.strip().lower()
    if not names and re.fullmatch(r"[a-z_]+", word):
        return word  # `### xmux`
    return None


def first_sentence(text):
    text = strip_fences(text)
    for block in re.split(r"\n\s*\n", text):
        block = block.strip()
        if not block or block.startswith(("#", "[", "|", "!!!", "<", "-", "*", ">")):
            continue
        cleaned = clean(block).replace("\n", " ")
        match = re.match(r"^(.+?[.!?])(\s|$)", cleaned)
        sentence = match.group(1) if match else cleaned
        if len(sentence) > 20:
            return sentence
    return None


# ---------------------------------------------------------------------------------------------
# Doc sources
# ---------------------------------------------------------------------------------------------

# Upstream shared pages: file -> {section title (lowercase, prefix match) -> path prefixes}.
SHARED_UPSTREAM = {
    "configuration/shared/dial.md": {"fields": [""]},
    "configuration/shared/quic.md": {"fields": [""]},
    "configuration/shared/http2.md": {"fields": [""]},
    "configuration/shared/udp-nat.md": {"fields": [""]},
    "configuration/shared/tls.md": {
        "fields": ["tls"],
        "custom tls support": ["tls"],
        "ech fields": ["tls.ech", "tls"],
        "reality fields": ["tls.reality"],
    },
    "configuration/shared/multiplex.md": {"outbound fields": ["multiplex"]},
    "configuration/shared/tcp-brutal.md": {"": ["multiplex.brutal"]},
    "configuration/shared/udp-over-tcp.md": {"fields": ["udp_over_tcp"]},
    "configuration/shared/v2ray-transport.md": {
        "http": ["transport[http]"],
        "websocket": ["transport[ws]"],
        "quic": ["transport[quic]"],
        "grpc": ["transport[grpc]"],
        "httpupgrade": ["transport[httpupgrade]"],
    },
}

# Hiddify pages: path under docs/hiddify/features -> (types or "*", prefixes)
HIDDIFY_PAGES = [
    ("protocols/amneziawg", ["awg"], [""]),
    ("protocols/warp", ["warp"], [""]),
    ("protocols/warp-scanner", ["warp"], ["", "scanner", "noise"]),
    ("protocols/warp-masque", ["masque"], [""]),
    ("protocols/wireguard-hiddify", ["wireguard"], [""]),
    ("protocols/wireguard-legacy", ["wireguard_legacy"], [""]),
    ("protocols/vless-encryption", ["vless"], [""]),
    ("protocols/mieru", ["mieru"], [""]),
    ("protocols/psiphon", ["psiphon"], [""]),
    ("protocols/dnstt", ["dnstt"], [""]),
    ("protocols/masterdns", ["masterdns"], [""]),
    ("protocols/soar", ["soar"], [""]),
    ("protocols/sudoku", ["sudoku"], [""]),
    ("protocols/trusttunnel", ["trusttunnel"], [""]),
    ("protocols/juicity", ["juicity"], [""]),
    ("protocols/shadowquic", ["shadowquic"], [""]),
    ("protocols/gooserelay", ["gooserelay"], [""]),
    ("protocols/call", ["call"], [""]),
    ("protocols/bond", ["bond"], [""]),
    ("protocols/tunnel", ["tunnel_client", "tunnel_server"], [""]),
    ("protocols/ssh", ["ssh"], [""]),
    ("transports/shadowsocks-obfs", ["shadowsocks"], [""]),
    ("groups/balancer", ["balancer"], [""]),
    ("groups/fallback", ["fallback"], [""]),
    ("groups/urltest", ["urltest"], [""]),
    ("proxy-protocol", ["direct"], [""]),
    ("tls-fragment", "*", ["tls_fragment"]),
    ("tls-fragment", "*", ["tls.tls_fragment"]),
    ("tls-tricks", "*", ["tls.tls_tricks", "tls"]),
    ("reality-hiddify", "*", ["tls.reality", "tls"]),
    ("transports/xhttp", "*", ["transport[xhttp]"]),
    ("transports/kcp", "*", ["transport[mkcp]"]),
    ("transports/raw", "*", ["transport[raw]"]),
    ("transports/xdrive", "*", ["transport[xdrive]"]),
    ("transports/grpc-custom-path", "*", ["transport[grpc]"]),
    ("transports/finalmask", "*", ["finalmask"]),
    ("transports/rmux", "*", ["multiplex"]),
    ("transports/multiplex-hiddify", "*", ["multiplex"]),
    # the AWG and noise objects of other protocols, described on their own pages
    ("protocols/amneziawg", ["warp", "wireguard"], ["awg"]),
    ("protocols/warp", ["wireguard", "awg"], ["noise"]),
]

# Hiddify page per protocol type, preferred over the upstream page.
HIDDIFY_PROTOCOL_DOC = {
    "awg": "features/protocols/amneziawg",
    "warp": "features/protocols/warp",
    "masque": "features/protocols/warp-masque",
    "wireguard": "features/protocols/wireguard-hiddify",
    "wireguard_legacy": "features/protocols/wireguard-legacy",
    "mieru": "features/protocols/mieru",
    "psiphon": "features/protocols/psiphon",
    "dnstt": "features/protocols/dnstt",
    "masterdns": "features/protocols/masterdns",
    "soar": "features/protocols/soar",
    "sudoku": "features/protocols/sudoku",
    "trusttunnel": "features/protocols/trusttunnel",
    "juicity": "features/protocols/juicity",
    "shadowquic": "features/protocols/shadowquic",
    "gooserelay": "features/protocols/gooserelay",
    "call": "features/protocols/call",
    "bond": "features/protocols/bond",
    "tunnel_client": "features/protocols/tunnel",
    "tunnel_server": "features/protocols/tunnel",
    "ssh": "features/protocols/ssh",
    "sstp-client": "features/protocols/sstp",
    "balancer": "features/groups/balancer",
    "fallback": "features/groups/fallback",
}

PROTOCOL_LABELS = {
    "anytls": "AnyTLS", "balancer": "Balancer", "block": "Block", "bond": "Bond", "bridge": "Bridge",
    "call": "Call tunnel", "direct": "Direct", "dnstt": "DNSTT", "fallback": "Fallback",
    "gooserelay": "GooseRelay", "http": "HTTP", "hysteria": "Hysteria", "hysteria2": "Hysteria2",
    "masque": "WARP MASQUE", "masterdns": "MasterDNS", "mieru": "Mieru", "naive": "NaïveProxy",
    "psiphon": "Psiphon", "selector": "Selector", "shadowsocks": "Shadowsocks", "shadowtls": "ShadowTLS",
    "snell": "Snell", "socks": "SOCKS", "ssh": "SSH", "sudoku": "Sudoku", "tailcat": "Tailcat",
    "tor": "Tor", "trojan": "Trojan", "trusttunnel": "TrustTunnel", "tuic": "TUIC", "juicity": "Juicity", "shadowquic": "ShadowQUIC", "urltest": "URLTest",
    "vless": "VLESS", "vmess": "VMess", "wireguard_legacy": "WireGuard (legacy)", "xray": "Xray",
    "soar": "Soar", "awg": "AmneziaWG", "masque-client": "MASQUE client", "masque-server": "MASQUE server",
    "openconnect": "OpenConnect", "openvpn-client": "OpenVPN", "openvpn-server": "OpenVPN server",
    "ikev2-client": "IKEv2", "ikev2-server": "IKEv2 server",
    "sstp-client": "SSTP", "sstp-server": "SSTP server",
    "tailscale": "Tailscale", "tunnel_client": "Tunnel client", "tunnel_server": "Tunnel server",
    "warp": "WARP", "wireguard": "WireGuard",
}

# One sentence for the protocols whose page has no prose to take it from.
PROTOCOL_DESCRIPTIONS = {
    "anytls": "A TLS proxy that pads its traffic so the packet sizes inside TLS do not give it away.",
    "block": "Drops every connection sent to it.",
    "bridge": "Joins two outbounds, so traffic from one is carried by the other.",
    "direct": "Sends traffic straight to the destination, without a proxy.",
    "http": "An HTTP CONNECT proxy, optionally over TLS.",
    "hysteria": "A QUIC-based proxy for lossy, slow networks, the first version of Hysteria.",
    "hysteria2": "A fast QUIC-based proxy built for lossy networks, with optional Salamander obfuscation.",
    "naive": "NaïveProxy: proxy traffic as HTTP/2 or HTTP/3 with Chrome's own network stack, so it looks like a browser.",
    "selector": "A group that uses the proxy you pick by hand.",
    "shadowsocks": "A light encrypted proxy; the 2022 ciphers are the safest choice.",
    "shadowtls": "Hides another proxy behind a real TLS handshake with a trusted website.",
    "snell": "The Snell proxy protocol from Surge.",
    "socks": "A SOCKS4 or SOCKS5 proxy. Not encrypted.",
    "tailcat": "A Tailcat proxy client.",
    "tor": "Connects through the Tor network.",
    "trojan": "A proxy that looks like an ordinary HTTPS server to anyone without the password.",
    "tuic": "A QUIC-based proxy with low latency and native UDP.",
    "urltest": "A group that tests its proxies and uses the fastest one.",
    "vless": "A light proxy protocol from Xray, used with TLS or REALITY and transports such as WebSocket, gRPC and XHTTP.",
    "vmess": "The V2Ray proxy protocol, with its own encryption.",
    "xray": "Runs an outbound written in Xray's own JSON format.",
    "masque-client": "A MASQUE client: proxy IP traffic over HTTP/3 to a MASQUE server.",
    "masque-server": "A MASQUE server.",
    "openconnect": "Connects to an OpenConnect or Cisco AnyConnect VPN server.",
    "openvpn-client": "Connects to an OpenVPN server.",
    "openvpn-server": "An OpenVPN server.",
    "ikev2-client": "Connects to an IKEv2/IPsec VPN server with a pre-shared key, a username and password, or certificates.",
    "ikev2-server": "An IKEv2/IPsec server.",
    "tailscale": "Joins a Tailscale network.",
    "tunnel_server": "The public server side of a reverse tunnel.",
    "ssh": "Connects through an SSH server, as `ssh -D` does, with a password or a private key.",
    "mieru": "A fully encrypted proxy with random padding and no fixed pattern, over TCP or UDP port ranges.",
    "trusttunnel": "Carries traffic as HTTP CONNECT streams over HTTP/2 or HTTP/3, like ordinary web traffic.",
    "wireguard_legacy": "The old WireGuard outbound format, kept so old configs still load. New configs use the WireGuard endpoint.",
    "wireguard": "A WireGuard VPN tunnel, with Hiddify's noise packets and MTU discovery.",
}


# ---------------------------------------------------------------------------------------------
# Building the field docs
# ---------------------------------------------------------------------------------------------


class Docs:
    def __init__(self, protocols):
        self.protocols = protocols
        self.shared_paths = set()
        for entry in protocols.values():
            self.shared_paths.update(entry["paths"])
        self.fields = {}
        self.unresolved = []

    def put(self, key, description, required, source, override):
        entry = self.fields.get(key)
        if entry is not None and not override:
            if required:
                entry["required"] = True
            return
        if description and re.fullmatch(r"(?is)(see|\S+ configuration, see) .{0,80}", description):
            description = ""  # only a link to another page
        new = {}
        if description:
            new["description"] = description
        elif entry and entry.get("description"):
            new["description"] = entry["description"]
        if required or (entry and entry.get("required")):
            new["required"] = True
        if new:
            self.fields[key] = new

    def resolve(self, scope_paths, prefixes, hint, name):
        candidates = []
        for prefix in prefixes:
            if prefix and name.startswith(plain(prefix) + "."):
                candidates.append(prefix + name[len(plain(prefix)):])
            parts = [p for p in (prefix, hint, name) if p]
            candidates.append(".".join(parts))
            if hint:
                candidates.append(".".join(p for p in (prefix, name) if p))
        plains = {plain(p) for p in scope_paths}
        for candidate in candidates:
            if candidate in scope_paths or candidate in plains:
                return candidate
        tail = "." + ".".join(p for p in (hint, name) if p)
        matches = {
            p for p in set(scope_paths) | plains
            if p.endswith(tail) and any(p.startswith(pre + ".") or (pre and p.startswith(pre + "[")) for pre in prefixes if pre)
        }
        if not matches and "" in prefixes:
            matches = {p for p in set(scope_paths) | plains if p.endswith(tail)}
        if len(matches) == 1:
            return matches.pop()
        return None

    def add(self, types, prefixes, hint, names, description, required, source, override):
        for name in names:
            if types == "*":
                path = self.resolve(self.shared_paths, prefixes, hint, name)
                if path is None:
                    self.unresolved.append(f"{source}: {'.'.join(p for p in (prefixes[0], hint, name) if p)}")
                    continue
                key_path = path if "[" in "".join(prefixes) or "[" in (hint or "") else plain(path)
                self.put("*." + key_path, description, required, source, override)
            else:
                found = False
                for type_name in types:
                    entry = self.protocols.get(type_name)
                    if entry is None:
                        continue
                    path = self.resolve(entry["paths"], prefixes, hint, name)
                    if path is None:
                        continue
                    found = True
                    self.put(f"{type_name}.{path}", description, required, source, override)
                if not found and "" in prefixes:
                    self.unresolved.append(f"{source}: {'/'.join(types)}.{'.'.join(p for p in (hint, name) if p)}")


def build_docs(protocols):
    docs = Docs(protocols)

    # 1. upstream protocol pages
    for kind in ("outbound", "endpoint"):
        folder = os.path.join(DOCS, "configuration", kind)
        for file in sorted(os.listdir(folder)):
            if not file.endswith(".md") or file.endswith(".zh.md") or file == "index.md":
                continue
            type_name = file[:-3]
            if kind == "outbound" and type_name == "wireguard":
                type_name = "wireguard_legacy"
            if type_name not in protocols:
                continue
            for section, names, body, required in heading_fields(read(os.path.join(folder, file))):
                if section.lower().startswith(("structure", "dial fields")):
                    continue
                docs.add([type_name], [""], None, names, body, required, f"{kind}/{file}", False)

    # 2. upstream shared pages
    for rel, sections in SHARED_UPSTREAM.items():
        text = read(os.path.join(DOCS, rel))
        for section, names, body, required in heading_fields(text):
            prefixes = sections.get(section.lower())
            if prefixes is None:
                for title in sorted(sections, key=len, reverse=True):
                    if section.lower().startswith(title):
                        prefixes = sections[title]
                        break
            if prefixes is None:
                continue
            docs.add("*", prefixes, None, names, body, required, rel, False)

    # 3. Hiddify pages win
    for page, types, prefixes in HIDDIFY_PAGES:
        path = os.path.join(DOCS, "hiddify", "features", page + ".en.md")
        if not os.path.exists(path):
            print(f"warning: missing page {page}", file=sys.stderr)
            continue
        for heading, names, meaning, required in table_fields(read(path)):
            if re.search(r"\binbound\b", heading, re.I):
                continue  # the server side, not what the app edits
            hint = heading_prefix(heading)
            row_types = types
            if hint in protocols:  # "### `tunnel_server` fields"
                if types == "*" or hint not in types:
                    continue
                row_types, hint = [hint], None
            if hint and any(hint == p or hint.startswith(p + ".") for p in prefixes if p):
                hint = None  # the heading names the page's own object
            docs.add(row_types, prefixes, hint, names, meaning, required, page, True)

    # 4. schema required
    for type_name, entry in protocols.items():
        for name in entry["required"]:
            key = f"{type_name}.{name}"
            docs.fields.setdefault(key, {})["required"] = True

    return docs


ACRONYMS = {
    "tls": "TLS", "sni": "SNI", "uuid": "UUID", "alpn": "ALPN", "mtu": "MTU", "dns": "DNS", "ip": "IP",
    "ipv4": "IPv4", "ipv6": "IPv6", "udp": "UDP", "tcp": "TCP", "ech": "ECH", "utls": "uTLS", "quic": "QUIC",
    "grpc": "gRPC", "http": "HTTP", "https": "HTTPS", "url": "URL", "id": "ID", "ttl": "TTL", "warp": "WARP",
    "psk": "PSK", "mptcp": "MPTCP", "rtt": "RTT", "xudp": "XUDP", "kcp": "KCP", "mkcp": "mKCP",
    "xhttp": "XHTTP", "ws": "WS", "api": "API", "sha256": "SHA-256", "ssh": "SSH", "nat": "NAT",
    "cidr": "CIDR", "gso": "GSO", "awg": "AWG", "h2": "HTTP/2", "h3": "HTTP/3", "vhttp": "HTTP version",
    "cdn": "CDN", "sni's": "SNI's", "uot": "UDP over TCP", "s3": "S3", "csd": "CSD", "hip": "HIP",
    "tnc": "TNC", "tncc": "TNCC", "otp": "OTP", "totp": "TOTP", "acme": "ACME", "ntp": "NTP",
    "rx": "RX", "tx": "TX", "pq": "PQ", "ms": "ms", "mbps": "Mbps", "ua": "UA", "os": "OS",
}


def humanize(leaf):
    leaf = re.sub(r"\[[^\]]*\]", "", leaf)
    leaf = re.sub(r"([a-z0-9])([A-Z])", r"\1_\2", leaf)
    words = [w for w in re.split(r"[_\-\s]+", leaf) if w]
    out = []
    for i, word in enumerate(words):
        lower = word.lower()
        if lower in ACRONYMS:
            out.append(ACRONYMS[lower])
        elif i == 0:
            out.append(lower[:1].upper() + lower[1:])
        else:
            out.append(lower)
    return " ".join(out) or leaf


def build_protocols(protocols):
    result = {}
    for type_name, entry in sorted(protocols.items()):
        kind = entry["kind"]
        doc, site, description = None, None, None
        hiddify = HIDDIFY_PROTOCOL_DOC.get(type_name)
        upstream = os.path.join(DOCS, "configuration", kind, type_name + ".md")
        if hiddify and os.path.exists(os.path.join(DOCS, "hiddify", hiddify + ".en.md")):
            doc, site = hiddify, "hiddify"
            description = first_sentence(read(os.path.join(DOCS, "hiddify", hiddify + ".en.md")))
        elif os.path.exists(upstream):
            doc, site = f"configuration/{kind}/{type_name}", "singbox"
            description = first_sentence(read(upstream))
        description = PROTOCOL_DESCRIPTIONS.get(type_name) or description
        item = {"kind": kind, "label": PROTOCOL_LABELS.get(type_name, humanize(type_name))}
        if description:
            item["description"] = description
        if doc:
            item["doc"], item["site"] = doc, site
        result[type_name] = item
    return result


def merge_manual(fields, protocols):
    if not os.path.exists(MANUAL):
        return
    with open(MANUAL, encoding="utf-8") as f:
        manual = json.load(f)
    for section, target in (("fields", fields), ("protocols", protocols)):
        for key, value in manual.get(section, {}).items():
            if key.startswith("_"):
                continue
            target.setdefault(key, {}).update(value)


# Objects that take the fields of another documented object: (from, to), both after `*.` or a type.
INHERIT = [
    ("*.transport[xhttp].", "*.transport[xhttp].download."),
    ("*.tls.", "*.transport[xhttp].download.tls."),
    ("*.tls.", "warp.masque.tls."),
    ("*.tls.", "masque.tls."),
    ("*.", "*.transport[xhttp].download."),
    ("*.transport[xhttp].xmux.", "*.transport[xdrive].xmux."),
]


def inherit(fields, protocols, shared_paths):
    for source, target in INHERIT:
        for key, value in list(fields.items()):
            if not key.startswith(source) or not value.get("description"):
                continue
            rest = key[len(source):]
            new_key = target + rest
            if new_key in fields or not key_resolves(new_key, protocols, shared_paths):
                continue
            fields[new_key] = {k: v for k, v in value.items() if k != "required"}


def lookup_keys(type_name, path):
    keys = [f"{type_name}.{path}", f"{type_name}.{plain(path)}", f"*.{path}", f"*.{plain(path)}"]
    return list(dict.fromkeys(keys))


def key_resolves(key, protocols, shared_paths):
    scope, _, path = key.partition(".")
    if scope == "*":
        return path in shared_paths or path in {plain(p) for p in shared_paths}
    entry = protocols.get(scope)
    if entry is None:
        return False
    return path in entry["paths"] or path in {plain(p) for p in entry["paths"]}


COMMON = [
    "vless", "vmess", "trojan", "shadowsocks", "hysteria2", "tuic", "wireguard", "awg", "warp", "socks",
    "http", "ssh", "naive", "anytls", "mieru",
]


def main():
    if not os.path.exists(SCHEMA_IN):
        sys.exit(f"{SCHEMA_IN} not found: run from the app repo root with the hiddify-core submodule checked out")
    defs = load_schema()
    trimmed = trim_schema(defs)
    os.makedirs(os.path.dirname(SCHEMA_OUT), exist_ok=True)
    with open(SCHEMA_OUT, "w", encoding="utf-8") as f:
        json.dump(trimmed, f, separators=(",", ":"), ensure_ascii=False)

    protocols = protocol_paths(trimmed["$defs"])
    docs = build_docs(protocols)
    fields = docs.fields
    protocol_docs = build_protocols(protocols)
    merge_manual(fields, protocol_docs)

    inherit(fields, protocols, docs.shared_paths)

    # labels for every documented key
    for key, value in fields.items():
        value.setdefault("label", humanize(key.rsplit(".", 1)[-1]))

    bad = [k for k in fields if not key_resolves(k, protocols, docs.shared_paths)]
    for key in bad:
        del fields[key]

    with open(DOCS_OUT, "w", encoding="utf-8") as f:
        json.dump({"fields": fields, "protocols": protocol_docs}, f, indent=1, sort_keys=True, ensure_ascii=False)
        f.write("\n")

    # coverage report
    print(f"wrote {os.path.relpath(SCHEMA_OUT)} ({os.path.getsize(SCHEMA_OUT) // 1024} KB, "
          f"{len(trimmed['$defs'])} defs)")
    print(f"wrote {os.path.relpath(DOCS_OUT)} ({os.path.getsize(DOCS_OUT) // 1024} KB, "
          f"{len(fields)} fields, {len(protocol_docs)} protocols)")
    print("\ncoverage (fields with a description / all fields):")
    verbose = "-v" in sys.argv
    for type_name in sorted(protocols):
        paths = [p for p in protocols[type_name]["paths"] if not p.endswith(".type") or "[" not in p]
        missing = []
        for path in paths:
            if not any(fields.get(k, {}).get("description") for k in lookup_keys(type_name, path)):
                missing.append(path)
        mark = "*" if type_name in COMMON else " "
        print(f" {mark} {type_name:18} {len(paths) - len(missing):4}/{len(paths)}")
        if verbose or (type_name in COMMON and "-q" not in sys.argv):
            top = missing if verbose else [m for m in missing if m.count(".") <= 1]
            if top:
                print("      missing: " + ", ".join(top[:40]) + (" …" if len(top) > 40 else ""))
    if docs.unresolved or bad:
        print("\ndoc keys that did not resolve to a schema property:")
        for item in docs.unresolved:
            print("   " + item)
        for key in bad:
            print("   (manual/generated) " + key)


if __name__ == "__main__":
    main()
