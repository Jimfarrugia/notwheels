# shellcheck shell=bash disable=SC2154
# Sourced by the tools that draw with the real GPU. Two copies at once overload the card, so checkouts take turns,
# and nothing starts beside a copy that's already open. Needs $godot. Copies run with --headless don't count.
exec 9> "${XDG_RUNTIME_DIR:-/tmp}/notwheels-gpu.lock"
flock -w "${WAIT:-300}" 9 || { echo "Another checkout is still using the GPU. Try again later." >&2; exit 1; }
if pgrep -af "$(basename "$godot").*--path" | grep -v -e --headless > /dev/null; then
	echo "Godot is already running. Close it first: two copies overload the card and spoil measurements." >&2
	exit 1
fi
