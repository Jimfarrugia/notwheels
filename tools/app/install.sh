#!/usr/bin/env bash
# Add Not Wheels to this PC's app menu. The app stays in this folder: if you move it, run this again.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
entry=${XDG_DATA_HOME:-$HOME/.local/share}/applications/notwheels.desktop
# shortcut: a folder name with \ " $ ` or % in it would need escaping, if anyone ever uses one
start="Exec=\"$here/NotWheels\""
if [ -e "$entry" ] && ! grep -qxF "$start" "$entry"; then
	echo "The menu already has a Not Wheels, which starts something else: $(grep '^Exec=' "$entry")" >&2
	echo "To use this app instead, delete $entry and run this again." >&2
	exit 1
fi
mkdir -p "$(dirname "$entry")"
cat > "$entry" <<END
[Desktop Entry]
Type=Application
Name=Not Wheels
Comment=Toy car racing
$start
Icon=$here/icon.svg
Terminal=false
Categories=Game;
StartupWMClass=Not Wheels
END
echo "Not Wheels is in the app menu."
