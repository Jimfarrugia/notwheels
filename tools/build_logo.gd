extends SceneTree
## Draws the "Not Wheels" logo from Adwaita Sans, the game's typeface at first, into assets/logo.svg. No GPU.
## Run: godot --headless --path . -s tools/build_logo.gd, then import

const SIZE := 200

var text := TextServerManager.get_primary_interface()
var heavy := _heavy()   # kept, or the line below would point at nothing
var font: RID = heavy.get_rids()[0]


func _heavy() -> FontVariation:
	var f := Style.font(900)
	f.base_font = load("res://tools/logo_font/AdwaitaSans-Regular.ttf")
	return f


func _initialize() -> void:
	var words := _word("N", 246, 172, 0.74) + _word("T", 502, 172, 0.74) + _word("WHEELS", 84, 372, 1.04)
	var svg := """<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="1040" height="440" viewBox="0 0 1040 440">
<defs>
<linearGradient id="fire" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#ffb21a"/><stop offset="0.4" stop-color="#ff5a14"/><stop offset="1" stop-color="#d3180c"/></linearGradient>
<linearGradient id="core" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#fff0a0"/><stop offset="0.45" stop-color="#ffc52e"/><stop offset="1" stop-color="#ff7a14"/></linearGradient>
<linearGradient id="paint" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ffffff"/><stop offset="0.55" stop-color="#ffffff"/><stop offset="1" stop-color="#ffdf9a"/></linearGradient>
<linearGradient id="chrome" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ffffff"/><stop offset="0.5" stop-color="#b9c2cc"/><stop offset="0.55" stop-color="#6d7783"/><stop offset="1" stop-color="#eef2f6"/></linearGradient>
</defs>
<path d="%s" fill="#3a0703" stroke="#3a0703" stroke-width="16" stroke-linejoin="round"/>
<path d="%s" fill="url(#fire)"/>
<path d="%s" fill="url(#core)"/>
<path d="%s" transform="translate(7 9)" fill="#3a0703" stroke="#3a0703" stroke-width="20" stroke-linejoin="round"/>
<path d="%s" fill="#3a0703" stroke="#3a0703" stroke-width="16" stroke-linejoin="round"/>
<path d="%s" fill="url(#paint)"/>
%s
</svg>
""" % [FLAMES, FLAMES, CORE, words, words, words, _wheel(Vector2(442, 112), 70)]
	FileAccess.open("res://assets/logo.svg", FileAccess.WRITE).store_string(svg)
	quit()


const FLAMES := "M1010 300 C1015 390 930 415 800 412 L300 412 C190 412 110 400 18 424 C60 392 84 376 96 352 C70 350 44 352 10 366 C46 326 74 300 90 262 C66 262 48 266 26 278 C62 232 100 214 124 170 C104 168 92 170 74 178 C120 130 170 118 206 66 C214 84 214 96 208 112 C260 70 300 60 330 18 C340 38 342 50 338 62 C390 30 470 14 560 26 C640 36 660 96 720 126 C800 160 1000 170 1010 300 Z"
const CORE := "M960 312 C960 370 890 384 790 384 L330 384 C230 384 170 380 104 394 C132 374 146 352 152 322 C130 322 112 326 92 334 C126 300 150 272 164 232 C150 230 140 232 126 238 C166 196 210 180 240 132 C246 146 246 156 242 168 C290 128 330 112 362 78 C368 90 368 98 366 106 C420 72 480 58 550 68 C616 78 630 134 700 162 C780 192 954 210 960 312 Z"


## A word as one SVG path, leaning forwards and growing towards the right, as if it's rushing at you.
func _word(word: String, x: float, y: float, scale: float) -> String:
	var path := ""
	var pen := x
	for letter in word:
		var glyph := text.font_get_glyph_index(font, SIZE, letter.unicode_at(0), 0)
		var outline := text.font_get_glyph_contours(font, SIZE, glyph)
		var from := 0
		for to: int in outline.contours:
			path += _contour((outline.points as PackedVector3Array).slice(from, to + 1), pen, y, scale)
			from = to + 1
		pen += (text.font_get_glyph_advance(font, SIZE, glyph).x + 5) * scale * _growth(pen)
	return path


func _growth(x: float) -> float:
	return 0.82 + x / 1000 * 0.26


## Font outlines are quadratic curves: points on the line, and control points off it.
func _contour(points: PackedVector3Array, x: float, y: float, scale: float) -> String:
	var place := func(p: Vector2) -> Vector2:
		var grown := scale * _growth(x)
		return Vector2(x + (p.x + p.y * -0.16) * grown, y + p.y * grown - x * 0.012)
	var flat := PackedVector2Array()   # on, control, on, control...
	var n := points.size()
	var first := 0
	while points[first].z != TextServer.CONTOUR_CURVE_TAG_ON:
		first += 1
	for i in n:
		var here := points[(first + i) % n]
		var next := points[(first + i + 1) % n]
		var on := here.z == TextServer.CONTOUR_CURVE_TAG_ON
		var next_on := next.z == TextServer.CONTOUR_CURVE_TAG_ON
		var a := Vector2(here.x, here.y)
		var b := Vector2(next.x, next.y)
		flat.append(place.call(a))
		if on == next_on:   # a straight line, or two control points with a point on the line halfway
			flat.append(place.call((a + b) / 2))
	var path := "M%.1f %.1f" % [flat[0].x, flat[0].y]
	for i in range(1, flat.size() - 1, 2):
		path += "Q%.1f %.1f %.1f %.1f" % [flat[i].x, flat[i].y, flat[i + 1].x, flat[i + 1].y]
	return path + "Q%.1f %.1f %.1f %.1fZ" % [flat[-1].x, flat[-1].y, flat[0].x, flat[0].y]


## The O in "Not" is a toy car's wheel.
func _wheel(at: Vector2, r: float) -> String:
	var svg := '<g transform="translate(%.0f %.0f) skewX(-9)"><circle r="%.1f" fill="#3a0703"/><circle r="%.1f" fill="#17181b"/>' % [at.x, at.y, r + 8, r]
	svg += '<circle r="%.1f" fill="none" stroke="#d3180c" stroke-width="4"/><circle r="%.1f" fill="url(#chrome)"/><circle r="%.1f" fill="#22252a"/>' % [r * 0.8, r * 0.66, r * 0.54]
	for spoke in 5:
		svg += '<path transform="rotate(%d)" d="M-6 0 L-10 %.1f L10 %.1f L6 0 Z" fill="url(#chrome)"/>' % [spoke * 72, -r * 0.6, -r * 0.6]
	return svg + '<circle r="%.1f" fill="url(#chrome)" stroke="#22252a" stroke-width="3"/></g>' % (r * 0.2)
