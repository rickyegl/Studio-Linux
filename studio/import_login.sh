#!/bin/bash
# import_login.sh : signs Studio in on this machine with the .ROBLOSECURITY cookie exported from a device
# where you are already signed in, so no sign-in window, phone or browser is needed. See the README.
# The cookie is read from --file or standard input, never the command line. It is as sensitive as a password:
# it is not printed or logged, and its temp copy is removed on exit. Revoke it (roblox.com) when you're done.
# usage: import_login.sh --userid N --file cookie.txt   |   printf %s "$COOKIE" | import_login.sh --userid N
#        import_login.sh --serve [--userid N]   : no shell on this box? paste the cookie over a Cloudflare tunnel
. "$(dirname "$(readlink -f "$0")")/env.sh"
umask 077

USERID= FILE= LOOKUP= SERVE=
while [ $# -gt 0 ]; do
  case "$1" in
    --userid) USERID=$2; shift 2;;
    --file) FILE=$2; shift 2;;
    --lookup) LOOKUP=1; shift;;          # fetch the user id from the cookie (one HTTPS read to roblox.com)
    --serve) SERVE=1; shift;;            # no shell on this box? open a Cloudflare tunnel and paste the cookie on the web
    -h|--help) sed -n '2,7p' "$0"; exit 0;;
    *) echo "unknown option: $1" >&2; exit 2;;
  esac
done
[ -z "$USERID" ] && USERID=${RS_USERID:-}
SELF=$(readlink -f "$0"); HERE=$(dirname "$SELF")

# --serve: for a machine you can't open a shell on. Opens a Cloudflare Quick Tunnel (no account) to a one-field
# page served only on 127.0.0.1; you paste the cookie there once, it's imported here, then the tunnel closes.
if [ -n "$SERVE" ]; then
  if ! command -v cloudflared >/dev/null; then
    echo "cloudflared isn't installed. Install the Quick Tunnel client, then re-run with --serve:" >&2
    echo "  sudo curl -fsSL https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-amd64 -o /usr/local/bin/cloudflared && sudo chmod +x /usr/local/bin/cloudflared" >&2
    echo "  (or: bash $HERE/setup.sh studio, which now installs it)" >&2
    exit 1
  fi
  TOKEN=$(python3 -c 'import secrets;print(secrets.token_urlsafe(24))')
  PORT=$(python3 -c 'import socket;s=socket.socket();s.bind(("127.0.0.1",0));print(s.getsockname()[1]);s.close()')
  PASS=; [ -n "$USERID" ] && PASS="--userid $USERID"; [ -n "$LOOKUP" ] && PASS="$PASS --lookup"
  LOG=$(mktemp); trap 'kill $SRV $CF 2>/dev/null; rm -f "$LOG"' EXIT
  python3 -I "$HERE/import_serve.py" --script "$SELF" --port "$PORT" --token "$TOKEN" $PASS & SRV=$!
  for i in $(seq 50); do kill -0 $SRV 2>/dev/null || { echo "server failed to start" >&2; exit 1; }; \
    ss -ltn 2>/dev/null | grep -q "127.0.0.1:$PORT " && break; sleep 0.2; done
  cloudflared tunnel --url "http://127.0.0.1:$PORT" --no-autoupdate > "$LOG" 2>&1 & CF=$!
  URL=
  for i in $(seq 60); do
    URL=$(grep -oE 'https://[a-z0-9-]+\.trycloudflare\.com' "$LOG" | grep -vi '^https://api\.' | head -1)
    [ -n "$URL" ] && break; kill -0 $CF 2>/dev/null || break; sleep 1
  done
  [ -z "$URL" ] && { echo "The Cloudflare tunnel didn't come up. Its log:" >&2; tail -5 "$LOG" >&2; exit 1; }
  echo "Open this once, paste your cookie, and it signs Studio in here:"
  echo "  $URL/$TOKEN"
  echo "(Leave this running. It closes itself after one successful paste. Ctrl-C to stop early.)"
  wait $SRV; RC=$?
  kill $CF 2>/dev/null
  [ "$RC" = 0 ] && echo "Done. Start Studio with: $RS/scripts/studio.sh" || echo "Stopped without importing." >&2
  exit $RC
fi

T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
if [ -n "$FILE" ]; then cat -- "$FILE" > "$T/cookie"; else [ -t 0 ] && { echo "Paste the .ROBLOSECURITY cookie, then Ctrl-D:" >&2; }; cat > "$T/cookie"; fi
tr -d '\r\n' < "$T/cookie" > "$T/c"; mv "$T/c" "$T/cookie"
[ -s "$T/cookie" ] || { echo "No cookie given. Pass --file or pipe it in." >&2; exit 1; }
case "$(cat "$T/cookie")" in *_\|WARNING:-DO-NOT-SHARE-THIS.*) ;; *) echo "Warning: that doesn't look like a .ROBLOSECURITY cookie (it should start with _|WARNING:-DO-NOT-SHARE-THIS...). Importing it anyway." >&2;; esac

