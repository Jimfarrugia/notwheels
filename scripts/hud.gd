class_name Hud
extends Control
## Everything written on the screen: messages, the countdown, the race panel and the results.

const NAMES := ["You", "Blue"]
const COLORS := [Color(0.25, 0.85, 0.35), Color(0.35, 0.55, 1.0)]
const MARGIN := 36

var _message := _label(52)
var _count := _label(260)
var _racing := PanelContainer.new()
var _map: TrackMap
var _place := _label(64)
var _lap := _label(32)
var _results := PanelContainer.new()
var _times := GridContainer.new()


func _init(track: Track) -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	_map = TrackMap.new(track)
	var words := VBoxContainer.new()
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", -6)
	words.add_child(_place)
	words.add_child(_lap)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	row.add_child(_map)
	row.add_child(words)
	_racing.add_child(row)
	_times.columns = 1 + NAMES.size()
	_times.add_theme_constant_override("h_separation", 36)
	_results.add_child(_times)


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	for label: Label in [_message, _count]:
		add_child(label)
	_message.set_anchors_and_offsets_preset(PRESET_CENTER_BOTTOM, PRESET_MODE_MINSIZE, MARGIN)
	_count.set_anchors_and_offsets_preset(PRESET_CENTER, PRESET_MODE_MINSIZE)
	_count.position.y -= 200   # above the cars
	for label: Label in [_message, _count]:
		label.grow_horizontal = GROW_DIRECTION_BOTH
	_message.grow_vertical = GROW_DIRECTION_BEGIN
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.04, 0.035, 0.03, 0.62)
	back.set_corner_radius_all(18)
	back.set_content_margin_all(18)
	for panel: PanelContainer in [_racing, _results]:
		panel.add_theme_stylebox_override("panel", back)
		add_child(panel)
		panel.set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT, PRESET_MODE_MINSIZE, MARGIN)
		panel.grow_vertical = GROW_DIRECTION_BEGIN


func _label(size: int) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_constant_override("outline_size", size / 4)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label


func say(message: String, count := "") -> void:
	_message.text = message
	_count.text = count


## Track map, position and lap for one car.
func show_race(race: Race, me: int) -> void:
	_racing.show()
	_results.hide()
	_place.text = "1st" if race.place(me) == 1 else "2nd"
	_lap.text = "Lap %d/%d" % [clampi(race.laps_done(me) + 1, 1, Race.LAPS), Race.LAPS]
	_map.show_cars(race.cars, me)


func show_results(race: Race) -> void:
	_racing.hide()
	if _results.visible:
		return
	_results.show()
	for old in _times.get_children():
		_times.remove_child(old)
		old.queue_free()
	_cell("", Color.WHITE)
	for i in NAMES.size():
		_cell(NAMES[i], COLORS[i])
	for lap in Race.LAPS:
		_cell("Lap %d" % (lap + 1), Color(1, 1, 1, 0.7))
		for i in NAMES.size():
			_cell(_clock(race.lap_time(i, lap)), Color.WHITE)
	_cell("Total", Color(1, 1, 1, 0.7))
	for i in NAMES.size():
		_cell(_clock(race.total_time(i)), COLORS[i])


func hide_panels() -> void:
	_racing.hide()
	_results.hide()


func _cell(text: String, color: Color) -> void:
	var label := _label(34)
	label.text = text
	label.add_theme_color_override("font_color", color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if _times.get_child_count() % _times.columns == 0 else HORIZONTAL_ALIGNMENT_RIGHT
	_times.add_child(label)


## Seconds as 12.34 or 1:02.34. A dash for a lap that wasn't finished.
static func _clock(seconds: float) -> String:
	if seconds < 0:
		return "–"
	return "%.2f" % seconds if seconds < 60 else "%d:%05.2f" % [int(seconds / 60), fmod(seconds, 60)]


## The track from above, with a dot for each car.
class TrackMap extends Control:
	const SCALE := 5.0
	var _path := PackedVector2Array()
	var _track: Track
	var _dots := PackedVector2Array()
	var _me := 0
	var _offset: Vector2

	func _init(track: Track) -> void:
		_track = track
		for i in range(0, track.pos.size(), 6):
			_path.append(Vector2(track.pos[i].x, track.pos[i].z) * SCALE)
		_path.append(_path[0])
		var box := Rect2(_path[0], Vector2.ZERO)
		for p in _path:
			box = box.expand(p)
		box = box.grow(12)
		custom_minimum_size = box.size
		for i in _path.size():
			_path[i] -= box.position
		_offset = box.position

	func show_cars(cars: Array[RaceCar], me: int) -> void:
		_me = me
		_dots.clear()
		for car in cars:
			var at := _track.pose(car.dist).origin
			_dots.append(Vector2(at.x, at.z) * SCALE - _offset)
		queue_redraw()

	func _draw() -> void:
		draw_polyline(_path, Color(0, 0, 0, 0.55), 11, true)
		draw_polyline(_path, Color(1, 0.45, 0.08), 5, true)
		var line := _track.pose(Race.LINE)
		var across := Vector2(line.basis.x.x, line.basis.x.z) * 8
		var at := Vector2(line.origin.x, line.origin.z) * SCALE - _offset
		draw_line(at - across, at + across, Color.WHITE, 3, true)
		for i in range(_dots.size() - 1, -1, -1):   # the player's dot on top
			draw_circle(_dots[i], 9 if i == _me else 7, Color.WHITE if i == _me else Color.BLACK, true, -1, true)
			draw_circle(_dots[i], 6.5 if i == _me else 5.5, COLORS[i], true, -1, true)
