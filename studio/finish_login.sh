#!/bin/bash
# finish_login.sh : reads the roblox-studio-auth: address from standard input and hands it to the Studio that asked for it.
# The address signs Studio in as you, once. It is not saved or printed.
. "$(dirname "$(readlink -f "$0")")/env.sh"
read -r U; case "$U" in roblox-studio-auth:*) ;; *) echo "That doesn't start with roblox-studio-auth:"; exit 1;; esac
# The state value ties the address to one sign-in. An address from an earlier start_login.sh can't work.
plain() { sed 's/%3[dD]/=/g' | tr -d '\r\n'; }
[ "$(printf 'state=%s' "${U##*state=}" | plain)" = "$(plain < /tmp/rs-run/login-state)" ] || { echo "That address belongs to an earlier sign-in. Run start_login.sh again."; exit 1; }
cd "$RS/studio/current" && setsid nohup wine RobloxStudioBeta.exe "$U" </dev/null >/dev/null 2>&1 &
sleep 1; echo "Handed to Studio."