# Optional: learn the user id from the cookie itself. A read of your own account, not a sign-in.
if [ -z "$USERID" ] && [ -n "$LOOKUP" ]; then
  USERID=$(curl -fsS --max-time 20 https://users.roblox.com/v1/users/authenticated \
    -H "Cookie: .ROBLOSECURITY=$(cat "$T/cookie")" | sed -n 's/.*"id":\([0-9]\+\).*/\1/p')
  [ -n "$USERID" ] && echo "Signed-in user id: $USERID" >&2
fi
case "$USERID" in ''|*[!0-9]*) echo "Warning: no numeric --userid; writing only the legacy entry, which current Studio may not read. Pass --userid (or --lookup)." >&2; USERID=;; esac

"$RS/scripts/desktop.sh" >/dev/null 2>&1
wineserver -k 2>/dev/null                     # stop any Studio so it re-reads the credential store on next launch

# Write the cookie into the Wine prefix's Credential Manager (user.reg), the store Studio reads at startup.
# The blob is ARC4-encrypted with the prefix's 8-byte EncryptionKey, the way Wine's CredWriteW stores it.
USERID="$USERID" WINEPREFIX="$WINEPREFIX" python3 -I - "$WINEPREFIX/user.reg" "$T/cookie" "$T/import.reg" <<'PY'
import os, sys, re, time
def rc4(key, data):
    S = list(range(256)); j = 0
    for i in range(256): j = (j + S[i] + key[i % len(key)]) & 255; S[i], S[j] = S[j], S[i]
    out = bytearray(); i = j = 0
    for b in data:
        i = (i + 1) & 255; j = (j + S[i]) & 255; S[i], S[j] = S[j], S[i]
        out.append(b ^ S[(S[i] + S[j]) & 255])
    return bytes(out)
reg, cookie_path, out = sys.argv[1], sys.argv[2], sys.argv[3]
uid = os.environ.get("USERID", "")
cookie = open(cookie_path, "rb").read()
raw = open(reg, "rb").read()
txt = raw.decode("utf-16" if raw[:2] == b"\xff\xfe" else "utf-8", "replace")
# Reuse the prefix's existing 8-byte key so any already-stored credential still decrypts; make one if absent.
m = re.search(r'\[Software\\\\Wine\\\\Credential Manager\][^\n]*\n(?:#time[^\n]*\n)?(?:"EncryptionKey"=hex:([0-9a-f,]+))', txt)
key = bytes(int(x, 16) for x in m.group(1).split(",")) if m else os.urandom(8)
def h(b): return ",".join("%02x" % x for x in b)
ft = int((time.time() + 11644473600) * 10_000_000).to_bytes(8, "little")   # FILETIME; Wine's CredReadW requires LastWritten
targets = []
if uid:
    targets.append(("https://www.roblox.com:RobloxStudioAuthuserid", uid.encode()))
    targets.append(("https://www.roblox.com:RobloxStudioAuth.ROBLOSECURITY" + uid, cookie))
targets.append(("https://www.roblox.com:RobloxStudioAuth.ROBLOSECURITY", cookie))   # legacy fallback target
L = ["\ufeffWindows Registry Editor Version 5.00", "",
     r'[HKEY_CURRENT_USER\Software\Wine\Credential Manager]', '"EncryptionKey"=hex:%s' % h(key), ""]
for tgt, val in targets:
    L.append(r'[HKEY_CURRENT_USER\Software\Wine\Credential Manager\Generic: %s]' % tgt)
    L.append('@="%s"' % tgt)
    L.append('"Flags"=dword:00000000'); L.append('"Type"=dword:00000001'); L.append('"Persist"=dword:00000002')
    L.append('"LastWritten"=hex:%s' % h(ft)); L.append('"Password"=hex:%s' % h(rc4(key, val))); L.append("")
open(out, "w", encoding="utf-16-le").write("\r\n".join(L) + "\r\n")
print("%d credential entr%s" % (len(targets), "y" if len(targets) == 1 else "ies"), file=sys.stderr)
PY

wine reg import "$(wine winepath -w "$T/import.reg" 2>/dev/null || echo "$T/import.reg")" >/dev/null 2>&1 \
  && echo "Imported. Studio will start signed in; run: $RS/scripts/studio.sh" \
  || { echo "reg import failed." >&2; exit 1; }
wineserver -w
