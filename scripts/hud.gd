class_name Hud
extends Control
## Everything written on the screen: prompts, the countdown, who has joined, the race corner, the abilities, what was won and the results.

signal chosen(what: String)   # one of the choices beside the results

const TALK := 84   # height of the line under the choices after a race between PCs

var me := 0
var names := []   # of each car's driver
var said := ""
var _low := Style.fade(Vector2(0, 1), Vector2(0, 0), 0.8)
var _side := Style.fade(Vector2(0, 0), Vector2(1, 0), 0.9)
var _count := Style.label("", 300, 800, 8)
var _prompt: HBoxContainer
var _corner := RaceCorner.new()
var _results := Results.new()
var _abilities := Abilities.new()
var _timer := Timed.new()
var _players := Players.new()
var _prize := Prize.new()
var _offer := HBoxContainer.new()
var _offered := []
var _may_choose := false
var _tags := Tags.new()


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	for part: Control in [_tags, _low, _side, _corner, _abilities, _timer, _results, _players, _prize, _offer, _count]:
		add_child(part)
	_low.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	_low.offset_top = -430
	_side.set_anchors_and_offsets_preset(PRESET_LEFT_WIDE)
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_count.add_theme_color_override("font_shadow_color", Color(Style.FADE, 0.35))
	_count.add_theme_constant_override("shadow_outline_size", 24)
	_count.set_anchors_and_offsets_preset(PRESET_CENTER)
	_count.grow_horizontal = GROW_DIRECTION_BOTH
	_count.position.y -= 300   # above the cars
	_corner.set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT)
	_abilities.set_anchors_and_offsets_preset(PRESET_BOTTOM_RIGHT)
	_timer.set_anchors_and_offsets_preset(PRESET_BOTTOM_RIGHT)
	_results.set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT)
	_players.set_anchors_and_offsets_preset(PRESET_CENTER_LEFT)
	_prize.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_offer.position = Vector2(Style.EDGE, 1080 - Style.EDGE - 78)
	_offer.add_theme_constant_override("separation", 6)
	_show(null)


## The track to draw in the corner.
func show_track(track: Track) -> void:
	_corner.use(track)


## The abilities this player has, by name, for the row in the other corner.
func show_abilities(names_of: Array) -> void:
	_abilities.fill(names_of)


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
	var clear := _corner.lap_ends() + 30
	if not _corner.visible or (1920 - _prompt.get_combined_minimum_size().x) / 2 >= clear:
		return
	if not _abilities.visible:   # finished: there's room to the right of the corner, even for four players
		_prompt.offset_left = clear
	elif "! " in text:   # racing: the abilities are on the right, so it goes on two lines
		var line := _prompt.get_child(0) as Label
		line.text = text.replace("! ", "!\n")
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_prompt.grow_vertical = GROW_DIRECTION_BEGIN


## Who has joined the race about to start: for each, the car's model, the name and what they're doing.
func show_players(rows: Array) -> void:
	_show(_players if rows else null)
	if _players.rows != rows:
		_players.rows = rows
		_players.queue_redraw()


## `timed` in a Time Trial, which has no abilities: the time is in their place, and stops at the finish.
func show_race(race: Race, timed := false, ghost: Ghost = null) -> void:
	_show(_corner)
	_corner.ghost = ghost.dist if ghost else INF
	_corner.ghost_color = Style.CARS[ToyCar.PAINTS.keys().find(ghost.run.car)] if ghost else Color.WHITE
	_timer.visible = timed
	_timer.show_race(race, me)
	_corner.show_race(race, me)
	_abilities.visible = not race.finished(me)   # they're no use after that, and what is said then can be long
	_abilities.show_race(race, me)


## Something the player has just won: a car, which the game shows, or an ability.
func show_prize(prize: String) -> void:
	_show(_prize)
	_prize.fill(prize)


## `talking` leaves room for what say() writes under the choices. `trial` is what came of a Time Trial: see _judge_run() in game.gd.
## `cup` is the one this race has just won, and `against` how hard the bot was.
func show_results(race: Race, talking := false, trial := {}, cup := "", against := "") -> void:
	_show(_results)
	if trial or cup:
		_side.offset_right = 1920   # the medal or cup is further to the right
	_results.show_race(race, "New Best Time!" if trial.get("new") else verdict(race), names, TALK if talking else 0, trial, cup, against)
	_offer.position.y = 1080 - Style.EDGE - 78 - (TALK if talking else 0)


