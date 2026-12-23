#!/bin/zsh
set -e
cd "${0:A:h}"
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"
compiled=(.godot/imported/Parallax.fbx-*.scn(N))
if (( ${#compiled} == 0 )); then
 godot --headless --import
fi
exec godot --path "$PWD"
