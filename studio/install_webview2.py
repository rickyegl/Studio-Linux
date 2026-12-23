#!/usr/bin/env python3
"""Fetch Microsoft's WebView2 runtime (Studio's sign-in window) from Microsoft and install it in the Wine prefix.
usage: install_webview2.py [version]   (run after `. env.sh`)"""
import base64, hashlib, json, pathlib, subprocess, sys
V = sys.argv[1] if len(sys.argv) > 1 else "144.0.3719.92"
# microsoft-root-2011.pem is Microsoft's own root (sha256 847df6a7...7c61, same as in Wine's trust list); Linux bundles lack it. Used for this API call only.
API = f"https://msedge.api.cdp.microsoft.com/api/v1.1/contents/Browser/namespaces/Default/names/msedge-stable-win-x64/versions/{V}/files?action=GenerateDownloadInfo"
out = pathlib.Path("/opt/rs/dl/webview2.exe"); out.parent.mkdir(parents=True, exist_ok=True)
d = json.loads(subprocess.check_output(["curl", "-fsS", "--retry", "3", "--cacert", str(pathlib.Path(__file__).with_name("microsoft-root-2011.pem")), "-X", "POST", "-H", "Content-Type: application/json", "-d", "", API]))
it = next(x for x in d if x["FileId"] == f"MicrosoftEdge_X64_{V}.exe")
want = base64.b64decode(it["Hashes"]["Sha256"]).hex()
url = it["Url"]
if url.startswith("http://"):   # Microsoft documents the https twins: msedge.b.* -> msedge.sb.*, msedge.f.* -> msedge.sf.*
    url = "https://" + url[7:].replace("msedge.b.", "msedge.sb.", 1).replace("msedge.f.", "msedge.sf.", 1)
subprocess.run(["curl", "-fsS", "--retry", "3", "-o", str(out), url], check=True)
assert hashlib.sha256(out.read_bytes()).hexdigest() == want, "checksum mismatch"
subprocess.run(["wine", "reg", "add", r"HKCU\Software\Wine\AppDefaults\msedgewebview2.exe", "/v", "Version", "/t", "REG_SZ", "/d", "win7", "/f"], check=True)
subprocess.run(["wine", str(out), "--msedgewebview", "--do-not-launch-msedge", "--system-level"], timeout=300)
