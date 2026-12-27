class_name Hud
extends Control
## Everything written on the screen: prompts, the countdown, the race corner and the results.

var me := 0
var rival := "Robot"
var said := ""
var _low := Style.fade(Vector2(0, 1), Vector2(0, 0), 0.8)
var _side := Style.fade(Vector2(0, 0), Vector2(1, 0), 0.9)
var _count := Style.label("", 300, 800, 8)
var _prompt: HBoxContainer
var _corner: RaceCorner
var _results := Results.new()


func _init(track: Track) -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	_corner = RaceCorner.new(track)


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	for part: Control in [_low, _side, _corner, _results, _count]:
		add_child(part)
	_low.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	_low.offset_top = -430
	_side.set_anchors_and_offsets_preset(PRESET_LEFT_WIDE)
	_side.offset_right = 900
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_count.add_theme_color_override("font_shadow_color", Color(Style.FADE, 0.35))
	_count.add_theme_constant_override("shadow_outline_size", 24)
	_count.set_anchors_and_offsets_preset(PRESET_CENTER)
	_count.grow_horizontal = GROW_DIRECTION_BOTH
	_count.position.y -= 300   # above the cars
	_corner.set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT)
	_results.set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT)
	hide_panels()


## One line at the bottom of the screen: in the middle, or on the left under the results.
func say(text: String, count := "") -> void:
	_count.text = count
	if text == said:
		return
	said = text
	if _prompt:
		_prompt.queue_free()
	_prompt = Style.prompt(text)
	add_child(_prompt)
	_prompt.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	_prompt.offset_left = Style.EDGE
	_prompt.offset_right = -Style.EDGE
	_prompt.offset_top = -Style.EDGE - 70
	_prompt.offset_bottom = -Style.EDGE
	_prompt.alignment = BoxContainer.ALIGNMENT_BEGIN if _results.visible else BoxContainer.ALIGNMENT_CENTER


## Which parts to show: neither race nor results while waiting for the first race.
func show_race(race: Race) -> void:
	_show(true, false)
	_corner.show_race(race, me)


func show_results(race: Race) -> void:
	_show(false, true)
	_results.show_race(race, verdict(race), range(race.cars.size()).map(func(car: int) -> String: return "You" if car == me else rival))


func verdict(race: Race) -> String:
	if race.cars.size() == 1:
		return "Finished"
	return "You win" if race.winner == me else rival + " wins"


func hide_panels() -> void:
	_show(false, false)


func _show(race: bool, results: bool) -> void:
	_corner.visible = race
	_low.visible = not results
	_results.visible = results
	_side.visible = results


