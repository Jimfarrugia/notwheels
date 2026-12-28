#!/usr/bin/env bash
# Bake the bounced light for one track, on a hidden display. Usage: tools/bake.sh 1|2|3|4 [level]
# The number is the track's lanes. The level is living_room unless you name another, by its id in scripts/level.gd.
# Ask Jim first: on the RX 580 this is 40 to 60 seconds of full load, and a longer bake took it down. See docs/project.md.
# To bake on the processor instead, install vulkan-swrast and put this in front (slow, not tried yet):
#   LIMIT=3600 VK_DRIVER_FILES=/usr/share/vulkan/icd.d/lvp_icd.json
set -euo pipefail
lanes=${1:-}
[[ $lanes =~ ^[1-4]$ ]] || { echo "Usage: tools/bake.sh 1|2|3|4 [level]" >&2; exit 2; }
level=${2:-living_room}
godot=${GODOT:-$HOME/.local/opt/godot-4.8/Godot_v4.8-stable_linux.x86_64}
project=$(cd "$(dirname "$0")/.." && pwd)
[[ -e $project/scripts/${level}_layout.gd ]] || { echo "There is no level called $level" >&2; exit 2; }
# shellcheck source=tools/gpu_turn.sh
source "$project/tools/gpu_turn.sh"
export NW_BAKE=res://environments/$level.scn
build() { env -u VK_DRIVER_FILES "$godot" --headless --path "$project" -s "tools/build_$level.gd" "$@"; }

data=$project/environments/$level$([[ $lanes == 2 ]] || echo "_$lanes").lmbake
[[ -e $data ]] && first=no || first=yes
work=$(mktemp -d)
baked=no
scope=notwheels-bake-$$.scope   # as in tools/offscreen.sh
finish() {
	systemctl --user stop "$scope" 2> /dev/null || true
	[[ $baked == yes || $first == no ]] || rm -f "$data"   # or the track would be left with no light at all
	build > /dev/null 2>&1   # back to showing the dual track
	rm -rf "$work"
}
trap finish EXIT
build -- "--bake=$lanes"   # a room with only this track showing
printf '#!/usr/bin/env bash\nexec %q --display-driver wayland --path %q -e > %q 2>&1\n' "$godot" "$project" "$work/log" > "$work/run"
chmod +x "$work/run"
timeout "${LIMIT:-120}" systemd-run --user --scope --quiet --collect --unit="$scope" dbus-run-session -- kwin_wayland --virtual --no-lockscreen --width 1600 --height 900 \
	--socket "nw-bake-$$" --exit-with-session "$work/run" > /dev/null 2>&1 || true
grep -E 'BAKE|ERROR|SCRIPT' "$work/log" || true
grep -q 'BAKE done.*save OK' "$work/log"
baked=yes
