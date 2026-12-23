# Shared settings for Roblox Studio under Wine. Sourced by the other scripts.
export RS=${RS:-/opt/rs}
export DISPLAY=${RS_DISPLAY:-:99}          # RS_DISPLAY=:0 shows Studio on a real screen instead of the virtual one
export WINEPREFIX=$RS/prefix WINEARCH=win64 WINEDEBUG=${WINEDEBUG:--all}
export WINEDLLOVERRIDES="winemenubuilder.exe=;mscoree=;mshtml=;dxdiagn="
export XDG_RUNTIME_DIR=${XDG_RUNTIME_DIR:-/tmp/rs-run}; mkdir -p -m 700 "$XDG_RUNTIME_DIR" /tmp/rs-run
export PATH=/opt/wine-devel/bin:$RS/tools/bin:$PATH
if [ ! -e /dev/dri ]; then                 # no graphics card: draw everything in software
  export LIBGL_ALWAYS_SOFTWARE=1 GALLIUM_DRIVER=llvmpipe VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json
fi
# Studio's sign-in window. Without these two flags it froze or crashed on a machine with no graphics card.
WV="${RS_WV_FLAGS---use-angle=swiftshader --enable-unsafe-swiftshader}"
[ -n "$HTTPS_PROXY" ] && WV="$WV --proxy-server=$HTTPS_PROXY"
export WEBVIEW2_ADDITIONAL_BROWSER_ARGUMENTS="$WV"
