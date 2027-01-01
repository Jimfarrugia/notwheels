#!/usr/bin/env bash
# Draws the writing on KITT's rear window, white on black: effects/kitt_words.png. Needs ImageMagick. No GPU. Import afterwards.
# The places are those of the panels and buttons in effects/kitt_rear_window.gdshader, in 512ths of the glass. The writing is tall, because
# the player sees the window at a slant.
set -euo pipefail
cd "$(dirname "$0")/.."
draw=(-size 512x512 xc:black +size)
word() {    # text, left, top, width, height
	draw+=('(' -background none -fill white -stroke white -strokewidth 5 -font assets/fonts/Rubik.ttf -pointsize 120 "label:$1" -trim +repage
		-resize "$4x$5!" ')' -geometry "+$2+$3" -composite)
}
word "NORMAL CRUISE" 142 284 228 42
word "AUTO CRUISE" 148 366 216 42
word "PURSUIT" 160 448 192 42
left=(AIR OIL P1 P2)
right=(S1 S2 P3 P4)
for row in 0 1 2 3; do
	wide=$((row < 2 ? 62 : 48))
	word "${left[row]}" $((62 - wide / 2)) $((43 + row * 123)) "$wide" 57
	word "${right[row]}" $((450 - 24)) $((43 + row * 123)) 48 57
done
magick "${draw[@]}" -colorspace Gray -depth 8 -strip effects/kitt_words.png
