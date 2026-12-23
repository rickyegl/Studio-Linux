#!/bin/bash
# Installs Roblox Studio under Wine, plus Rojo and Lune, into /opt/rs. Ubuntu 24.04 x86_64, run as root.
# Parts: setup.sh studio   |   setup.sh tools   |   setup.sh (both)
set -e
HERE=$(dirname "$(readlink -f "$0")"); mkdir -p /opt/rs/scripts; cp "$HERE"/* /opt/rs/scripts/; chmod +x /opt/rs/scripts/*.sh /opt/rs/scripts/*.py
export DEBIAN_FRONTEND=noninteractive
STUDIO=${STUDIO_BUILD-version-f4c79f07a7ec40d0}   # Studio 0.751.0.7511598; STUDIO_BUILD= (empty) takes the newest
if [ "${1:-studio}" = studio ]; then
  dpkg --add-architecture i386; mkdir -p /etc/apt/keyrings
  curl -fsS https://dl.winehq.org/wine-builds/winehq.key -o /etc/apt/keyrings/winehq-archive.key
  curl -fsS https://dl.winehq.org/wine-builds/ubuntu/dists/noble/winehq-noble.sources -o /etc/apt/sources.list.d/winehq-noble.sources
  apt-get update -qq
  apt-get install -y --install-recommends winehq-devel      # tested with 12.0~rc3
  apt-get install -y python3 curl mesa-vulkan-drivers libgl1-mesa-dri libvulkan1 xvfb xdotool openbox x11-utils imagemagick libxkbregistry0 fonts-liberation fonts-dejavu-core
  . /opt/rs/scripts/env.sh; /opt/rs/scripts/desktop.sh
  [ -f "$WINEPREFIX/system.reg" ] || wineboot -i
  [ -e /opt/rs/studio/current ] || python3 /opt/rs/scripts/install_studio.py /opt/rs/studio $STUDIO
  ls "$WINEPREFIX/drive_c/Program Files (x86)/Microsoft/EdgeWebView/Application/"*/msedgewebview2.exe >/dev/null 2>&1 || python3 /opt/rs/scripts/install_webview2.py
  # cloudflared: only needed for `import_login.sh --serve` (paste the cookie over a tunnel). Not fatal if it fails.
  command -v cloudflared >/dev/null || { curl -fsSL https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-amd64 -o /usr/local/bin/cloudflared && chmod +x /usr/local/bin/cloudflared; } || echo "note: couldn't install cloudflared; only needed for import_login.sh --serve"
  echo "Studio is in. Start it with /opt/rs/scripts/studio.sh"
fi
if [ "${1:-tools}" = tools ]; then
  command -v cargo >/dev/null || { apt-get update -qq; apt-get install -y curl build-essential; echo "Install Rust from https://rustup.rs first"; exit 1; }
  cargo install rojo --version 7.8.1 --locked --root /opt/rs/tools
  cargo install lune --version 0.11.2 --locked --root /opt/rs/tools
fi