## What to do next, in a row under the results, if there's anything. Until it's `ready` it's faint, and choosing does nothing.
func offer(choices: Array, ready: bool) -> void:
	_may_choose = ready
	_offer.modulate.a = 1.0 if ready else 0.45
	if not choices:
		_offer.hide()
		return
	if _offer.visible and choices == _offered:
		return
	_offered = choices
	for old in _offer.get_children():
		_offer.remove_child(old)
		old.queue_free()
	_offer.add_child(Style.prompt("{space} |"))
	for text: String in choices:
		var button := Style.choice(text)
		button.add_theme_font_size_override("font_size", 46)
		button.add_theme_color_override("font_outline_color", Color(Style.FADE, 0.6))   # the last ones can be over the bright track
		button.add_theme_constant_override("outline_size", 12)
		for side: Side in [SIDE_LEFT, SIDE_RIGHT]:   # closer together than in the menus, or five don't fit across
			button.get_theme_stylebox("normal").set_content_margin(side, 28)
		if Input.mouse_mode == Input.MOUSE_MODE_HIDDEN:   # between PCs. Lying unseen over a choice, it would light it up
			button.mouse_filter = MOUSE_FILTER_IGNORE
		button.pressed.connect(func() -> void:
			if _may_choose:
				chosen.emit(text))
		_offer.add_child(button)
	_offer.show()
	var row := _offer.get_children().slice(1)
	for i in row.size():   # every arrow key moves along the row, and round from the end to the start
		for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
			row[i].set_focus_neighbor(side, row[(i + (1 if side in [SIDE_RIGHT, SIDE_BOTTOM] else -1)) % row.size()].get_path())
	row[0].grab_focus()


## Nothing but the replay, with one line under it.
func watch(hint: String) -> void:
	_show(null)
	_low.hide()
	_tags.names = {}
	say(hint)
	for part in _prompt.find_children("*", "Label", false, false):   # no fade behind it, and it can be over the bright track
		part.add_theme_color_override("font_outline_color", Color(Style.FADE, 0.6))
		part.add_theme_constant_override("outline_size", 12)


## The row again, lit where it was left.
func bring_back() -> void:
	_offer.show()
	_offer.get_child(_offered.find("Watch Replay") + 1).grab_focus()


func verdict(race: Race) -> String:
	if race.cars.size() == 1:
		return "Finished"
	if race.winner == me:
		return "You win!"
	return names[race.winner] + " wins" if race.cars.size() == 2 else "You're " + ordinal(race.place(me))


static func ordinal(n: int) -> String:
	return str(n) + ["st", "nd", "rd", "th"][n - 1]


## Write names over the cars if there are more than two to tell apart. Your own only needs one when the camera isn't behind it.
func tag(racers: Array[Racer], mine_too: bool) -> void:
	_tags.names = {}
	for car in racers.size():
		if racers.size() > 2 and racers[car].visible and (mine_too or car != me):
			_tags.names[racers[car]] = names[car]


## Which part to show, if any.
func _show(part: Control) -> void:
	for each: Control in [_corner, _abilities, _timer, _results, _players, _prize]:
		each.visible = each == part
	if part != _results:
		_offer.hide()
	_low.visible = part != _results
	_side.visible = part in [_results, _players]
	_side.offset_right = 900 if names.size() < 3 or part == _players else 1500


## Names that follow the cars around the screen.
class Tags extends Control:
	var names := {}   # by Racer
	var _font := Style.font(700)

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var cam := get_viewport().get_camera_3d()
		var taken: Array[Rect2] = []
		for car: Racer in names:
			var at := car.get_global_transform_interpolated().origin + Vector3.UP * (car.car.height + 0.164)
			if not cam.is_position_behind(at):
				var spot := cam.unproject_position(at) - Vector2(150, 0)
				while taken.any(func(other: Rect2) -> bool: return other.intersects(Rect2(spot, Vector2(130, 32)))):
					spot.y -= 8   # stack names up when cars are close together
				taken.append(Rect2(spot, Vector2(130, 32)))
				draw_string_outline(_font, spot, names[car], HORIZONTAL_ALIGNMENT_CENTER, 300, 30, 10, Color(Style.FADE, 0.6))
				draw_string(_font, spot, names[car], HORIZONTAL_ALIGNMENT_CENTER, 300, 30, Style.TEXT)


