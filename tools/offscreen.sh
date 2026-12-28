#!/usr/bin/env bash
# Run the game on a hidden 1080p display with the real GPU, so nothing pops up on the desktop or makes a sound.
# Usage: tools/offscreen.sh [godot args]    e.g. tools/offscreen.sh -- --perf
#                                                tools/offscreen.sh -- --shots=/some/folder
#        tools/offscreen.sh look_test.tscn -- --shots=/some/folder   for the look test
set -euo pipefail
godot=${GODOT:-$HOME/.local/opt/godot-4.8/Godot_v4.8-stable_linux.x86_64}
project=$(cd "$(dirname "$0")/.." && pwd)
# shellcheck source=tools/gpu_turn.sh
source "$project/tools/gpu_turn.sh"
work=$(mktemp -d)
# The hidden desktop starts KDE helpers that outlive it. In a scope of their own, they can all be stopped at the end
scope=notwheels-$$.scope
trap 'systemctl --user stop "$scope" 2> /dev/null || true; rm -rf "$work"' EXIT
{
	printf '#!/usr/bin/env bash\nexec '
	printf '%q ' "$godot" --display-driver wayland --audio-driver Dummy --path "$project" "$@"
	printf '> %q 2>&1\n' "$work/log"
} > "$work/run"
chmod +x "$work/run"
timeout "${LIMIT:-60}" systemd-run --user --scope --quiet --collect --unit="$scope" dbus-run-session -- kwin_wayland --virtual --no-lockscreen --width 1920 --height 1080 \
	--socket "nw-$$" --exit-with-session "$work/run" > /dev/null 2>&1 || true
cat "$work/log"
