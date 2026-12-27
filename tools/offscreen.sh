#!/usr/bin/env bash
# Run the game on a hidden 1080p display with the real GPU, so nothing pops up on the desktop.
# Usage: tools/offscreen.sh [godot args]    e.g. tools/offscreen.sh -- --perf
#                                                tools/offscreen.sh -- --shots=/some/folder
#        tools/offscreen.sh look_test.tscn -- --shots=/some/folder   for the look test
set -euo pipefail
godot=${GODOT:-$HOME/.local/opt/godot-4.8/Godot_v4.8-stable_linux.x86_64}
project=$(cd "$(dirname "$0")/.." && pwd)
if pgrep -f "$(basename "$godot").*--path" > /dev/null; then
	echo "Godot is already running. Close it first: two copies overload the card and spoil measurements." >&2
	exit 1
fi
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
{
	printf '#!/usr/bin/env bash\nexec '
	printf '%q ' "$godot" --display-driver wayland --path "$project" "$@"
	printf '> %q 2>&1\n' "$work/log"
} > "$work/run"
chmod +x "$work/run"
timeout "${LIMIT:-60}" dbus-run-session -- kwin_wayland --virtual --no-lockscreen --width 1920 --height 1080 \
	--socket "nw-$$" --exit-with-session "$work/run" > /dev/null 2>&1 || true
cat "$work/log"
