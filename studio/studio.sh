#!/bin/bash
# studio.sh [studio arguments]   e.g. studio.sh -task EditFile -localPlaceFile 'Z:\path\to\place.rbxl'
# RS_RENDERER is D3D11 (default), Vulkan or OpenGL. Studio refuses software Vulkan.
. "$(dirname "$(readlink -f "$0")")/env.sh"
"$RS/scripts/desktop.sh" >/dev/null
S=$RS/studio/current; mkdir -p "$S/ClientSettings"
python3 - "${RS_RENDERER:-D3D11}" > "$S/ClientSettings/ClientAppSettings.json" <<'P'
import json, sys
print(json.dumps({f"FFlagDebugGraphics{k}{a}": (a == sys.argv[1]) == (k == "Prefer") for a in ("D3D11", "D3D11FL10", "Vulkan", "OpenGL") for k in ("Prefer", "Disable")}, indent=1))
P
cd "$S" && setsid nohup wine RobloxStudioBeta.exe "$@" </dev/null >/tmp/studio.log 2>&1 &
