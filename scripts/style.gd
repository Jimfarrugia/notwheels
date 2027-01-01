class_name Style
extends RefCounted
## The look of everything written on the screen, "Clear": white text straight on the picture, over a soft dark fade.
## Build menus from these too.

const TEXT := Color.WHITE
const QUIET := Color(1, 1, 1, 0.78)
const INK := Color(0.10, 0.07, 0.05)
const SECRET := Color(0.45, 0.42, 0.40)   # the shape of something still to be won
const TRACK := Color(1, 0.48, 0.10)
const TRACK_AHEAD := Color(0.70, 0.67, 0.65)
const FADE := Color(0.047, 0.031, 0.02)
const CARS := [Color(0.21, 0.78, 0.35), Color(0.30, 0.53, 1.0), Color(1.0, 0.82, 0.16), Color(0.45, 0.92, 1.0), Color(0.95, 0.93, 0.88),
	Color(0.88, 0.10, 0.12), Color(0.74, 0.36, 1.0), Color(0.70, 1.0, 0.0), Color(0.62, 0.45, 0.15), Color(1.0, 0.40, 0.78),
	Color(0.05, 0.60, 0.50), Color(1.0, 0.72, 0.62), Color(0.90, 1.0, 0.60), Color(1.0, 0.50, 0.10), Color(0.50, 0.52, 0.60)]     # in the order of ToyCar.PAINTS
const EDGE := 60          # gap between writing and the edge of the screen


## The typeface at a weight from 100 to 900, with figures all the same width so times line up.
static func font(weight: int, tighten := 0) -> FontVariation:
	var tags := TextServerManager.get_primary_interface()
	var f := FontVariation.new()
	f.base_font = load("res://assets/fonts/Rubik.ttf")
	f.variation_opentype = {tags.name_to_tag("wght"): weight}
	f.opentype_features = {tags.name_to_tag("tnum"): 1}
	f.spacing_glyph = -tighten
	return f


static func label(text: String, size: int, weight: int, tighten := 0) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font(weight, tighten))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", TEXT)
	return l


## A line of text where {space}, or any other key in brackets, is drawn as the key itself. A | leaves a gap.
static func prompt(text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	for part in text.split(" ", false):
		if part.begins_with("{"):
			row.add_child(_key(part.trim_prefix("{").trim_suffix("}").capitalize()))
		elif part == "|":
			var gap := Control.new()
			gap.custom_minimum_size.x = 24
			row.add_child(gap)
		elif row.get_child_count() and row.get_child(-1) is Label:
			row.get_child(-1).text += " " + part
		else:
			row.add_child(label(part, 46, 600))
	return row


static func _key(text: String) -> PanelContainer:
	var cap := StyleBoxFlat.new()
	cap.bg_color = TEXT
	cap.border_color = Color(0.70, 0.67, 0.65)
	cap.border_width_bottom = 6
	cap.set_corner_radius_all(12)
	cap.content_margin_left = 34
	cap.content_margin_right = 34
	cap.content_margin_top = 8
	cap.content_margin_bottom = 13
	var key := PanelContainer.new()
	key.add_theme_stylebox_override("panel", cap)
	key.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var l := label(text, 34, 600)
	l.add_theme_color_override("font_color", INK)
	key.add_child(l)
	return key


## A dark wash that fades out away from one edge of the screen, so white text stays readable on a sunny picture.
static func fade(from: Vector2, to: Vector2, strength: float) -> TextureRect:
	var shades := Gradient.new()
	shades.offsets = PackedFloat32Array([0, 0.5, 1])
	shades.colors = PackedColorArray([Color(FADE, strength), Color(FADE, strength * 0.6), Color(FADE, 0)])
	var wash := GradientTexture2D.new()
	wash.gradient = shades
	wash.width = 256
	wash.height = 256
	wash.fill_from = from
	wash.fill_to = to
	var rect := TextureRect.new()
	rect.texture = wash
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	return rect


## A picture, or only its shape with a question mark in it if it's still a secret.
static func picture(image: Texture2D, size: int, known: bool) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = image
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.custom_minimum_size.y = size
	if not known:
		var shape := Shader.new()
		shape.code = "shader_type canvas_item; void fragment() { COLOR = vec4(%f, %f, %f, texture(TEXTURE, UV).a); }" % [SECRET.r, SECRET.g, SECRET.b]
		rect.material = ShaderMaterial.new()
		rect.material.shader = shape
		var mark := label("?", roundi(size * 0.6), 800)
		mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		rect.add_child(mark)
		mark.set_anchors_preset(Control.PRESET_FULL_RECT)
	return rect


## A big line of text to choose from a list. The one that's chosen lights up, with an orange bar beside it.
static func choice(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_override("font", font(700, 1))
	b.add_theme_font_size_override("font_size", 60)
	b.add_theme_color_override("font_color", QUIET)
	for state in ["font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(state, TEXT)
	var plain := StyleBoxEmpty.new()
	plain.content_margin_left = 36
	plain.content_margin_right = 36
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(state, plain)
	var bar := StyleBoxFlat.new()
	bar.draw_center = false
	bar.border_color = TRACK
	bar.border_width_left = 10
	b.add_theme_stylebox_override("focus", bar)
	b.mouse_entered.connect(func() -> void:
		if b.focus_mode != Control.FOCUS_NONE:
			b.grab_focus())
	return b


## The name of a tab, for a row of them. The open one is underlined. The arrow keys never stop on it: the mouse can press it.
static func tab(text: String, open: bool, pressed: Callable) -> Button:
	var b := choice(text)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 46)
	if open:
		b.add_theme_color_override("font_color", TEXT)
		var line: StyleBoxFlat = b.get_theme_stylebox("focus").duplicate()
		line.border_width_left = 0
		line.border_width_bottom = 8
		line.content_margin_left = 36
		line.content_margin_right = 36
		for state in ["normal", "hover", "pressed", "hover_pressed"]:
			b.add_theme_stylebox_override(state, line)
	b.pressed.connect(pressed)
	return b
