#!/usr/bin/env bash
# Run the built app in place of Godot. It refuses "--path", so that is dropped, and tools that start Godot can use it:
#   GODOT=tools/run_app.sh tools/offscreen.sh -- --perf
set -euo pipefail
args=()
while (($#)); do
	if [[ $1 == --path ]]; then shift 2; else args+=("$1"); shift; fi
done
exec "$(dirname "$0")/../build/NotWheels/NotWheels" "${args[@]}"
