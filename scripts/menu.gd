class_name Menu
extends Control
## The main menu, every choice before a race, and the screens over a paused one.
## Arrow keys and space, or the mouse. Escape goes back, and closes the game from the main menu.

signal online(hosting: bool)   # look for the other PCs
signal offline
signal ready_to_race           # everything is chosen
signal leave                   # quit the race
signal restart
signal car_changed             # after a race, or the player kept the one they had

const LAPS := [1, 3, 5, 10]   # 1 is only offered with the developer options on
enum Mode { RACE, TIME_TRIAL, FREE_RIDE }   # what "Single Player" offers, in the order of MODES. Between PCs it's always a race
const MODES := ["Race", "Time Trial", "Free Ride"]
const WORD := "GARAGE"   # typed on the main menu, it switches them on
static var settings := "user://settings.cfg"   # tests use their own
const VOLUMES := [100, 75, 50, 25, 0]
const TABS := ["Vehicles", "Abilities"]   # of the Collection
const ICON := 44    # how wide the picture in front of a line is...
const MEDAL := 60   # ...and a medal, which is round and has more to make out
const LINES := 10   # of maps at a time. More of them scroll
## Every ability, and what it does. Unlocks says where each is won. In the order of RaceCar.Ability. Their pictures are in assets/abilities/.
const ABILITIES := {"Rocket Boost": "A short burst of super speed.", "Sticky Tyres": "For a few seconds, no bend can throw you off the track.",
	"Oil Slick": "Oils rivals' lanes, so letting go barely slows them."}

# What has been chosen
var multiplayer_race := false
var mode := Mode.RACE
var level := 0              # its place in Level.all. The host's, if we joined
var random := false         # each race is on another level, picked by chance
var laps := 3               # 0 in a Free Ride
var car := 0                # never one that is still locked, unless a dev tool sets it

var difficulty := "Normal"  # the bot's: one of Autopilot.CARE

var title := ""
var showing_car := false    # look at one car, not the whole room...
var shown := 0              # ...this one, which may be locked
var looking := false        # for the PC hosting a race
var pausing := false        # the player opened the pause menu, so only they can close it
var waiting := false        # the race is held up for another PC
var music: Music            # for "Next Song" and "Now Playing"
var _playing := Control.new()   # "Now Playing", top right
var _song := Style.label("", 36, 600)
var _back := Callable()
var _typed := 0   # how much of WORD
var _menu := VBoxContainer.new()   # the heading, the lines and what is under them
var _scroll := ScrollContainer.new()
var _list := VBoxContainer.new()   # the lines
var _logo := TextureRect.new()
var _keys: HBoxContainer
var _tab := 0               # one of TABS
var _shelf: Control         # the abilities, in their tab
var _secret := VBoxContainer.new()   # over a car that is still locked
var _blips := AudioStreamPlayer.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var side := Style.fade(Vector2(0, 0), Vector2(1, 0), 0.9)
	add_child(side)
	side.set_anchors_and_offsets_preset(PRESET_LEFT_WIDE)
	side.offset_right = 1150
	_logo.texture = load("res://assets/logo.svg")
	_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_logo.position = Vector2(Style.EDGE - 10, Style.EDGE - 10)
	_logo.size = Vector2(850, 360)
	add_child(_logo)
	_secret.position = Vector2(917, 440)   # the car stands in the middle of this
	_secret.size.x = 560
	_secret.add_theme_constant_override("separation", 130)
	_secret.add_child(_centred("?", 190, 800))
	_secret.add_child(_outlined(_centred("", 40, 700)))
	add_child(_secret)
	add_child(_menu)
	_menu.add_theme_constant_override("separation", 14)
	_list.add_theme_constant_override("separation", 14)
	_scroll.follow_focus = true
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.add_child(_list)
	_menu.add_child(_scroll)
	_scroll.get_v_scroll_bar().value_changed.connect(_keep_in_sight)
	var saved := ConfigFile.new()
	saved.load(settings)
	_full_screen(saved.get_value("screen", "full", true))
	for bus: String in ["Sound", "Music"]:
		_set_volume(bus, saved.get_value("volume", bus, 100))
	var hard: Variant = saved.get_value("bot", "difficulty", "Normal")
	if hard is String and Autopilot.CARE.has(hard):
		difficulty = hard
	_blips.bus = "Sound"
	add_child(_blips)
	var shade := Style.fade(Vector2(1, 0), Vector2(0, 0), 0.9)
	(shade.texture as GradientTexture2D).fill = GradientTexture2D.FILL_RADIAL   # soft below as well as to the left
	_playing.add_child(shade)
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_playing.add_child(_outlined(_song))
	_song.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	add_child(_playing)
	_playing.hide()


