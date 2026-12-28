#!/usr/bin/env bash
# Build Not Wheels as a Linux app: a folder to run it from, and the same folder packed for copying to another PC.
# No GPU. Usage: tools/build_app.sh
# Needs Godot's export template: linux_release.x86_64 in ~/.local/share/godot/export_templates/4.8.stable/
set -euo pipefail
godot=${GODOT:-$HOME/.local/opt/godot-4.8/Godot_v4.8-stable_linux.x86_64}
project=$(cd "$(dirname "$0")/.." && pwd)
out=$project/build
app=$out/NotWheels
rm -rf "$app" "$app.tar.zst"
mkdir -p "$app"
touch "$out/.gdignore"

"$godot" --headless --path "$project" --import
for layout in "$project"/scripts/*_layout.gd; do   # one for each level
	"$godot" --headless --path "$project" -s "tools/build_$(basename "$layout" _layout.gd).gd"
done
"$godot" --headless --path "$project" --export-release Linux "$app/NotWheels"
[ -x "$app/NotWheels" ] || { echo "Godot didn't make the app. Its reasons are above." >&2; exit 1; }

cp "$project"/tools/app/{install.sh,icon.svg} "$project/assets/fonts/AdwaitaSans-LICENSE.txt" "$app/"
"$godot" --headless --path "$project" -s tools/godot_license.gd -- "$app/Godot-LICENSE.txt"
tar -C "$out" --zstd -cf "$app.tar.zst" NotWheels
du -h "$app/NotWheels" "$app.tar.zst"
