class_name Menu
extends Control
## The main menu, every choice before a race, and the screens over a paused one.
## Arrow keys and space, or the mouse. Escape goes back, and closes the game from the main menu.

signal online(hosting: bool)   # look for the other PCs
signal offline
signal ready_to_race           # everything is chosen
signal leave                   # quit the race

const LAPS := [1, 3, 5, 10]
static var settings := "user://settings.cfg"   # tests use their own
const VOLUMES := [100, 75, 50, 25, 0]
## Every ability, and what it does. None can be earned yet. In the order of RaceCar.Ability. Their pictures are in assets/abilities/.
const ABILITIES := {"Rocket Boost": "A short burst of super speed.", "Sticky Tyres": "For a few seconds, nothing can throw you off the track.",
	"Oil Slick": "Oils rivals' lanes, so letting go barely slows them."}

# What has been chosen
var multiplayer_race := false
var robot := true
var level := 0              # its place in Level.all. The host's, if we joined
var laps := 3
var car := 0

var title := ""
var showing_car := false    # look at one car, not the whole room
var looking := false        # for the PC hosting a race
var pausing := false        # the player opened the pause menu, so only they can close it
var _back := Callable()
var _list := VBoxContainer.new()
var _logo := TextureRect.new()
var _keys: HBoxContainer
var _shelf: Control         # the abilities, beside the cars in the Collection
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
	add_child(_list)
	_list.add_theme_constant_override("separation", 14)
	var saved := ConfigFile.new()
	saved.load(settings)
	_full_screen(saved.get_value("screen", "full", true))
	for bus: String in ["Sound", "Music"]:
		_set_volume(bus, saved.get_value("volume", bus, 100))
	_blips.bus = "Sound"
	add_child(_blips)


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
	_open("Paused", [["Carry on", close], ["Quit race", leave.emit]], close)
	pausing = true


## Over a race that is waiting for another PC. Someone tapping space to drive mustn't quit by accident.
## If the race could go on without someone, `missing` names them.
func wait(why: String, missing := "", carry_on := Callable()) -> void:
	var choices := [["Quit race", leave.emit]]
	if missing:
		choices.push_front(["Carry on without " + missing, carry_on])
	if title != why or not visible or _list.get_child_count() != choices.size() + 1:
		_open(why, choices, leave.emit, -1, "{esc} Quit race")


func close() -> void:
	hide()
	pausing = false


func _single() -> void:
	multiplayer_race = false
	_open("Single Player", [["Race the robot", _choose_rival.bind(true)], ["Race solo", _choose_rival.bind(false)]], main, 0 if robot else 1)


func _choose_rival(with_robot: bool) -> void:
	robot = with_robot
	_choose_map()


func _multi() -> void:
	offline.emit()
	multiplayer_race = true
	_open("Multiplayer", [["Host a race", _host], ["Join a race", _join]], main)


func _host() -> void:
	online.emit(true)
	_choose_map()


func _join() -> void:
	online.emit(false)
	looking = true
	look()


func _choose_map() -> void:
	var choices := range(Level.all.size()).map(func(i: int) -> Array:
		return [Level.all[i].title, func() -> void:
			level = i
			_choose_laps()])
	_open("Choose a map", choices, _multi if multiplayer_race else _single, level)


func _choose_laps() -> void:
	var choices := LAPS.map(func(n: int) -> Array:
		return ["%d lap%s" % [n, "" if n == 1 else "s"], func() -> void:
			laps = n
			_choose_car()])
	_open("How many laps?", choices, _choose_map, LAPS.find(laps))


func _choose_car() -> void:
	_open("Choose your car", _cars(ready_to_race.emit), _multi if looking else _choose_laps, car)
	showing_car = true


func _collection() -> void:
	_open("Collection", _cars(func() -> void: pass), main, car, "{esc} Back")
	showing_car = true
	_shelf = _abilities()
	add_child(_shelf)


## The abilities this player can use. "--abilities" after "--" lends all of them, to try them out, and saves nothing.
static func earned_abilities() -> Array:
	if "--abilities" in OS.get_cmdline_user_args():
		return ABILITIES.keys()
	var saved := ConfigFile.new()
	saved.load(settings)
	return saved.get_value("unlocked", "abilities", [])