## The track from above, filling in as you go round, with your place and lap beside it.
class RaceCorner extends Control:
	const SCALE := 6.8
	const STEP := 0.8
	var _track: Track
	var _path := PackedVector2Array()   # from the start line all the way round to it
	var _along := PackedFloat32Array()  # how far round the track each point is
	var _shift: Vector2
	var _race: Race
	var _me := 0
	var _place_font := Style.font(800, 4)
	var _suffix_font := Style.font(700, 1)
	var _lap_font := Style.font(500)

	func _init(track: Track) -> void:
		_track = track
		var box := Rect2(Vector2(track.pos[0].x, track.pos[0].z) * SCALE, Vector2.ZERO)
		for p in track.pos:
			box = box.expand(Vector2(p.x, p.z) * SCALE)
		_shift = Vector2(Style.EDGE + 4, -Style.EDGE - 4) - Vector2(box.position.x, box.end.y)
		for i in ceili(track.length / STEP) + 1:
			var s := minf(i * STEP, track.length)
			if track.pose(Race.LINE + s).basis.y.y > 0.85:   # a loop seen from above is only a smudge
				_along.append(s)
				_path.append(_at(Race.LINE + s))

	func _at(dist: float) -> Vector2:
		var p := _track.pose(dist).origin
		return Vector2(p.x, p.z) * SCALE + _shift

	func show_race(race: Race, me: int) -> void:
		_race = race
		_me = me
		queue_redraw()

	func _draw() -> void:
		var mine := _race.cars[_me]
		var lap := clampi(_race.laps_done(_me), 0, _race.laps - 1)
		var gone := clampf(mine.dist - Race.LINE - lap * _track.length, 0, _track.length)
		draw_polyline(_path, Style.TRACK_AHEAD, 8, true)
		var done := _path.slice(0, _along.bsearch(gone))
		done.append(_at(Race.LINE + gone))
		if done.size() > 1:
			draw_polyline(done, Style.TRACK, 8, true)
		var line := _path[0]
		draw_line(line + Vector2(0, -14), line + Vector2(0, 14), Style.TEXT, 5, true)
		for i in _race.cars.size():
			if i != _me:
				_dot(i, 9)
		_dot(_me, 11)

		var left := 385.0
		draw_string(_lap_font, Vector2(left, -70), "Lap %d of %d" % [lap + 1, _race.laps], HORIZONTAL_ALIGNMENT_LEFT, -1, 38, Style.QUIET)
		if _race.cars.size() == 1:
			return
		var place := str(_race.place(_me))
		draw_string(_place_font, Vector2(left, -126), place, HORIZONTAL_ALIGNMENT_LEFT, -1, 132, Style.TEXT)
		var wide := _place_font.get_string_size(place, HORIZONTAL_ALIGNMENT_LEFT, -1, 132).x
		draw_string(_suffix_font, Vector2(left + wide, -126), "st" if place == "1" else "nd", HORIZONTAL_ALIGNMENT_LEFT, -1, 58, Style.TEXT)

	func _dot(car: int, radius: float) -> void:
		var at := _at(_race.cars[car].dist)
		draw_circle(at, radius + 4, Style.TEXT, true, -1, true)
		draw_circle(at, radius, Style.CARS[_race.cars[car].model], true, -1, true)


## Who won, and every lap time.
class Results extends Control:
	const COLUMNS := [360.0, 610.0]   # right-hand edge of each car's times
	var _race: Race
	var _verdict := ""
	var _names := []
	var _title := Style.font(800, 5)
	var _plain := Style.font(500)
	var _total := Style.font(800, 1)

	func show_race(race: Race, verdict: String, names: Array) -> void:
		_race = race
		_verdict = verdict
		_names = names
		queue_redraw()

	func _draw() -> void:
		var left := float(Style.EDGE)
		var row := minf(76, 440.0 / _race.laps)   # up to 10 laps fit
		var size := mini(40, int(row * 0.8))
		var top := -338 - row * (_race.laps - 1)
		draw_string(_title, Vector2(left - 5, top - 190), _verdict, HORIZONTAL_ALIGNMENT_LEFT, -1, 116, Style.TEXT)
		for car in _names.size():
			var wide := _right(_plain, _names[car], COLUMNS[car], top - 78, 40, Style.TEXT)
			draw_circle(Vector2(COLUMNS[car] - wide - 26, top - 92), 12, Style.CARS[_race.cars[car].model], true, -1, true)
		for lap in _race.laps:
			var y := top + lap * row
			draw_string(_plain, Vector2(left, y), "Lap %d" % (lap + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, size, Style.QUIET)
			for car in _names.size():
				_right(_plain, _clock(_race.lap_time(car, lap)), COLUMNS[car], y, size, Style.TEXT)
		draw_line(Vector2(left, -302), Vector2(COLUMNS[_names.size() - 1], -302), Color(1, 1, 1, 0.3), 3)
		draw_string(_plain, Vector2(left, -226), "Total", HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Style.QUIET)
		for car in _names.size():
			_right(_total, _clock(_race.total_time(car)), COLUMNS[car], -226, 52, Style.TEXT)

	func _right(with: Font, text: String, edge: float, y: float, size: int, color: Color) -> float:
		var wide := with.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		draw_string(with, Vector2(edge - wide, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
		return wide

	## Seconds as 12.34 or 1:02.34.
	static func _clock(seconds: float) -> String:
		return "%.2f" % seconds if seconds < 60 else "%d:%05.2f" % [int(seconds / 60), fmod(seconds, 60)]