## Asked every frame, because a song ends or is skipped at any time.
func _process(_delta: float) -> void:
	var song := music.title() if music and (pausing or waiting) else ""
	_playing.visible = song != ""
	if not _playing.visible or _song.text == "Now Playing: " + song:
		return
	_song.text = "Now Playing: " + song
	var font := _song.get_theme_font("font")
	var wide := minf(font.get_string_size(_song.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x + 2, 1300)
	_playing.size = Vector2(wide * 1.4 + Style.EDGE, Style.EDGE * 3)
	_playing.position = Vector2(1920 - _playing.size.x, 0)
	_song.position = Vector2(_playing.size.x - Style.EDGE - wide, Style.EDGE)
	_song.size = Vector2(wide, 50)


## A race is there to join, so go on from looking for it.
func found() -> void:
	if looking:
		_choose_car()


## While looking for a race, say what's wrong if something is.
func look(problem := "") -> void:
	var heading := problem if problem else "Looking for a race..."
	if looking and title != heading:
		_open(heading, [], _multi)
		looking = true


func main() -> void:
	offline.emit()
	_open("", [["Single Player", _single], ["Multiplayer", _multi], ["Collection", _collection], ["Settings", _settings], ["Quit", get_tree().quit]],
		get_tree().quit, 0, "{space} Choose | {esc} Quit")


## Over a paused race. The race carries on when this closes.
func pause() -> void:
	var what := "Race" if laps else "Ride"
	var choices := [["Continue", close], ["Next Song", func() -> void: music._next()], ["Settings", _settings], ["Quit " + what, leave.emit]]
	if not multiplayer_race:
		choices.insert(1, ["Restart " + what, restart.emit])
	_open("Paused", choices, close)
	pausing = true


## Over a race that is waiting for another PC. Someone tapping space to drive mustn't quit by accident.
## If the race could go on without someone, `missing` names them.
func wait(why: String, missing := "", carry_on := Callable()) -> void:
	var choices := [["Quit Race", leave.emit]]
	if missing:
		choices.push_front(["Continue Without " + missing, carry_on])
	if title != why or not visible or _list.get_child_count() != choices.size():
		_open(why, choices, leave.emit, -1, "{esc} Quit Race")
	waiting = true


func close() -> void:
	hide()
	pausing = false
	waiting = false


func _single() -> void:
	multiplayer_race = false
	_open("Single Player", MODES.map(func(named: String) -> Array: return [named, _choose_mode.bind(MODES.find(named))]), main, mode)


func _choose_mode(chosen: Mode) -> void:
	mode = chosen
	if mode == Mode.RACE:
		_choose_difficulty()
	else:
		laps = Medals.LAPS if mode == Mode.TIME_TRIAL else 0
		_choose_map()


func _choose_difficulty() -> void:
	ask_difficulty(_choose_map, _single)


## The last one starts lit up. Also before racing again, over the replay.
func ask_difficulty(then: Callable, back: Callable) -> void:
	var all := Autopilot.CARE.keys()
	_open("Difficulty", all.map(func(name: String) -> Array: return [name, _pick_difficulty.bind(name, then)]), back, all.find(difficulty))


func _pick_difficulty(chosen: String, then := _choose_map) -> void:
	difficulty = chosen
	_save("bot", "difficulty", difficulty)
	then.call()


func _multi() -> void:
	offline.emit()
	multiplayer_race = true
	mode = Mode.RACE
	laps = laps if laps else 3   # not left over from a Free Ride
	_open("Multiplayer", [["Host a Race", _host], ["Join a Race", _join]], main)


func _host() -> void:
	online.emit(true)
	_choose_map()


func _join() -> void:
	online.emit(false)
	looking = true
	look()


func _choose_map() -> void:
	var open := _open_levels()
	var choices := range(Level.all.size()).map(func(i: int) -> Array:
		return [Level.all[i].title, func() -> void:
			if i in open:
				level = i
				random = false
				_after_map()])
	choices.push_front(["Random", func() -> void:
		random = true
		roll()
		_after_map()])
	_open("Choose a Map", choices, _multi if multiplayer_race else _choose_difficulty if mode == Mode.RACE else _single, 0 if random else 1 + (level if level in open else 0))
	if not multiplayer_race:   # the best cup won on each, or the best medal
		for i in Level.all.size():
			var won := Unlocks.medal(Level.all[i]) if mode == Mode.TIME_TRIAL else Unlocks.cup(Level.all[i])
			_mark(1 + i, load("res://assets/%s_%s.svg" % ["medal" if mode == Mode.TIME_TRIAL else "cup", won.to_lower() if won else "none"]), MEDAL if mode == Mode.TIME_TRIAL else ICON)
	for i in Level.all.size():
		if i not in open:
			_lock(1 + i)   # under Random
			if mode == Mode.TIME_TRIAL:   # its name stays in line with those after a medal
				_list.get_child(1 + i).add_theme_constant_override("h_separation", 24 + MEDAL - ICON)
			_hint(1 + i, "Win the %s race to unlock." % Unlocks.before(Level.all[i]).title)


## Only a race has laps to choose.
func _after_map() -> void:
	if mode == Mode.RACE:
		_choose_laps()
	else:
		_choose_car()


## Those that can be raced on, by their place in Level.all.
func _open_levels() -> Array:
	return range(Level.all.size()).filter(func(i: int) -> bool: return multiplayer_race or Unlocks.is_open(Level.all[i]))


## Pick a level by chance, and another one than the last if there is one.
func roll(but_not := -1) -> void:
	var open := _open_levels()
	if open.size() > 1:
		open.erase(but_not)
	level = open.pick_random()


func _choose_laps() -> void:
	var offered := LAPS if developer() else LAPS.slice(1)
	var choices := offered.map(func(n: int) -> Array:
		return ["%d Lap%s" % [n, "" if n == 1 else "s"], func() -> void:
			laps = n
			_choose_car()])
	_open("How Many Laps?", choices, _choose_map, offered.find(3))   # not what was chosen last
	if not multiplayer_race and Level.all[level].id not in Unlocks.won():
		_note("Win over %d laps or more to earn something new" % Unlocks.FEWEST_LAPS if 1 in offered else "Win to earn something new")


func _choose_car() -> void:
	_open_cars("Choose a Vehicle", ready_to_race.emit, _multi if looking else _choose_laps if mode == Mode.RACE else _choose_map, "{space} Choose | {esc} Back")


## From the choices after a race. Going back keeps the car they raced.
func change_car() -> void:
	var raced := car
	var keep := func() -> void:
		car = raced
		car_changed.emit()
	_open_cars("Choose a Vehicle", car_changed.emit, keep, "{space} Choose | {esc} Back")


func _collection(tab := 0) -> void:
	_tab = tab
	if TABS[tab] == "Vehicles":
		_open_cars("Collection", Callable(), main, "Hold {space} to Rev | {left} {right} Change Tab | {esc} Back")
	else:
		_open("Collection", [], main, 0, "{left} {right} Change Tab | {esc} Back")
		_shelf = _abilities()
		add_child(_shelf)
		move_child(_shelf, 1)   # behind what there is to choose
	var row := HBoxContainer.new()
	for i in TABS.size():
		row.add_child(Style.tab(TABS[i], i == tab, _collection.bind(i)))
	_menu.add_child(row)
	_menu.move_child(row, 1)   # under the heading
	_place()


## The abilities this player can use. "--abilities" after "--" lends all of them, to try them out, and saves nothing.
static func earned_abilities() -> Array:
	if "--abilities" in OS.get_cmdline_user_args():
		return ABILITIES.keys()
	return Unlocks.abilities()


## A picture of each ability with what it does, side by side. One still to be earned is only a shape with a question mark.
func _abilities() -> Control:
	var earned := earned_abilities()
	var side := Style.fade(Vector2(1, 0), Vector2(0, 0), 0.9)
	side.size = Vector2(1920, 1080)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 30)
	row.position = Vector2(620, 320)
	side.add_child(row)
	for ability: String in ABILITIES:
		var slot := VBoxContainer.new()
		slot.custom_minimum_size.x = 390
		slot.add_theme_constant_override("separation", 10)
		slot.add_child(Style.picture(load("res://assets/abilities/%s.svg" % ability.to_snake_case()), 260, ability in earned))
		if ability in earned:
			slot.add_child(_centred(ability, 46, 700))
			slot.add_child(_centred(ABILITIES[ability], 34, 500))
		row.add_child(slot)
	return side


