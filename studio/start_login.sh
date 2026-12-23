#!/bin/bash
# start_login.sh : opens Studio on the virtual screen, presses "Login via Browser" and prints the address to open.
# The address belongs to this running Studio. Finish with finish_login.sh. Closes any Studio already open here.
. "$(dirname "$(readlink -f "$0")")/env.sh"
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT          # stand-in for xdg-open: catches the address Studio wants to open
printf '#!/bin/bash\numask 077; printf %%s "$1" > "%s/url"\n' "$T" > "$T/xdg-open"; chmod +x "$T/xdg-open"
wineserver -k; "$RS/scripts/desktop.sh" >/dev/null
# With no WebView2 to be found, Studio offers the browser button instead of its own sign-in window.
PATH="$T:$PATH" WEBVIEW2_BROWSER_EXECUTABLE_FOLDER='C:\none' "$RS/scripts/studio.sh" >/dev/null 2>&1
for i in $(seq 25); do
  sleep 2; xdotool mousemove 778 471 click 1     # where the button is on the 1600x900 virtual screen
  sleep 1; [ -s "$T/url" ] && { grep -o 'state=[^&]*' "$T/url" > /tmp/rs-run/login-state; cat "$T/url"; echo; exit 0; }
done
echo "Studio didn't offer the browser sign-in. Look with screenshot.sh." >&2; exit 1
