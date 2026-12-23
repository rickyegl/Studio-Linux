#!/bin/bash
# Studio's own MCP server over stdio, in the same Wine prefix as Studio (its token is enforced)
. "$(dirname "$(readlink -f "$0")")/env.sh"
cd "$RS/studio/current" && exec wine StudioMCP.exe
