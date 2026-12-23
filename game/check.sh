#!/bin/bash
# Builds the place file and runs every test that needs no Studio.
set -e; cd "$(dirname "$(readlink -f "$0")")"; export PATH=/opt/rs/tools/bin:$PATH
mkdir -p build; rojo build -o build/CoinRush.rbxl; lune run tests/run build/CoinRush.rbxl