## Everyone who has joined, a line each.
class Players extends Control:
	const ROW := 84
	var rows := []
	var _title := Style.font(800, 3)
	var _name := Style.font(700, 1)
	var _plain := Style.font(500)

	func _draw() -> void:
		var top := -ROW * (Link.MOST + 1) / 2.0   # stays put as others join
		draw_string(_title, Vector2(Style.EDGE - 4, top), "Players", HORIZONTAL_ALIGNMENT_LEFT, -1, 92, Style.TEXT)
		for i in Link.MOST:
			var y := top + 60 + ROW * (i + 0.6)
			if i < rows.size():
				draw_circle(Vector2(Style.EDGE + 14, y - 16), 14, Style.CARS[rows[i][0]], true, -1, true)
				draw_string(_name, Vector2(Style.EDGE + 52, y), rows[i][1], HORIZONTAL_ALIGNMENT_LEFT, -1, 46, Style.TEXT)
				draw_string(_plain, Vector2(Style.EDGE + 320, y), rows[i][2], HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Style.QUIET)
			elif i == rows.size():
				draw_string(_plain, Vector2(Style.EDGE + 52, y), "Room for %d more" % (Link.MOST - i), HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Color(Style.TEXT, 0.5))


## The track from above, filling in as you go round, with your place and lap beside it.
class RaceCorner extends Control:
	const SCALE := 6.8        # pixels a unit...
	const WIDEST := 310.0     # ...or less, if the track would be bigger than this: beside it is your place
	const STEP := 0.8
	const STEEP := 0.75       # less upright than this is a loop. The Attic's slopes, at 0.83, have a bend on them
	const LEFT := 385.0       # of the place and the lap
	var _track: Track
	var _path := PackedVector2Array()   # from the start line all the way round to it
	var _along := PackedFloat32Array()  # how far round the track each point is
	var _scale := SCALE
	var _shift: Vector2
	var ghost := INF          # how far the ghost has gone, if there is one
	var ghost_color: Color
	var _race: Race
	var _me := 0
	var _place_font := Style.font(800, 4)
	var _suffix_font := Style.font(700, 1)
	var _lap_font := Style.font(500)

	func use(track: Track) -> void:
		_track = track
		_path.clear()
		_along.clear()
		var box := Rect2(Vector2(track.pos[0].x, track.pos[0].z), Vector2.ZERO)
		for p in track.pos:
			box = box.expand(Vector2(p.x, p.z))
		_scale = minf(SCALE, WIDEST / maxf(box.size.x, box.size.y))
		box = Rect2(box.position * _scale, box.size * _scale)
		_shift = Vector2(Style.EDGE + 4, -Style.EDGE - 4) - Vector2(box.position.x, box.end.y)
		for i in ceili(track.length / STEP) + 1:
			var s := minf(i * STEP, track.length)
			if track.pose(Race.LINE + s).basis.y.y > STEEP:   # a loop seen from above is only a smudge
				_along.append(s)
				_path.append(_at(Race.LINE + s))

	## How far the lap count reaches from the left.
	func lap_ends() -> float:
		var laps := _race.laps if _race else 0
		return LEFT + _lap_font.get_string_size(_lap_text(laps if laps else 999, laps), HORIZONTAL_ALIGNMENT_LEFT, -1, 38).x

	## A Free Ride has no number of laps to be out of.
	func _lap_text(lap: int, laps: int) -> String:
		return "Lap %d of %d" % [lap, laps] if laps else "Lap %d" % lap

	func _at(dist: float) -> Vector2:
		var p := _track.pose(dist).origin
		return Vector2(p.x, p.z) * _scale + _shift

	func show_race(race: Race, me: int) -> void:
		_race = race
		_me = me
		queue_redraw()

	func _draw() -> void:
		var mine := _race.cars[_me]
		var lap := clampi(_race.laps_done(_me), 0, _race.laps - 1) if _race.laps else maxi(_race.laps_done(_me), 0)
		var gone := clampf(mine.dist - Race.LINE - lap * _track.length, 0, _track.length)
		draw_polyline(_path, Style.TRACK_AHEAD, 8, true)
		var done := _path.slice(0, _along.bsearch(gone))
		done.append(_at(Race.LINE + gone))
		if done.size() > 1:
			draw_polyline(done, Style.TRACK, 8, true)
		var line := _path[0]
		draw_line(line + Vector2(0, -14), line + Vector2(0, 14), Style.TEXT, 5, true)
		if ghost < INF:   # half see-through, like itself
			draw_circle(_at(ghost), 9, Color(ghost_color, 0.5), true, -1, true)
			draw_circle(_at(ghost), 11, Color(Style.TEXT, 0.5), false, 4, true)
		for i in _race.cars.size():
			if i != _me and i not in _race.out:
				_dot(i, 9)
		_dot(_me, 11)

		var left := LEFT
		draw_string(_lap_font, Vector2(left, -70), _lap_text(lap + 1, _race.laps), HORIZONTAL_ALIGNMENT_LEFT, -1, 38, Style.QUIET)
		if _race.cars.size() == 1:
			return
		var place := str(_race.place(_me))
		draw_string(_place_font, Vector2(left, -126), place, HORIZONTAL_ALIGNMENT_LEFT, -1, 132, Style.TEXT)
		var wide := _place_font.get_string_size(place, HORIZONTAL_ALIGNMENT_LEFT, -1, 132).x
		draw_string(_suffix_font, Vector2(left + wide, -126), Hud.ordinal(_race.place(_me)).right(2), HORIZONTAL_ALIGNMENT_LEFT, -1, 58, Style.TEXT)

	## With more than two cars, the others' dots have their player's number in them.
	func _dot(car: int, radius: float) -> void:
		var at := _at(_race.cars[car].dist)
		var numbered := _race.cars.size() > 2 and car != _me
		draw_circle(at, radius + 4, Style.TEXT, true, -1, true)
		draw_circle(at, radius + (1 if numbered else 0), Style.CARS[_race.cars[car].model], true, -1, true)
		if numbered:
			draw_string(_place_font, at + Vector2(-10, 6), str(car + 1), HORIZONTAL_ALIGNMENT_CENTER, 20, 17, Style.INK)


