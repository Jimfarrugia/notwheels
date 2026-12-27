#!/usr/bin/env bash
# Bake a scene's lightmap with the real GPU on a hidden display. Usage: tools/bake.sh [res://scene.scn]
# Ask Jim first: this is about 30-40 s of full GPU load, and a longer bake took his RX 580 down. See docs/project.md.
set -euo pipefail
godot=${GODOT:-$HOME/.local/opt/godot-4.8/Godot_v4.8-stable_linux.x86_64}
project=$(cd "$(dirname "$0")/.." && pwd)
# shellcheck source=tools/gpu_turn.sh
source "$project/tools/gpu_turn.sh"
export NW_BAKE=${1:-res://environments/living_room.scn}
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
printf '#!/usr/bin/env bash\nexec %q --display-driver wayland --path %q -e > %q 2>&1\n' "$godot" "$project" "$work/log" > "$work/run"
chmod +x "$work/run"
dbus-run-session -- kwin_wayland --virtual --no-lockscreen --width 1600 --height 900 \
	--socket "nw-bake-$$" --exit-with-session "$work/run" > /dev/null 2>&1 || true
grep -E 'BAKE|ERROR|SCRIPT' "$work/log" || true
grep -q 'BAKE done.*save OK' "$work/log"
