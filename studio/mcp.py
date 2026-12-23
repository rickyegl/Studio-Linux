#!/usr/bin/env python3
"""Tiny client for Roblox Studio's own MCP server (StudioMCP.exe) under Wine.
  mcp.py serve                    keep one helper running and answer calls on a local socket
  mcp.py tools                    list tools with their arguments
  mcp.py call TOOL ['{json}']     call one tool; pictures are saved to $RS_OUT (default /tmp/rs-out)
For an MCP client such as Claude Code use mcp-stdio.sh instead."""
import base64, json, os, pathlib, queue, socket, subprocess, sys, threading, time
RS = os.environ.get("RS", "/opt/rs"); SOCK = "/tmp/rs-run/mcp.sock"; OUT = pathlib.Path(os.environ.get("RS_OUT", "/tmp/rs-out"))
class Helper:
    def __init__(s):
        s.p = subprocess.Popen([f"{RS}/scripts/mcp-stdio.sh"], stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=open("/tmp/mcp.err", "w"), text=True, encoding="utf-8")
        s.n = 0; s.wait = {}; s.lock = threading.Lock(); threading.Thread(target=s.read, daemon=True).start()
        s.rpc("initialize", {"protocolVersion": "2025-06-18", "capabilities": {}, "clientInfo": {"name": "studio-linux", "version": "1"}}); s.send({"method": "notifications/initialized"})
    def send(s, m):
        s.p.stdin.write(json.dumps({"jsonrpc": "2.0", **m}) + "\n"); s.p.stdin.flush()
    def read(s):
        for l in s.p.stdout:
            try: m = json.loads(l)
            except ValueError: continue
            q = s.wait.pop(m.get("id"), None)
            if q: q.put(m)
    def rpc(s, method, params=None, t=170):
        q = queue.Queue()
        with s.lock: s.n += 1; i = s.n; s.wait[i] = q; s.send({"id": i, "method": method, "params": params or {}})
        try: return q.get(timeout=t)
        except queue.Empty: return {"error": {"message": f"no answer in {t}s"}}
def serve():
    h = Helper(); pathlib.Path(SOCK).unlink(missing_ok=True); os.umask(0o177)
    srv = socket.socket(socket.AF_UNIX); srv.bind(SOCK); srv.listen(8)
    def one(c):
        with c, c.makefile("rw") as f:
            r = json.loads(f.readline()); f.write(json.dumps(h.rpc(r["method"], r.get("params"))) + "\n"); f.flush()
    while h.p.poll() is None: threading.Thread(target=one, args=(srv.accept()[0],), daemon=True).start()
def ask(method, params=None):
    with socket.socket(socket.AF_UNIX) as c:
        c.connect(SOCK); f = c.makefile("rw"); f.write(json.dumps({"method": method, "params": params or {}}) + "\n"); f.flush(); return json.loads(f.readline())
def main():
    cmd = sys.argv[1] if len(sys.argv) > 1 else "tools"
    if cmd == "serve": return serve()
    if cmd == "tools":
        for t in ask("tools/list").get("result", {}).get("tools", []):
            p = t["inputSchema"].get("properties", {}); req = t["inputSchema"].get("required", [])
            print(t["name"], "|", ", ".join(k + ("*" if k in req else "") for k in p), "|", t.get("description", "").split("\n")[0][:140])
        return
    a = sys.argv[3] if len(sys.argv) > 3 else "{}"
    if a.startswith("@"): a = open(a[1:]).read()
    r = ask("tools/call", {"name": sys.argv[2], "arguments": json.loads(a)}); res = r.get("result", r)
    for c in res.get("content", []):
        if c.get("type") == "text": print(c["text"])
        elif c.get("data"):
            OUT.mkdir(parents=True, exist_ok=True); f = OUT / f"{int(time.time()*1000)}.{c.get('mimeType','image/png').split('/')[-1]}"; f.write_bytes(base64.b64decode(c["data"])); print("saved", f)
    if "content" not in res: print(json.dumps(res))
    sys.exit(1 if res.get("isError") or "error" in r else 0)
main()
