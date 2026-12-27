class_name Menu
extends Control
## The main menu, every choice before a race, and the screens over a paused one.
## Arrow keys and space, or the mouse. Escape goes back.

signal online(hosting: bool)   # look for the other PC
signal offline
signal ready_to_race           # everything is chosen
signal leave                   # quit the race

const MAPS := ["Living room"]
const LAPS := [1, 3, 5, 10]
const SAVED := "user://settings.cfg"

# What has been chosen
var multiplayer_race := false
var robot := true
var laps := 3
var car := 0

var title := ""
var showing_car := false    # look at one car, not the whole room
var looking := false        # for the other PC
var pausing := false        # the player opened the pause menu, so only they can close it
var _back := Callable()
var _list := VBoxContainer.new()
var _logo := TextureRect.new()
var _keys: HBoxContainer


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
	saved.load(SAVED)
	_full_screen(saved.get_value("screen", "full", true))


## The other PC is there, so go on from looking for it.
func found() -> void:
	if looking:
		_choose_car()


## While looking for the other PC, say what's wrong if something is.
func look(problem := "") -> void:
	var heading := problem if problem else "Looking for a race..."
	if looking and title != heading:
		_open(heading, [["Back", _multi]], _multi)
		looking = true


func main() -> void:
	offline.emit()
	_open("", [["Single Player", _single], ["Multiplayer", _multi], ["Collection", _collection], ["Settings", _settings], ["Quit", get_tree().quit]])


## Over a paused race. The race carries on when this closes.
func pause() -> void:
	_open("Paused", [["Carry on", close], ["Quit race", leave.emit]], close)
	pausing = true


## Over a race that is waiting for the other PC. Someone tapping space to drive mustn't quit by accident.
func wait(why: String) -> void:
	if title != why or not visible:
		_open(why, [["Quit race", leave.emit]], leave.emit, -1, "{esc} Quit race")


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
	_open("Choose a map", MAPS.map(func(map: String) -> Array: return [map, _choose_laps]), _multi if multiplayer_race else _single)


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
	var abilities := Style.label("Abilities: none unlocked yet", 40, 500)
	abilities.add_theme_color_override("font_color", Style.QUIET)
	_list.add_child(abilities)
	_place()
	showing_car = true


## Every car the player has. Moving to one shows it.
func _cars(chosen: Callable) -> Array:
	return ToyCar.PAINTS.keys().map(func(paint: String) -> Array:
		return [paint, chosen, func() -> void: car = ToyCar.PAINTS.keys().find(paint)])


func _settings() -> void:
	_open("Settings", [["Full screen: %s" % ("On" if _is_full() else "Off"), _switch_full_screen], ["Back", main]], main)


func _switch_full_screen() -> void:
	_full_screen(not _is_full())
	var saved := ConfigFile.new()
	saved.set_value("screen", "full", _is_full())
	saved.save(SAVED)
	_settings()


func _is_full() -> bool:
	return get_window().mode == Window.MODE_FULLSCREEN


func _full_screen(full: bool) -> void:
	get_window().mode = Window.MODE_FULLSCREEN if full else Window.MODE_WINDOWED


## Each choice is its text, what to do when it's chosen, and what to do when it lights up, if anything.
## `at` is the one that starts lit up. If it's -1, the choices only answer to the mouse.
func _open(heading: String, choices: Array, back := Callable(), at := 0, keys := "{space} Choose | {esc} Back") -> void:
	title = heading
	_back = back
	showing_car = false
	looking = false
	pausing = false
	_logo.visible = heading == ""
	for old in _list.get_children():
		_list.remove_child(old)
		old.queue_free()
	if heading:
		_list.add_child(Style.label(heading, 92 if heading.length() < 30 else 52, 800, 3))
	for choice: Array in choices:
		var button := Style.choice(choice[0])
		button.pressed.connect(choice[1])
		if choice.size() > 2:
			button.focus_entered.connect(choice[2])
		if at < 0:
			button.focus_mode = FOCUS_NONE
		_list.add_child(button)
	show()
	if at >= 0:
		(_list.get_child(at + (1 if heading else 0)) as Button).grab_focus()
	if _keys:
		_keys.queue_free()
	_keys = Style.prompt(keys if back else "{space} Choose")
	add_child(_keys)
	_keys.position = Vector2(Style.EDGE, 1080 - Style.EDGE - 70)
	_place()


## Below the logo, or in the middle of the screen's height.
func _place() -> void:
	_list.reset_size()
	_list.position = Vector2(Style.EDGE, 445 if _logo.visible else 500 - _list.get_combined_minimum_size().y / 2)


func _unhandled_key_input(e: InputEvent) -> void:
	if visible and e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if _back:
			_back.call()