## A picture of each ability with what it does, down the right of the screen. One still to be earned is only a shape with a question mark.
func _abilities() -> Control:
	var earned := earned_abilities()
	var side := Style.fade(Vector2(1, 0), Vector2(0, 0), 0.9)
	side.position.x = 1920 - 620
	side.size = Vector2(620, 1080)
	var column := VBoxContainer.new()
	column.position = Vector2(620 - 440, 36)
	column.size.x = 400
	side.add_child(column)
	column.add_child(_centred("Abilities", 52, 800))
	for ability: String in ABILITIES:
		var slot := VBoxContainer.new()
		slot.custom_minimum_size.y = 304   # the same whether it's earned or not
		slot.alignment = BoxContainer.ALIGNMENT_CENTER
		slot.add_theme_constant_override("separation", 2)
		slot.add_child(Style.picture(load("res://assets/abilities/%s.svg" % ability.to_snake_case()), 170, ability in earned))
		if ability in earned:
			slot.add_child(_centred(ability, 36, 700))
			slot.add_child(_centred(ABILITIES[ability], 27, 500))
		column.add_child(slot)
	return side


func _centred(text: String, high: int, weight: int) -> Label:
	var line := Style.label(text, high, weight)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return line


## Every car the player has. Moving to one shows it.
func _cars(chosen: Callable) -> Array:
	return ToyCar.PAINTS.keys().map(func(paint: String) -> Array:
		return [paint, chosen, func() -> void: car = ToyCar.PAINTS.keys().find(paint)])


func _settings(at := 0) -> void:
	var choices := [["Full screen: %s" % ("On" if _is_full() else "Off"), _switch_full_screen],
		["Sound: " + _volume_name("Sound"), _turn_down.bind("Sound", 1)], ["Music: " + _volume_name("Music"), _turn_down.bind("Music", 2)],
		["Graphics: " + Graphics.chosen + (" after a restart" if Graphics.needs_restart() else ""), _switch_graphics]]
	if Graphics.needs_restart():
		choices.append(["Restart now", Graphics.restart])
	_open("Settings", choices, main, at)


func _switch_graphics() -> void:
	Graphics.choose(Graphics.LEVELS[(Graphics.LEVELS.find(Graphics.chosen) + 1) % Graphics.LEVELS.size()])
	_settings(3)


func _switch_full_screen() -> void:
	_full_screen(not _is_full())
	_save("screen", "full", _is_full())
	_settings()


func _save(section: String, key: String, value: Variant) -> void:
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
	showing_car = false
	looking = false
	pausing = false
	_logo.visible = heading == ""
	if at >= 0 and not choices.any(func(choice: Array) -> bool: return choice[1] == back):
		choices = choices + [["Back", back]]
	for old in _list.get_children():
		_list.remove_child(old)
		old.queue_free()
	if heading:
		_list.add_child(Style.label(heading, 92 if heading.length() < 30 else 52, 800, 3))
	for choice: Array in choices:
		var button := Style.choice(choice[0])
		button.pressed.connect(blip.bind("choose"))
		button.pressed.connect(choice[1])
		if choice.size() > 2:
			button.focus_entered.connect(choice[2])
		if at < 0:
			button.focus_mode = FOCUS_NONE
		_list.add_child(button)
	show()
	if at >= 0:
		(_list.get_child(at + (1 if heading else 0)) as Button).grab_focus()
		for button in _list.get_children():
			if button is Button:
				button.focus_entered.connect(blip.bind("move"))   # not for the one that starts lit up
	if _shelf:
		_shelf.queue_free()
		_shelf = null
	if _keys:
		_keys.queue_free()
	_keys = Style.prompt(keys)
	add_child(_keys)
	_keys.position = Vector2(Style.EDGE, 1080 - Style.EDGE - 70)
	_place()


## Below the logo, or in the middle of the screen's height. The list of cars shrinks to stay clear of the prompt under it.
func _place() -> void:
	_list.reset_size()
	var high := _list.get_combined_minimum_size().y
	_list.scale = Vector2.ONE * minf(1, 860 / high)
	_list.position = Vector2(Style.EDGE, 445 if _logo.visible else 500 - high * _list.scale.y / 2)


func _unhandled_key_input(e: InputEvent) -> void:
	if visible and e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		blip("choose")
		_back.call()
