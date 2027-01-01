#!/usr/bin/env bash
# Bake the bounced light for one track, on a hidden display. Usage: tools/bake.sh 1|2|3|4 [level]
# The number is the track's lanes. The level is living_room unless you name another, by its id in scripts/level.gd.
# It's 40 to 60 seconds of full load on the RX 580, and a longer bake took it down (see docs/project.md). So it waits for the PC
# to be quiet, for WAIT seconds (300), and then gives up. Ask Jim then, and put ASKED=1 in front if he says yes.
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

# What keeps the PC from being quiet, or nothing. Takes 5 seconds
busy() {
	local card sum=0 heat load free
	card=$(echo /sys/class/drm/card*/device/gpu_busy_percent)
	card=${card%% *}
	card=${card%/*}
	for _ in {1..10}; do
		sum=$((sum + $(< "$card/gpu_busy_percent")))
		sleep 0.5
	done
	heat=$(cat "$card"/hwmon/hwmon*/temp1_input)
	load=$(cut -d. -f1 /proc/loadavg)
	free=$(awk '/MemAvailable/ { print int($2 / 1048576) }' /proc/meminfo)
	! copy_open || echo "Not Wheels or Godot is open"   # it may have been started during the wait
	((sum / 10 <= 25)) || echo "graphics card $((sum / 10))% busy"
	((heat <= 55000)) || echo "graphics card at $((heat / 1000))°C"
	((load < $(nproc) / 2)) || echo "processor load $load"
	((free >= 6)) || echo "only $free GB of memory free"
}
if [[ ${ASKED:-} != 1 ]]; then
	SECONDS=0   # waiting for a turn doesn't count
	until why=$(busy) && [[ -z $why ]]; do
		((SECONDS < ${WAIT:-300})) || { echo "The PC is busy: ${why//$'\n'/, }. Ask Jim before baking." >&2; exit 1; }
		sleep 10
	done
fi
tell() { notify-send -a "Not Wheels" "$1" "$level, $lanes lane(s)" || true; }

# Jim's "Fan Brrr" profile in CoreCtrl runs the fan at about 240 of 255. Without it, remind him and give him a minute, then bake anyway
fan_up() { (($(cat /sys/class/drm/card*/device/hwmon/hwmon*/pwm1) >= 190)); }
if ! fan_up; then
	echo "The fan is slow. Reminded Jim to turn on Fan Brrr in CoreCtrl."
	tell "Turn on Fan Brrr in CoreCtrl: a light bake starts within a minute"
	for _ in {1..60}; do
		! fan_up || break
		sleep 1
	done
fi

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
	if [[ $baked == yes ]]; then tell "Light bake finished"; else tell "Light bake FAILED"; fi
}
trap finish EXIT
tell "Light bake started"
build -- "--bake=$lanes"   # a room with only this track showing
printf '#!/usr/bin/env bash\nexec %q --display-driver wayland --path %q -e > %q 2>&1\n' "$godot" "$project" "$work/log" > "$work/run"
chmod +x "$work/run"
timeout "${LIMIT:-120}" systemd-run --user --scope --quiet --collect --unit="$scope" dbus-run-session -- kwin_wayland --virtual --no-lockscreen --width 1600 --height 900 \
	--socket "nw-bake-$$" --exit-with-session "$work/run" > /dev/null 2>&1 || true
grep -E 'BAKE|ERROR|SCRIPT' "$work/log" || true
grep -q 'BAKE done.*save OK' "$work/log"
baked=yes
