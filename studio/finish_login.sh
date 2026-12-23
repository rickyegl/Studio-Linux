#!/bin/bash
# finish_login.sh : reads the roblox-studio-auth: address from standard input and hands it to the Studio that asked for it.
# The address signs Studio in as you, once. It is not saved or printed.
. "$(dirname "$(readlink -f "$0")")/env.sh"
read -r U; case "$U" in roblox-studio-auth:*) ;; *) echo "That doesn't start with roblox-studio-auth:"; exit 1;; esac
cd "$RS/studio/current" && setsid nohup wine RobloxStudioBeta.exe "$U" </dev/null >/dev/null 2>&1 &
sleep 1; echo "Handed to Studio."
