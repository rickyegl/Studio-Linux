#!/bin/bash
. "$(dirname "$(readlink -f "$0")")/env.sh"
xdpyinfo >/dev/null 2>&1 && exit 0
setsid nohup Xvfb $DISPLAY -screen 0 1600x900x24 +extension GLX +extension RANDR -nolisten tcp >/tmp/xvfb.log 2>&1 &
for i in $(seq 50); do xdpyinfo >/dev/null 2>&1 && break; sleep 0.1; done
setsid nohup openbox --sm-disable >/tmp/openbox.log 2>&1 &
sleep 0.5; xdpyinfo | grep dimensions