## A picture of each ability this player has earned, with its key underneath. It drains while it works, down to a ghost, which fills up
## from the bottom until it can be used again.
class Abilities extends Control:
	const SIZE := 130.0
	const GAP := 26.0
	const GHOST := 0.25
	const FILLING := 0.6
	var _slots := []   # for each, which ability it is, its picture and its key
	var _left := {}    # by ability, how much of the picture is at full strength, from the bottom...
	var _filled := {}  # ...and up to where it has filled

	func fill(names_of: Array) -> void:
		for slot: Array in _slots:
			slot[2].queue_free()
		_slots.clear()
		var x := -Style.EDGE - names_of.size() * SIZE - (names_of.size() - 1) * GAP
		for ability in Menu.ABILITIES.size():
			var called: String = Menu.ABILITIES.keys()[ability]
			if called not in names_of:
				continue
			var key := Style.prompt("{%d}" % (ability + 1))
			key.alignment = BoxContainer.ALIGNMENT_CENTER
			key.scale = Vector2.ONE * 0.75
			key.size.x = SIZE / 0.75
			key.position = Vector2(x, -Style.EDGE - 50)
			add_child(key)
			_slots.append([ability, load("res://assets/abilities/%s.svg" % called.to_snake_case()), key])
			x += SIZE + GAP

	func show_race(race: Race, me: int) -> void:
		for slot: Array in _slots:
			var ability: RaceCar.Ability = slot[0]
			var works := ability != RaceCar.Ability.OIL   # oil is out of this player's hands at once
			_filled[ability] = race.charge(me, ability)
			var ready: bool = _filled[ability] == 1
			_left[ability] = 1.0 if ready else Race.left_of(race.last_use(me, ability), ability, race.clock) if works else 0.0
			slot[2].modulate.a = 1.0 if ready else GHOST
		queue_redraw()

	func _draw() -> void:
		for slot: Array in _slots:
			var picture: Texture2D = slot[1]
			var at := Vector2(slot[2].position.x, slot[2].position.y - SIZE - 10)
			var left: float = _left.get(slot[0], 1.0)
			var filled := maxf(left, _filled.get(slot[0], 1.0))
			for band: Array in [[0.0, left, 1.0], [left, filled, FILLING], [filled, 1.0, GHOST]]:   # from the bottom up
				var part := Rect2(0, 1 - band[1], 1, band[1] - band[0])
				if part.has_area():
					var all := picture.get_size()
					draw_texture_rect_region(picture, Rect2(at + part.position * SIZE, part.size * SIZE), Rect2(part.position * all, part.size * all), Color(1, 1, 1, band[2]))


