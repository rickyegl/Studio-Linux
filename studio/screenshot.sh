#!/bin/bash
# screenshot.sh FILE.png : picture of the virtual screen (it can show your account name, so mind where it goes)
. "$(dirname "$(readlink -f "$0")")/env.sh"; import -window root "${1:-/tmp/studio.png}"