func _centred(text: String, high: int, weight: int) -> Label:
	var line := Style.label(text, high, weight)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return line


## Easier to read where the picture behind it is bright.
func _outlined(line: Label) -> Label:
	line.add_theme_color_override("font_outline_color", Color(Style.FADE, 0.6))
	line.add_theme_constant_override("outline_size", 12)
	return line


## Every car there is. Moving to one shows it. One still to be won is only a shape with a question mark, and can't be chosen.
## With nothing in `chosen`, they're only to look at.
func _open_cars(heading: String, chosen: Callable, back: Callable, keys: String) -> void:
	var paints := ToyCar.PAINTS.keys()
	var had := paints.map(Unlocks.has_car)
	if not had[car]:
		car = 0
	_open(heading, range(paints.size()).map(func(i: int) -> Array:
		return [paints[i] if had[i] else "?", chosen if had[i] or not chosen.is_valid() else func() -> void: pass, func() -> void:
			shown = i
			_secret.visible = not had[i]
			if had[i]:
				car = i
			else:
				_secret.get_child(1).text = "Beat the bot on the map \"%s\" to win this car" % Unlocks.giver(paints[i]).title]), back, car, keys)
	showing_car = true
	for i in had.size():
		if not had[i]:
			_lock(i)


## Is the car on show still to be won?
func hides_car() -> bool:
	return showing_car and _secret.visible