## The time so far, which the medals go by.
class Timed extends Control:
	var _font := Style.font(800, 1)
	var _now := ""

	func show_race(race: Race, me: int) -> void:
		var seconds := race.total_time(me) if race.finished(me) else race.clock if race.stage == Race.Stage.RACING else 0.0
		_now = Results._clock(seconds)
		queue_redraw()

	func _draw() -> void:
		var at := Vector2(-Style.EDGE - 500, -66)
		draw_string_outline(_font, at, _now, HORIZONTAL_ALIGNMENT_RIGHT, 500, 84, 14, Color(Style.FADE, 0.6))
		draw_string(_font, at, _now, HORIZONTAL_ALIGNMENT_RIGHT, 500, 84, Style.TEXT)


## A large medal or cup, by its name in Unlocks.CUPS, or "" for its empty place. It gleams now and then, and glows as its trophy does.
class MedalPicture extends TextureRect:
	const GLOWS := {"Bronze": Color(0.80, 0.58, 0.42), "Silver": Color(0.42, 0.56, 0.74), "Gold": Color(1.0, 0.62, 0.2)}
	const WIDE := 2.3   # how many times the medal's own width the glow is
	var _glow := ColorRect.new()
	var _sheen := ShaderMaterial.new()
	var _shown := 0.0   # seconds

	func _init() -> void:
		_sheen.shader = preload("res://effects/medal_sheen.gdshader")
		expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		show_behind_parent = true   # or the glow would lie over the words round it
		_glow.show_behind_parent = true
		_glow.material = ShaderMaterial.new()
		_glow.material.shader = preload("res://effects/medal_glow.gdshader")
		add_child(_glow)
		resized.connect(_spread)

	func _ready() -> void:   # a size given before this isn't announced
		_spread()
		visibility_changed.connect(func() -> void: _shown = 0)

	func _process(delta: float) -> void:
		if is_visible_in_tree():
			_shown += delta
			_sheen.set_shader_parameter("shown", _shown)

	func fill(metal: String, what := "medal") -> void:
		texture = load("res://assets/%s_%s.svg" % [what, metal.to_lower() if metal else "none"])
		material = _sheen if metal else null
		_glow.visible = metal in GLOWS
		if _glow.visible:
			_glow.material.set_shader_parameter("shine", GLOWS[metal])

	func _spread() -> void:
		_glow.size = Vector2.ONE * minf(size.x, size.y) * WIDE
		_glow.position = (size - _glow.size) / 2


## "You won the Not Rod!", an ability's picture with what it does, or a medal's.
class Prize extends VBoxContainer:
	const NO_THE := ["007", "Chomper"]   # cars with a name of their own
	var _shown := ""

	func fill(prize: String) -> void:
		var medal := prize.ends_with(Unlocks.MEDAL)
		if prize == _shown:
			return
		_shown = prize
		for old in get_children():
			old.queue_free()
		alignment = ALIGNMENT_END
		offset_bottom = -Style.EDGE - 100   # above the prompt
		var ability := prize in Menu.ABILITIES
		if ability:
			add_child(Style.picture(load("res://assets/abilities/%s.svg" % prize.to_snake_case()), 460, true))
		elif medal:
			var picture := MedalPicture.new()
			picture.custom_minimum_size.y = 460
			add_child(picture)
			picture.fill(prize.trim_suffix(Unlocks.MEDAL))
		_say("You won %s%s!" % ["" if ability or prize in NO_THE else "the ", prize], 92, 800)
		if ability:
			_say(Menu.ABILITIES[prize], 44, 600)
		elif prize.ends_with(Unlocks.TROPHY):
			_say("You beat the bot on every level, on " + Unlocks.takes(prize.trim_suffix(Unlocks.TROPHY)), 44, 600)

	func _say(text: String, high: int, weight: int) -> void:
		var line := Style.label(text, high, weight)
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		line.add_theme_color_override("font_shadow_color", Color(Style.FADE, 0.35))
		line.add_theme_constant_override("shadow_outline_size", 24 if high > 60 else 14)
		add_child(line)


