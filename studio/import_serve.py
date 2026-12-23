#!/usr/bin/env python3
# import_serve.py : the web side of `import_login.sh --serve`. Serves a one-field paste page on 127.0.0.1
# (exposed only through the Cloudflare tunnel the shell script opens), and on the first good paste hands the
# cookie to `import_login.sh --file`, which does the actual (encrypted) write. The cookie is never logged or
# echoed; it is written to a temp file with umask 077 and removed at once. One success, then the server stops.
import argparse, html, http.server, os, secrets, subprocess, tempfile, threading, urllib.parse

ap = argparse.ArgumentParser()
ap.add_argument("--script", required=True)   # path to import_login.sh (reused so the crypto isn't duplicated)
ap.add_argument("--port", type=int, required=True)
ap.add_argument("--token", required=True)
ap.add_argument("--userid", default="")
ap.add_argument("--lookup", action="store_true")
A = ap.parse_args()
PATH = "/" + A.token

FORM = """<!doctype html><meta name=viewport content="width=device-width,initial-scale=1">
<title>Sign Studio in</title>
<style>body{{font:16px system-ui;max-width:34rem;margin:3rem auto;padding:0 1rem}}
input{{width:100%;box-sizing:border-box;padding:.6rem;margin:.3rem 0 1rem;font:inherit}}
button{{padding:.6rem 1.2rem;font:inherit}} .w{{color:#b00;font-size:.9rem}}</style>
<h2>Paste your Roblox sign-in</h2>
<p class=w>This writes a live session cookie into Studio on the remote machine. Only paste your own,
only once, and sign that session out on roblox.com when you're done.</p>
<form method=post action="{path}">
<label>.ROBLOSECURITY cookie<input name=cookie type=password autocomplete=off required
 placeholder="_|WARNING:-DO-NOT-SHARE-THIS..."></label>
<label>Your Roblox user id (optional)<input name=userid inputmode=numeric autocomplete=off placeholder="{uid}"></label>
<button>Sign in</button></form>{msg}"""

def page(msg=""):
    return FORM.format(path=html.escape(PATH), uid=html.escape(A.userid or "e.g. 1234567"),
                       msg=("<p class=w>%s</p>" % html.escape(msg)) if msg else "")

class H(http.server.BaseHTTPRequestHandler):
    def log_message(self, *a): pass                      # never log paths or bodies
    def _send(self, code, body):
        b = body.encode(); self.send_response(code)
        self.send_header("Content-Type", "text/html; charset=utf-8")
        self.send_header("Content-Length", str(len(b)))
        self.send_header("Referrer-Policy", "no-referrer"); self.end_headers(); self.wfile.write(b)
    def do_GET(self):
        if self.path != PATH: return self._send(404, "Not found")
        self._send(200, page())
    def do_POST(self):
        if self.path != PATH: return self._send(404, "Not found")
        n = int(self.headers.get("Content-Length") or 0)
        if n > 1 << 16: return self._send(413, page("That value is too large."))
        q = urllib.parse.parse_qs(self.rfile.read(n).decode("utf-8", "replace"))
        cookie = (q.get("cookie") or [""])[0]
        uid = (q.get("userid") or [""])[0].strip()
        if not cookie.strip():
            return self._send(400, page("No cookie was given."))
        fd, tmp = tempfile.mkstemp()                     # mkstemp is already 0600
        ok = False
        try:
            os.write(fd, cookie.encode()); os.close(fd)
            cmd = [A.script, "--file", tmp]
            if uid.isdigit(): cmd += ["--userid", uid]
            elif A.userid: cmd += ["--userid", A.userid]
            elif A.lookup: cmd += ["--lookup"]
            ok = subprocess.run(cmd).returncode == 0     # import_login.sh does the encrypted write; no cookie printed
        finally:
            try: os.unlink(tmp)
            except OSError: pass
        if ok:
            self._send(200, "<!doctype html><title>Done</title><body style='font:16px system-ui;"
                            "max-width:34rem;margin:3rem auto'><h2>Signed in.</h2>"
                            "<p>Studio on the remote machine is now signed in. You can close this tab; "
                            "this page is now shut down. Remember to sign this session out on roblox.com "
                            "when you're finished with that machine.</p>")
            threading.Thread(target=self.server.shutdown, daemon=True).start()
        else:
            self._send(500, page("The import didn't complete on the remote machine. Check the cookie and try again."))

srv = http.server.HTTPServer(("127.0.0.1", A.port), H)
print("LISTENING", flush=True)                            # the shell waits for this before opening the tunnel
try:
    srv.serve_forever()
finally:
    srv.server_close()