## Is space held on a car in the Collection that the player has?
func revs_car() -> bool:
	return title == "Collection" and showing_car and not hides_car() and Input.is_action_pressed("ui_accept") and get_viewport().gui_get_focus_owner() == _list.get_child(shown)


## Mark a line of the list as one that can't be chosen yet.
func _lock(at: int) -> void:
	_mark(at, load("res://assets/lock.svg"))
	_list.get_child(at).self_modulate.a = 0.6   # not the hint beside it


## A few small words to the right of a line, only while it's lit up.
func _hint(at: int, text: String) -> void:
	var line: Button = _list.get_child(at)
	var hint := _outlined(Style.label(text, 40, 500))
	hint.add_theme_color_override("font_color", Color(1, 0.59, 0.24))   # the track's orange, a little lighter
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	line.add_child(hint)
	hint.set_anchors_and_offsets_preset(PRESET_LEFT_WIDE)
	hint.position.x = line.get_combined_minimum_size().x
	_scroll.custom_minimum_size.x = maxf(_scroll.custom_minimum_size.x, hint.position.x + hint.get_combined_minimum_size().x)   # or it's cut off
	hint.hide()
	line.focus_entered.connect(hint.show)
	line.focus_exited.connect(hint.hide)


## Put a small picture in front of a line of the list.
func _mark(at: int, picture: Texture2D, wide := ICON) -> void:
	var line: Button = _list.get_child(at)
	line.icon = picture
	line.add_theme_constant_override("icon_max_width", wide)   # the medals are drawn large, for the results as well
	line.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	line.add_theme_constant_override("h_separation", 24)


## A smaller line under the choices.
func _note(text: String) -> void:
	_menu.add_child(_outlined(Style.label(text, 40, 600)))
	_place()