## Who won, every lap time, and a cup if this race won one. After a Time Trial, the best time and the medals too.
class Results extends Control:
	const COLUMNS := [400.0, 650.0, 900.0, 1150.0]   # right-hand edge of each car's times
	const PLACE := 50.0                              # height of the line with everyone's place, if there are more than two
	const SAYS := 560.0                              # after a Time Trial, where what is said about a time starts...
	const MEDAL := Rect2(995, -735, 260, 260)         # ...and the medal, or after a race the cup
	const SMALL := [preload("res://assets/medal_bronze.svg"), preload("res://assets/medal_silver.svg"), preload("res://assets/medal_gold.svg")]   # kept, or they come out white
	var _medal := MedalPicture.new()
	var _race: Race
	var _trial := {}
	var _cup := ""
	var _against := ""
	var _verdict := ""
	var _names := []
	var _under := 0.0   # room to leave at the bottom, besides that for the choices
	var _title := Style.font(800, 5)
	var _plain := Style.font(500)
	var _total := Style.font(800, 1)

	func _init() -> void:
		texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS   # for the small medals
		_medal.position = MEDAL.position
		_medal.size = MEDAL.size
		add_child(_medal)

	func show_race(race: Race, verdict: String, names: Array, under: float, trial: Dictionary, cup: String, against: String) -> void:
		_race = race
		_trial = trial
		_cup = cup
		_against = against
		_medal.visible = not trial.is_empty() or cup != ""
		if trial:
			_medal.fill(trial.medal)
		elif cup:
			_medal.fill(cup, "cup")
		_verdict = verdict
		_names = names
		_under = under + (PLACE if names.size() > 2 else 0.0)
		queue_redraw()

	func _draw() -> void:
		if _trial:
			_draw_trial()
			return
		if _cup:
			_under_medal("You won the %s Cup!" % _cup, -385, 52, 800)
			_under_medal("You beat the bot on " + _against, -320, 40, 500)
		var left := float(Style.EDGE)
		var row := minf(76, (440 - _under) / _race.laps)   # up to 10 laps fit
		var size := mini(40, int(row * 0.8))
		var total := -226 - _under
		var top := total - 112 - row * (_race.laps - 1)
		draw_string(_title, Vector2(left - 5, top - 190), _verdict, HORIZONTAL_ALIGNMENT_LEFT, -1, 116, Style.TEXT)
		var order := range(_names.size())   # with more than two cars, from first to last
		if order.size() > 2:
			order.sort_custom(func(a: int, b: int) -> bool: return _race.place(a) < _race.place(b))
		for column in order.size():
			var car: int = order[column]
			var edge: float = COLUMNS[column]
			var wide := _right(_plain, _names[car], edge, top - 78, 40, Style.TEXT)
			draw_circle(Vector2(edge - wide - 26, top - 92), 12, Style.CARS[_race.cars[car].model], true, -1, true)
			for lap: int in _race.crossings[car].size():
				_right(_plain, _clock(_race.lap_time(car, lap)), edge, top + lap * row, size, Style.TEXT)
			_right(_total, _clock(_race.total_time(car)) if _race.finished(car) else "Left", edge, total, 52, Style.TEXT)
			_right(_plain, str(_race.cars[car].crashes), edge, total + 54, 40, Style.TEXT)
			if order.size() > 2 and _race.finished(car):
				_right(_plain, Hud.ordinal(_race.place(car)), edge, total + 54 + PLACE, 36, Style.QUIET)
		for lap in _race.laps:
			draw_string(_plain, Vector2(left, top + lap * row), "Lap %d" % (lap + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, size, Style.QUIET)
		draw_line(Vector2(left, total - 76), Vector2(COLUMNS[_names.size() - 1], total - 76), Color(1, 1, 1, 0.3), 3)
		draw_string(_plain, Vector2(left, total), "Total", HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Style.QUIET)
		draw_string(_plain, Vector2(left, total + 54), "Crashes", HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Style.QUIET)

	## Fewer and larger things than after a race: the laps, the total, the best, and what it earned.
	func _draw_trial() -> void:
		var left := float(Style.EDGE)
		var edge := SAYS - 30
		draw_string(_title, Vector2(left - 5, -760), _verdict, HORIZONTAL_ALIGNMENT_LEFT, -1, 116, Style.TEXT)
		var laps := range(_race.laps).map(func(lap: int) -> float: return _race.lap_time(0, lap))
		for lap: int in _race.laps:
			var y := -630.0 + lap * 76
			draw_string(_plain, Vector2(left, y), "Lap %d" % (lap + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 48, Style.QUIET)
			_right(_plain, _clock(laps[lap]), edge, y, 48, Style.TEXT)
			if lap == laps.find(laps.min()):
				_say("Fastest lap", Vector2(SAYS, y))
		draw_line(Vector2(left, -435), Vector2(edge, -435), Color(1, 1, 1, 0.3), 3)
		draw_string(_plain, Vector2(left, -355), "Total", HORIZONTAL_ALIGNMENT_LEFT, -1, 48, Style.QUIET)
		_right(_total, _clock(_race.total_time(0)), edge, -355, 64, Style.TEXT)
		if _trial.new and _trial.before < INF:
			_say("%.2f faster" % ((Medals.shown(_trial.before) - Medals.shown(_race.total_time(0))) / 100.0), Vector2(SAYS, -355))
		if _trial.best < INF:
			draw_string(_plain, Vector2(left, -265), "Best Time", HORIZONTAL_ALIGNMENT_LEFT, -1, 48, Style.QUIET)
			_right(_plain, _clock(_trial.best), edge, -265, 48, Style.TEXT)
		_under_medal(_trial.medal + " Medal" if _trial.medal else "No Medal This Time", -385, 52, 800)
		for i: int in _trial.times.size():   # all three, with those this run was too slow for faint
			var reached: bool = Medals.shown(_race.total_time(0)) <= Medals.shown(_trial.times[i])
			var middle := MEDAL.get_center().x
			var y := -318.0 + i * 54
			draw_texture_rect(SMALL[i], Rect2(middle - 165, y - 36, 46, 46), false, Color(1, 1, 1, 1.0 if reached else 0.4))
			for part: Array in [[Unlocks.CUPS[i], HORIZONTAL_ALIGNMENT_LEFT], [_clock(_trial.times[i]), HORIZONTAL_ALIGNMENT_RIGHT]]:
				var at := Vector2(middle - 100, y)
				draw_string_outline(_plain, at, part[0], part[1], 265, 40, 12, Color(Style.FADE, 0.6))
				draw_string(_plain, at, part[0], part[1], 265, 40, Style.TEXT if reached else Color(Style.TEXT, 0.6))

	func _say(text: String, at: Vector2) -> void:   # it can be over the track, which is just as orange
		draw_string_outline(_total, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 40, 12, Color(Style.FADE, 0.8))
		draw_string(_total, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Style.TRACK)

	func _under_medal(text: String, y: float, size: int, weight: int) -> void:
		var at := Vector2(MEDAL.get_center().x - 350, y)
		draw_string_outline(Style.font(weight), at, text, HORIZONTAL_ALIGNMENT_CENTER, 700, size, 12, Color(Style.FADE, 0.6))
		draw_string(Style.font(weight), at, text, HORIZONTAL_ALIGNMENT_CENTER, 700, size, Style.TEXT)

	func _right(with: Font, text: String, edge: float, y: float, size: int, color: Color) -> float:
		var wide := with.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		draw_string(with, Vector2(edge - wide, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
		return wide

	## Seconds as 12.34 or 1:02.34.
	static func _clock(seconds: float) -> String:
		return "%.2f" % seconds if seconds < 60 else "%d:%05.2f" % [int(seconds / 60), fmod(seconds, 60)]
