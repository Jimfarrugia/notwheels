# shellcheck shell=bash
# Sourced by the tools that draw with the real GPU. Two copies at once overload the card, so checkouts take turns,
# and nothing starts beside a copy that's already open, run by Godot or as the built app. Copies run with --headless don't count.
exec 9> "${XDG_RUNTIME_DIR:-/tmp}/notwheels-gpu.lock"
flock -w "${WAIT:-300}" 9 || { echo "Another checkout is still using the GPU. Try again later." >&2; exit 1; }
# By process name (its first 15 letters), so a shell that only mentions Godot doesn't count. Nor do finished ones that only wait to be cleared away
copy_open() { pgrep -r D,R,S,T -a '^([Gg]odot|NotWheels$)' | grep -v -e --headless > /dev/null; }
if copy_open; then
	echo "Not Wheels or Godot is already running. Close it first: two copies overload the card and spoil measurements." >&2
	exit 1
fi