## From the pause menu there's no Graphics or Developer, Back goes there, and the race stays paused.
## An `at` of -1 lights "Developer", which is last.
func _settings(at := 0) -> void:
	var paused := pausing
	var choices := [["Full Screen: %s" % ("On" if _is_full() else "Off"), _switch_full_screen],
		["Sound: " + _volume_name("Sound"), _turn_down.bind("Sound", 1)], ["Music: " + _volume_name("Music"), _turn_down.bind("Music", 2)]]
	if not paused:
		choices.append(["Graphics: " + Graphics.chosen + (" After a Restart" if Graphics.needs_restart() else ""), _switch_graphics])
		if Graphics.needs_restart():
			choices.append(["Restart Now", Graphics.restart])
		if developer():
			choices.append(["Developer", _developer])
	_open("Settings", choices, pause if paused else main, at if at >= 0 else choices.size() - 1)
	pausing = paused


## Have the developer options been switched on, on this PC?
static func developer() -> bool:
	var saved := ConfigFile.new()
	saved.load(settings)
	return str(saved.get_value("developer", "on", false)) == "true"


func _developer(at := 0, done := "") -> void:
	_open("Developer", [["Reset Progress", _ask_reset], ["Unlock Everything", _unlock_all], ["Hide This Menu", _hide_developer]], _settings.bind(-1), at)
	if done:
		_note(done)


func _ask_reset() -> void:
	_open("Reset Progress?", [["No", _developer], ["Yes", _reset]], _developer)
	_note("This takes away everything you won, and your best times")


## Nothing that is now locked stays picked.
func _reset() -> void:
	Unlocks.reset()
	if not Unlocks.has_car(ToyCar.PAINTS.keys()[car]):
		car = 0
	if not Unlocks.is_open(Level.all[level]):
		level = 0
	_developer(0, "Progress reset")


func _unlock_all() -> void:
	Unlocks.unlock_all()
	_developer(1, "Everything unlocked")


func _hide_developer() -> void:
	_save("developer", "on", false)
	_settings()


## A letter on the main menu. The whole word switches the developer options on. Nothing on screen says so.
func _type(key: Key) -> void:
	_typed = _typed + 1 if key == WORD.unicode_at(_typed) else int(key == WORD.unicode_at(0))
	if _typed == WORD.length():
		_save("developer", "on", true)
		blip("choose")
		_settings(-1)


func _switch_graphics() -> void:
	Graphics.choose(Graphics.LEVELS[(Graphics.LEVELS.find(Graphics.chosen) + 1) % Graphics.LEVELS.size()])
	_settings(3)


func _switch_full_screen() -> void:
	_full_screen(not _is_full())
	_save("screen", "full", _is_full())
	_settings()


static func _save(section: String, key: String, value: Variant) -> void:
	var saved := ConfigFile.new()
	saved.load(settings)   # or the other settings would be lost
	saved.set_value(section, key, value)
	saved.save(settings)


## One step quieter, or back to full from off. `at` is the line to stay on.
func _turn_down(bus: String, at: int) -> void:
	var percent: int = VOLUMES[(VOLUMES.find(_volume(bus)) + 1) % VOLUMES.size()]
	_set_volume(bus, percent)
	_save("volume", bus, percent)
	_settings(at)


## Squared, because halving the signal barely sounds quieter.
func _set_volume(bus: String, percent: int) -> void:
	AudioServer.set_bus_volume_linear(AudioServer.get_bus_index(bus), (percent / 100.0) ** 2)


func _volume(bus: String) -> int:
	return roundi(sqrt(AudioServer.get_bus_volume_linear(AudioServer.get_bus_index(bus))) * 100)


func _volume_name(bus: String) -> String:
	return "%d%%" % _volume(bus) if _volume(bus) else "Off"


## A short sound that isn't in the room: move, choose, count or go.
func blip(sound: String) -> void:
	if sound == "move" and _blips.playing:   # a new list lighting up under the mouse
		return
	_blips.stream = load("res://assets/sounds/%s.ogg" % sound)
	_blips.play()


func _is_full() -> bool:
	return get_window().mode == Window.MODE_FULLSCREEN


func _full_screen(full: bool) -> void:
	get_window().mode = Window.MODE_FULLSCREEN if full else Window.MODE_WINDOWED


## Each choice is its text, what to do when it's chosen, and what to do when it lights up, if anything.
## `at` is the one that starts lit up. If it's -1, the choices only answer to the mouse.
## A Back choice goes at the end, unless one of the others already does the same.
func _open(heading: String, choices: Array, back: Callable, at := 0, keys := "{space} Choose | {esc} Back") -> void:
	title = heading
	_back = back
	_typed = 0
	showing_car = false
	looking = false
	pausing = false
	waiting = false
	_secret.hide()
	_logo.visible = heading == ""
	if at >= 0 and not choices.any(func(choice: Array) -> bool: return choice[1] == back):
		choices = choices + [["Back", back]]
	for old in _list.get_children() + _menu.get_children().filter(func(part: Node) -> bool: return part != _scroll):
		old.get_parent().remove_child(old)
		old.queue_free()
	if heading:
		_menu.add_child(Style.label(heading, 92 if heading.length() < 30 else 52, 800, 3))
		_menu.move_child(_scroll, -1)
	for choice: Array in choices:
		var button := Style.choice(choice[0])
		if choice[1].is_valid():
			button.pressed.connect(blip.bind("choose"))
			button.pressed.connect(choice[1])
		if choice.size() > 2:
			button.focus_entered.connect(choice[2])
		if at < 0:
			button.focus_mode = FOCUS_NONE
		_list.add_child(button)
	show()
	# Only the maps scroll. The cars shrink instead
	var long := heading == "Choose a Map" and choices.size() > LINES
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER if long else ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.scroll_vertical = 0
	_scroll.custom_minimum_size = Vector2.ZERO
	if long:
		var line := (_list.get_child(0) as Button).get_combined_minimum_size().y + 14
		_scroll.custom_minimum_size.y = LINES * line - 14
		_scroll.get_v_scroll_bar().step = line   # so it only ever stops on a whole line
	_place()
	if at >= 0:
		(_list.get_child(at) as Button).grab_focus()
		for button in _list.get_children():
			button.focus_entered.connect(blip.bind("move"))   # not for the one that starts lit up
	if _shelf:
		_shelf.queue_free()
		_shelf = null
	if _keys:
		_keys.queue_free()
	_keys = Style.prompt(keys)
	for part: Label in _keys.find_children("*", "Label", false, false):   # the floor behind them can be bright
		_outlined(part)
	add_child(_keys)
	_keys.position = Vector2(Style.EDGE, 1080 - Style.EDGE - 70)


## Below the logo, or in the middle of the screen's height. The list of cars shrinks to stay clear of the prompt under it.
func _place() -> void:
	_menu.reset_size()
	var high := _menu.get_combined_minimum_size().y
	_menu.scale = Vector2.ONE * minf(1, 860 / high)
	_menu.position = Vector2(Style.EDGE, 445 if _logo.visible else 500 - high * _menu.scale.y / 2)
	for box: Container in [_menu, _scroll, _list]:   # laid out now, so the line that starts lit up can be scrolled to
		box.notification(Container.NOTIFICATION_SORT_CHILDREN)


## When the wheel moves the lines, the lit-up one stays in sight.
func _keep_in_sight(value: float) -> void:
	var lit := get_viewport().gui_get_focus_owner()
	if lit and lit.get_parent() == _list:
		var top := roundi(value / _scroll.get_v_scroll_bar().step)
		var at := clampi(lit.get_index(), top, top + LINES - 1)
		if at != lit.get_index():
			(_list.get_child(at) as Button).grab_focus()


func _unhandled_key_input(e: InputEvent) -> void:
	if visible and e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		blip("choose")
		_back.call()
	elif visible and title == "Collection" and (e.is_action_pressed("ui_left") or e.is_action_pressed("ui_right")):
		get_viewport().set_input_as_handled()
		_collection(posmod(_tab + (1 if e.is_action_pressed("ui_right") else -1), TABS.size()))
		blip("move")
	elif visible and title == "" and e is InputEventKey and e.pressed and not e.echo and e.keycode >= KEY_A and e.keycode <= KEY_Z:
		_type(e.keycode)
