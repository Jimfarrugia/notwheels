extends Node3D
## The game: the menus, and races on any of the levels against a robot, up to three other PCs, the ghost of your best run or nobody.
## Hold space to go, let go to coast. Escape pauses.
## Dev flags after "--": --shots=<dir> saves stills of racing and crashing (made for the living room's loop and bends);
## --perf times the menu, a lap and crashes; --level=<id> starts on that level instead of the first;
## --abilities lets this player use every special ability, earned or not, and --perf then uses them.

## By where a key is, not what it types, so the number pad works with Num Lock off too.
const ABILITY_KEYS := {KEY_1: RaceCar.Ability.BOOST, KEY_2: RaceCar.Ability.STICKY, KEY_3: RaceCar.Ability.OIL,
	KEY_KP_1: RaceCar.Ability.BOOST, KEY_KP_2: RaceCar.Ability.STICKY, KEY_KP_3: RaceCar.Ability.OIL}
const PATIENCE := 1.0     # seconds before space can carry on from a prize, or choose what to do after a race...
const QUIET := 0.6        # ...and at least this long after anyone who was still tapping it. Taps later than PATIENCE no longer count, or an impatient player would wait for ever
const VOICES := [1.0, 0.93, 1.07, 0.87]   # so cars side by side don't sound like one
const RIDE_PLAN := 10      # laps of a Free Ride that the animal plans at a time

var level: Level        # the one in use. menu.level is the one it should be
var tracks := {}        # the level's, by number of lanes, made as they're needed
var track: Track        # the one in use
var room: Node3D
var line := _start_line()
var lanes: Array[Racer] = []   # every car there can be...
var racers: Array[Racer] = []  # ...and those in this race, by lane: only one in Time Trial and a Free Ride
var me := 0             # which of them is driven from this PC
var racer: Racer:
	get: return lanes[me]
var rival: Racer:       # the robot. Hidden when there is none
	get: return lanes[1]
var race: Race
var robot: Autopilot
var link: Link          # to the other PCs, only in multiplayer
var grid := PackedInt64Array()    # who is in this race, by lane: the PCs' ids in the link
var lobby := PackedInt64Array()   # who will be in the next one. The host decides
var race_id := 0        # counts the races run with the other PCs...
var ready_for := 0      # ...and which one this player has pressed space for
var abilities := []:    # the names of those this player can use
	set(names):
		if names != abilities:
			abilities = names
			hud.show_abilities(names)
var puddles := {}       # the oil on the track, by its place in race.uses and whose lane it's in
var racing := false     # at the track, not in the menus
var cam := Camera3D.new()
var lens := CameraAttributesPractical.new()
var hud := Hud.new()
var menu := Menu.new()
var showcase := Showcase.new()   # where one car is looked at
var music := Music.new()
var replay: Replay
var run: Run            # in Time Trial, what the player is driving now...
var best: Run           # ...the best there was before, if any...
var ghost: Ghost        # ...which drives it again in the other lane. Not one of the racers, so no animal looks at it
var trial := {}         # what came of the run. See _judge_run()
var cat: Node3D         # or whatever animal the level has. Null if it has none, or on a PC without its model
var cat_clock := 0.0    # the race clock, carrying on after the finish
var cat_place := 0.0    # how far round the track it crosses
var cat_plan := []      # when it will cross, if this PC is the one to send it
var shake := 0.0
var gas := false
var unseen := 0.0       # how long something has hidden a crashing car
var prizes := []        # what this race has won, still to be shown before its replay
var waited := 0.0       # how long that has lasted
var cup_won := ""       # the cup this race has won, if it's better than the one before
var patience := 0.0     # seconds until space counts again, so someone still tapping it doesn't skip a prize or start another race
var watching := false   # after a race, with everything hidden but a hint, to watch the replay...
var planned := 0        # in a Free Ride, how many times the animal has planned ahead
var company := 0        # ...and how many were in the next race when that began
var stalled := false    # rolled back down a loop with space still held
var beeped := 0         # the last number of a countdown that beeped
var warm := []          # the levels that Low has got ready
var driver: Callable    # dev flags put a robot at the player's wheel


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS        # a pause stops the physics engine and explosions, but not the menus or the link
	get_tree().physics_interpolation = true   # cars and camera move 60 times a second, whatever the frame rate
	menu.level = Level.asked()
	_open_level()
	Graphics.start(room)
	add_child(line)
	add_child(showcase)
	cam.attributes = lens
	cam.near = 0.05
	cam.far = 600   # to the hills round the Roof
	add_child(cam)
	cam.make_current()
	add_child(hud)
	add_child(menu)
	add_child(music)
	for voice: float in VOICES:
		var car := Racer.new(track, 0, voice)
		lanes.append(car)
		add_child(car)
		car.exploded.connect(func() -> void:
			if car == racer:
				shake = 1.0)
	menu.music = music
	menu.online.connect(_go_online)
	menu.offline.connect(_go_offline)
	menu.ready_to_race.connect(_line_up)
	menu.leave.connect(_to_menu)
	menu.restart.connect(_restart)
	menu.car_changed.connect(_change_car)
	hud.chosen.connect(_carry_out)
	_to_menu()
	if Graphics.builds_late():
		await _warm_up()
	else:
		await _try_blasts()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			_shots(a.trim_prefix("--shots="))
		elif a == "--perf":
			_perf()


## On High and Medium, the first blast with one of the die-cast cars and the first with one of Jim's froze for a third of a second each.
## So blow up one of both, as they stand behind the menu, before the screen lights up, and show what the abilities and the web look like.
## On a PC that has done it before, it takes a few frames.
func _try_blasts() -> void:
	var cover := _cover()
	for car in racers:
		add_child(Explosion.new(car, Vector3.ZERO))
	var puddle := AbilityEffect.puddle(track, Race.START, racer.rules.offset)
	add_child(puddle)
	var foam := Suds.sample(track.pose(Race.START).origin)
	add_child(foam)
	var rules := RaceCar.new(track, 0)   # only to show things with, so that no car really gets any of it
	rules.oily = true
	rules.webbed = true
	rules.boosted = true
	showcase.set_out(level, Unlocks.CUPS)
	showcase.position = cam.position - cam.basis.z * 4   # in sight
	if cat is Football:
		cat.early = true
	for i in 8:
		for lane in racers.size():   # and glue, oil, the rocket and the web on a car. The first of each froze the race too
			rules.sticky = (i + lane) % 2 == 0   # glue covers oil
			racers[lane].abilities.follow(rules, 1)
		await get_tree().process_frame
	puddle.queue_free()
	foam.queue_free()
	for car in racers:
		car.abilities.stop()
	for flash: Light3D in find_children("*", "OmniLight3D", true, false):
		if flash.get_parent() is Explosion or flash == showcase.light:   # everything looks different without it
			flash.hide()
	for i in 2:
		await get_tree().process_frame
	showcase.hide()
	if cat is Football:
		cat.early = false
	Explosion.clear_all(get_tree())
	cover.queue_free()


## A dark screen over everything.
func _cover() -> ColorRect:
	var cover := ColorRect.new()
	cover.color = Style.FADE
	add_child(cover)
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return cover


## On Low, Godot builds each shader when something first needs it, which froze the first race for up to 1.7 seconds at a time.
## So draw one of everything behind a dark screen before the menu. They're kept on disk, so it's only slow the first time.
## shortcut: two or three hitches of up to 0.3 seconds are left in a laptop's very first race. Trace what builds then if they bother anyone.
func _warm_up() -> void:
	if level in warm:
		return
	warm.append(level)
	set_physics_process(false)
	get_viewport().gui_disable_input = true
	var cover := _cover()
	var words := Style.label("Getting ready... This takes longest the first time", 60, 700, 1)
	words.position = Vector2(Style.EDGE, 1080 - Style.EDGE - 80)
	cover.add_child(words)
	await _drawn(2)   # the words, then the whole room
	for lane in racers.size():   # at the first two places it looks at
		puddles[Vector2i(0, lane)] = AbilityEffect.puddle(track, Race.START + 1.5 + lane * track.length / ToyCar.PAINTS.size(), racers[lane].rules.offset)
		add_child(puddles[Vector2i(0, lane)])
	if cat is Suds:   # have them lie there
		cat.crossings = [0.0]
		cat.show_at(Suds.FIZZES, Vector3.ZERO)
	showcase.set_out(level, Unlocks.CUPS)
	showcase.light.hide()   # what's near it must be drawn without. The flashes below stand in for it
	hud.show()
	hud.show_race(race, true)
	hud.say("Hold {space} to go", "3")
	racer.rules.put_at(Race.START)
	racer.appear()
	var standing := Run.new(level, racer)
	standing.record(racer)
	var see_through := Ghost.new(standing, track, Track.lane_offset(2, 1))   # any car will do
	add_child(see_through)
	for model in ToyCar.PAINTS.size():
		racer.wear(model)
		racer.rules.put_at(Race.START + model * track.length / ToyCar.PAINTS.size())   # look round the whole room too
		racer.appear()
		racer.rules.boosted = true
		racer.rules.sticky = model % 2 == 0
		racer.rules.oily = true
		racer.rules.webbed = true
		for i in 6:   # until the rocket is at full strength
			racer.abilities.follow(racer.rules, 1)
		_jump_to_car()
		await _drawn(1)
		racer.position = level.layout.BLASTS[model % level.layout.BLASTS.size()]   # look a different way each time
		cam.look_at_from_position(racer.position + Vector3(4, 1.6, 0).rotated(Vector3.UP, model * TAU / ToyCar.PAINTS.size()), racer.position + Vector3.UP * 0.4)
		cam.reset_physics_interpolation()
		var blast := Explosion.new(racer, Vector3.ZERO)
		add_child(blast)
		await _drawn(3)
		for flash: Light3D in blast.find_children("*", "OmniLight3D", true, false):   # everything looks different without it
			flash.hide()
		await _drawn(1)
	# Those views never show everything. So look down on the whole level at once, in every mix of what changes a shader:
	# with and without the light of a flash, the room's reflection, and a scorch mark
	var flash := OmniLight3D.new()
	flash.omni_range = 600
	add_child(flash)
	var mark := _start_line()   # any will do
	mark.size = Vector3.ONE * 600
	add_child(mark)
	var marks := find_children("*", "Decal", true, false)
	if cat is Football:
		cat.early = true
	cam.look_at_from_position(level.layout.WHOLE_ROOM_AT + Vector3.UP * 250, level.layout.WHOLE_ROOM_AT, Vector3.FORWARD)
	cam.reset_physics_interpolation()
	for i in 8:   # the last one leaves everything on again
		flash.visible = bool(i & 1)
		room.get_node("RoomReflection").visible = bool(i & 2)
		for each: Decal in marks:
			each.visible = bool(i & 4)
		await _drawn(1)
	if cat is Football:
		cat.early = false
	flash.queue_free()
	mark.queue_free()
	see_through.queue_free()
	showcase.hide()
	hud.show_prize("Gold" + Unlocks.MEDAL)   # its glow
	await _drawn(1)
	hud.show_results(race)
	await _drawn(1)
	Explosion.clear_all(get_tree())
	cover.queue_free()
	hud.hide()
	_mop_up()
	if cat is Suds:
		cat.crossings = []
	racer.wear(menu.car)
	race.apply_abilities(0)
	racer.rules.put_at(Race.START)
	racer.appear()
	_jump_to_car()
	get_viewport().gui_disable_input = false
	set_physics_process(true)


func _drawn(frames: int) -> void:
	for i in frames:
		await RenderingServer.frame_post_draw


## Chequered strip painted on the track, a little ahead of the waiting cars.
func _start_line() -> Decal:
	var checks := Image.create_empty(96, 24, true, Image.FORMAT_RGB8)
	for y in 24:
		for x in 96:
			checks.set_pixel(x, y, Color(0.9, 0.9, 0.88) if (x / 8 + y / 8) % 2 else Color(0.02, 0.02, 0.02))
	checks.generate_mipmaps()
	var strip := Decal.new()
	strip.texture_albedo = ImageTexture.create_from_image(checks)
	strip.cull_mask = 1   # not the cars
	return strip


func _unhandled_key_input(e: InputEvent) -> void:
	if racing and e.is_action_pressed("ui_cancel"):
		if watching:
			_stop_watching()
		elif race.stage in [Race.Stage.COUNTDOWN, Race.Stage.RACING]:
			menu.pause()
		else:
			_to_menu()
	elif racing and e.is_pressed() and not e.is_echo() and e is InputEventKey and ABILITY_KEYS.has(e.physical_keycode):
		_use(ABILITY_KEYS[e.physical_keycode])


func _use(ability: RaceCar.Ability) -> void:
	if not menu.visible and race.hold <= 0 and Menu.ABILITIES.keys()[ability] in abilities:
		race.use(me, ability)


func _go_online(hosting: bool) -> void:
	link = Link.new(hosting)
	grid = []
	lobby = []
	race_id = 0
	ready_for = 0


func _go_offline() -> void:
	link = null


## Back to the main menu, with two cars lapping behind it.
func _to_menu() -> void:
	racing = false
	_hear_cars(false)
	music.set_racing(false)
	link = null
	get_tree().paused = false
	Explosion.clear_all(get_tree())
	me = 0
	_set_up(2, 3)
	hud.hide()
	menu.main()


## The choices are made: put the cars on the start line.
func _line_up() -> void:
	me = 0
	grid = []
	_set_up(2 if menu.mode == Menu.Mode.RACE else 1, menu.laps)
	racing = true
	beeped = 0
	music.set_racing(true)
	menu.close()
	hud.show()
	if not link:
		_start_race()


## Bring out the chosen level in place of the last one. The track comes next, in _lay_track().
func _open_level() -> void:
	if room:   # let go of it first, so the graphics card never holds two
		Explosion.clear_all(get_tree())
		room.free()
	if cat:
		cat.free()
	level = Level.all[menu.level]
	room = level.room()
	add_child(room)
	move_child(room, 0)
	tracks = {2: level.track(2)}
	track = tracks[2]
	robot = Autopilot.new(track, 0.5)
	cat = level.animal.create() if level.animal else null
	if cat:
		add_child(cat)
	racers = []


## A new race for this many cars, on the level chosen in the menu. `me` has to be right first.
func _set_up(count: int, laps: int) -> void:
	if level != Level.all[menu.level]:
		_open_level()
		Graphics.use(room)
	var wide := 2 if _in_trial() else count   # the ghost has a lane of its own
	if racers.size() != count or track != tracks.get(wide):
		_lay_track(count, wide)
	_see_off_ghost()
	best = null
	var cars: Array[RaceCar] = []
	for car in racers:
		cars.append(car.rules)
	race = Race.new(cars, laps)
	_mop_up()
	showcase.hide()
	if link:
		race.reported = range(count).filter(func(lane: int) -> bool: return lane != me)
	racer.wear(menu.car)
	if not link:
		rival.wear(_robots_car())
	prizes = []
	robot.blunders = []
	for car in lanes:
		car.rules.put_at(Race.START)
		car.sound.home = "Cars" if car == racer else "Rivals"
		car.sound.finished = false
		car.appear()
		if car not in racers:
			car.hide()
			car.collision_layer = 0
	if cat:
		cat.use_track(track, wide)
		cat.crossings = []
	hud.me = me
	hud.names = range(count).map(func(lane: int) -> String:
		return "You" if lane == me else "Bot" if not link else _names([lane], "Opponent"))
	_jump_to_car()


## Something that can be won on this level, so the player sees what they're racing for.
## Behind the menu too: on High, the first of Jim's cars to be drawn takes up to 1.3 seconds to get ready on a new PC, and there it's
## part of starting the game. It used to freeze the first race just after GO.
func _robots_car() -> int:
	var cars := Unlocks.cars_on(level).filter(func(car: int) -> bool: return car != menu.car)
	return cars.pick_random() if cars else (menu.car + 1) % ToyCar.PAINTS.size()


func _in_trial() -> bool:
	return menu.mode == Menu.Mode.TIME_TRIAL


## Bring out the track with this many lanes, for this many cars, and everything that goes with it.
func _lay_track(count: int, wide: int) -> void:
	if not tracks.has(wide):
		tracks[wide] = level.track(wide)
	track = tracks[wide]
	racers = lanes.slice(0, count)
	for lane in count:
		racers[lane].rules.track = track
		racers[lane].rules.offset = Track.lane_offset(wide, lane)
	level.use_track(room, wide)
	cat_place = level.animal.place_on(track) if level.animal else 0.0
	line.size = Vector3(wide * 0.57 + 0.16, 0.4, 0.32)
	line.transform = track.pose(Race.LINE + (ToyCar.LENGTH + 0.32) / 2)
	hud.show_track(track)


## `again` if this is the same race, started over.
func _start_race(again := false) -> void:
	race.start()
	cup_won = ""
	waited = 0
	patience = 0.0 if link else PATIENCE   # between PCs, space may say at once that you're ready
	abilities = [] if _in_trial() else Menu.earned_abilities()   # one may have been won in the last race
	if not link and racers.size() > 1:
		var hard := menu.difficulty == "Hard"
		robot = Autopilot.new(track, Autopilot.ARMED if hard and abilities else Autopilot.CARE[menu.difficulty])
		if hard or cat is Suds:   # on Hard it has the same abilities as the player. Suds are for every bot to look out for
			robot.plan_abilities(track, rival.rules.offset, race.laps, abilities.map(func(named: String) -> int: return Menu.ABILITIES.keys().find(named)) if hard else [],
				cat_place if cat is Spider else -INF)
		if menu.difficulty == "Easy":
			robot.plan_blunders(track, rival.rules.offset, race.laps)
	replay = Replay.new()
	_bring_ghost()
	_mop_up()
	cat_plan = level.animal.think_ahead(track, race.laps if race.laps else RIDE_PLAN) if level.animal else []
	planned = 1
	if cat:
		cat.crossings = []
	Explosion.clear_all(get_tree())
	for car in racers:
		car.appear()
	_jump_to_car()
	if not again:
		music.start_race(ToyCar.PAINTS.keys()[menu.car] == Unlocks.SINGER, not driver and Unlocks.take_song())


## In Time Trial, the best run on this level drives along in the other lane, once there is one.
func _bring_ghost() -> void:
	run = null
	trial = {}
	if not _in_trial():
		return
	run = Run.new(level, racer)
	if not best:
		best = Run.read(Unlocks.best_run(level), level, track)
		if best and best.crossings.size() != race.laps:   # not a whole race
			best = null
	if ghost and ghost.run != best:
		_see_off_ghost()
	if best and not ghost:
		ghost = Ghost.new(best, track, Track.lane_offset(2, 1))
		add_child(ghost)


func _see_off_ghost() -> void:
	if ghost:
		ghost.free()
		ghost = null


## Time Trial is over: keep the run if it's the best, and its medal if that's better than the last. Saved at once, in case the
## player leaves before seeing them. A robot's run counts for nothing.
func _judge_run() -> void:
	run.crossings = PackedFloat64Array(race.crossings[me])
	var total := race.total_time(me)
	var before := best.crossings[-1] if best else INF
	trial = {"new": not driver and (not best or Medals.shown(total) < Medals.shown(before)), "before": before, "medal": "" if driver else Medals.best(level, total)}
	trial.best = total if trial.new else before
	if trial.new:
		var went := run.save(Unlocks.best_run(level))
		if went != OK:
			push_warning("The best run wasn't saved: " + error_string(went))
		best = run   # the ghost of the next race. This one's stays for the replay
	if not driver:
		prizes.append_array(Unlocks.win_medal(level, total))
	trial.times = Medals.TIMES.get(level.id, [])


## From the pause menu.
func _restart() -> void:
	menu.close()
	get_tree().paused = false
	_start_race(true)


## What can be done after a race. Between PCs, there's nothing left to choose once you're ready, so no race can start while you look at cars.
func _what_next() -> Array:
	if link:
		var may_race := link.paired() and lobby.size() > 1 and link.id in lobby and not _under_way()
		return ["Race Again", "Change Car", "Watch Replay"] if may_race and ready_for < _next_race() else []
	var next := Unlocks.after(level)
	var won := racers.size() > 1 and race.winner == me and not menu.random and next >= 0 and Unlocks.is_open(Level.all[next])
	return (["Next Level"] if won else []) + ["Race Again", "Change Car", "Watch Replay", "Main Menu"]


func _carry_out(what: String) -> void:
	menu.blip("choose")
	match what:
		"Race Again" when link:
			ready_for = _next_race()
		"Race Again" when racers.size() > 1:
			hud.offer([], false)   # as for "Change Car"
			menu.ask_difficulty(_race_again, func() -> void:
				menu.close()
				patience = QUIET)
		"Race Again":
			_race_again()
		"Next Level":
			menu.level = Unlocks.after(level)
		"Change Car":
			ready_for = race_id
			Explosion.clear_all(get_tree())
			hud.offer([], false)   # so it starts from the first choice again afterwards
			menu.change_car()
		"Watch Replay":
			watching = true
			company = lobby.size()
			patience = QUIET   # or a second tap would bring it all straight back
		"Main Menu":
			_to_menu()


func _race_again() -> void:
	menu.close()
	if menu.random:
		menu.roll(menu.level)
	if level == Level.all[menu.level]:   # or _physics_process() brings out the other one, and starts there
		_start_race()


## Is the player choosing how hard the next race is, over the replay of the last one?
func _asking() -> bool:
	return racing and menu.visible and menu.title == "Difficulty"


## Everything back after watching the replay, with no choosing by a tap too many.
func _stop_watching() -> void:
	watching = false
	patience = QUIET
	hud.bring_back()


## Is the player looking for another car after a race?
func _choosing() -> bool:
	return racing and menu.visible and menu.showing_car


## Back from the list of cars to the replay and the same choices, with the bot in another car if the player took its one.
func _change_car() -> void:
	menu.close()
	patience = QUIET
	_back_to_replay()
	if not link and rival.rules.model == menu.car:
		rival.wear(_robots_car())


func _back_to_replay() -> void:
	showcase.hide()
	racer.wear(menu.car)
	racer.appear()
	cam.fov = 62


## Start race number `id` with these PCs.
func _begin(id: int, who: PackedInt64Array, laps: int) -> void:
	race_id = id
	ready_for = id
	grid = who
	lobby = who
	me = grid.find(link.id)
	_set_up(grid.size(), laps)
	_dress()
	_start_race()


## Has a race been paused for us since we quit it? Every PC in it says who is missing, and where on the network they were.
func _look_for_our_place() -> void:
	for who: int in link.company():
		var held := link.said(who)
		if held.stage in [Race.Stage.COUNTDOWN, Race.Stage.RACING] and held.race != race_id and held.missing:
			for lane: int in held.grid.size():
				if held.grid[lane] in held.missing and held.homes[lane] in IP.get_local_addresses():
					_rejoin(held, lane)
					return


## Carry on from where our car was, as the player we were.
func _rejoin(held: Dictionary, lane: int) -> void:
	link.be(held.grid[lane], held.grid[0])   # the host is always in the first lane
	menu.car = clampi(held.cars[lane], 0, ToyCar.PAINTS.size() - 1)
	menu.laps = held.laps
	menu.level = held.level
	menu.random = held.random
	_line_up()
	_begin(held.race, held.grid, held.laps)
	for i in racers.size():
		racers[i].wear(clampi(held.cars[i], 0, ToyCar.PAINTS.size() - 1))
		racers[i].rules.dist = held.dists[i]
		race.crossings[i] = _times_in(held, i)
		racers[i].rules.crashes = held.crashes[i]
		if i == me:
			racers[i].rules.return_to_track()
		racers[i].appear()
		if grid[i] in held.out:
			race.out.append(i)
			racers[i].hide()
	if held.stage == Race.Stage.RACING:
		race.stage = Race.Stage.RACING
		race.clock = held.clock
		race.pause()   # count back in together
	if cat:
		cat.crossings = Array(held.cat)   # it carried on without us
	_jump_to_car()


func _physics_process(delta: float) -> void:
	if link:
		link.exchange(_report())
		if (not racing or race.stage in [Race.Stage.READY, Race.Stage.FINISHED]) and not _choosing():
			if link.paired() and not link.hosting():
				menu.level = link.said(link.leader).level   # everyone races where the host chose
			_look_for_our_place()
	if level != Level.all[menu.level]:
		if link:   # this takes a while, so ask the others to wait. More than once, in case some get lost
			for i in 5:
				link.exchange(_report(true))
		if racing:
			_line_up()
		else:
			_set_up(2, 3)
		if Graphics.builds_late():
			_warm_up()
			return
	if not racing:
		_behind_the_menu(delta)
		_show_cat(cat_clock + delta, delta)
		return
	var replaying := race.stage == Race.Stage.FINISHED and race.clock > 1.5   # after seeing the finish
	# Only while there's still a row to come back to, and nobody has left
	watching = watching and replaying and lobby.size() >= company and not _what_next().is_empty()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if menu.visible or (replaying and not link and not watching) else Input.MOUSE_MODE_HIDDEN
	if replaying:
		patience = maxf(0, patience - delta)
		waited = waited + delta if patience > 0 else 0.0
		if Input.is_action_just_pressed("ui_accept"):
			if patience > 0 and waited < PATIENCE:
				patience = maxf(patience, QUIET)
			elif watching and patience <= 0:
				_stop_watching()
		if prizes:
			_show_prize()
			return
	if link and (race.stage == Race.Stage.READY or replaying):
		_wait_for_everyone()
	if _choosing():
		hud.hide()
		_hear_cars(false)
		_plain_view()
		_show_car()
		return
	var held := _held(delta)
	get_tree().paused = held
	if link and race.stage >= Race.Stage.COUNTDOWN:
		_learn_crashes()
	hud.visible = not menu.visible
	_hear_cars(not replaying)
	if replaying and race.stage == Race.Stage.FINISHED:
		race.step(delta)
		_replay()
	else:
		if link and race.stage >= Race.Stage.COUNTDOWN:
			_follow_others()
		if not held:
			_race(delta)
	_beep()
	_show_messages()


## One of the things just won, until space is pressed: a car or a trophy on the turntable, or the picture of an ability or a medal over the room.
func _show_prize() -> void:
	_hear_cars(false)
	if Input.is_action_just_pressed("ui_accept") and patience <= 0:
		patience = PATIENCE
		prizes.pop_front()
		if not prizes:   # on to the replay
			_back_to_replay()
			return
	var model := ToyCar.PAINTS.keys().find(prizes[0])
	_plain_view()
	if prizes[0] in Menu.ABILITIES or prizes[0].ends_with(Unlocks.MEDAL):
		showcase.hide()
		cam.fov = 62
		cam.transform = level.layout.menu_view(Time.get_ticks_msec() / 1000.0)
		cam.reset_physics_interpolation()
	else:
		if model >= 0 and racer.rules.model != model:
			Explosion.clear_all(get_tree())
			racer.wear(model)
		_put_on_show("" if model >= 0 else prizes[0].trim_suffix(Unlocks.TROPHY))
	hud.tag([] as Array[Racer], false)
	hud.show_prize(prizes[0])
	hud.say("{space} Continue")


## Stand the player's car, or a trophy, on the turntable, and look at it from in front.
func _put_on_show(trophy := "") -> void:
	var elsewhere := not showcase.visible
	if elsewhere:
		racer.rules.put_at(Race.START)
		racer.appear()
	if elsewhere or showcase.on_table != trophy:   # without the trophies that are still to be shown
		var alone := not trophy and (not prizes.is_empty() or menu.title != "Collection")   # a car just won, or one to race with
		var earned := Unlocks.trophies().filter(func(metal: String) -> bool: return metal + Unlocks.TROPHY not in prizes.slice(1))
		showcase.set_out(level, [] if alone else earned, trophy, alone)
	if ghost:
		ghost.hide()   # until the replay moves it again
	racer.visible = not trophy
	racer.transform = showcase.turn()
	if elsewhere:   # last, or it's drawn on its way from how it stood on the track
		racer.reset_physics_interpolation()
	cam.fov = 38
	var eye := Vector3(0, 0.95, 2.7 if trophy else 2.5)   # the gold one is tall
	cam.look_at_from_position(showcase.to_global(eye), showcase.to_global(Vector3(0, 0.33 if trophy else 0.25, 0)))
	cam.reset_physics_interpolation()
	_focus_on(eye.length(), 0.055)


## Cars are only heard in a race, not in its replay or behind the menu. That goes for explosions too.
func _hear_cars(on: bool) -> void:
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Cars"), not on)


## Beep for each number of a countdown, and for GO.
func _beep() -> void:
	if menu.visible:   # paused, and counting in again afterwards
		beeped = 0
		return
	var left := ceili(race.clock if race.stage == Race.Stage.COUNTDOWN else race.hold)
	if left != beeped:
		menu.blip("count" if left else "go")
	beeped = left


## Everything the other PCs need to know, all of it every time.
func _report(busy := false) -> Dictionary:
	var car := racer.rules
	var cars := PackedInt32Array()   # about every car, in case its player quits and comes back
	var dists := PackedFloat64Array()
	var homes := PackedStringArray()
	var times := PackedFloat64Array()
	var crashes := PackedInt32Array()
	var missing := PackedInt64Array()
	var out := PackedInt64Array()
	var laps := race.laps if racing else menu.laps
	for lane in grid.size():
		cars.append(racers[lane].rules.model)
		dists.append(racers[lane].rules.dist)
		homes.append(link.home(grid[lane]))
		crashes.append(racers[lane].rules.crashes)
		for lap in laps:
			times.append(race.crossings[lane][lap] if lap < race.crossings[lane].size() else 0.0)
		if lane in race.out:
			out.append(grid[lane])
		elif lane != me and not race.finished(lane) and not link.here(grid[lane]):
			missing.append(grid[lane])
	return {
		"busy": busy, "lobby": lobby, "at_line": racing and not _choosing(), "level": menu.level, "random": menu.random, "race": race_id, "ready": ready_for, "stage": race.stage, "clock": race.clock, "paused": menu.pausing,
		"grid": grid, "laps": laps, "cars": cars, "dists": dists, "homes": homes, "times": times, "crashes": crashes,
		"uses": race.uses, "slips": race.slips.slice(0, grid.size()),   # a host waiting alone has a second lane laid out
		"missing": missing, "out": out,
		"car": menu.car, "state": car.state, "dist": car.dist, "speed": car.speed, "strain": car.strain, "tip": car.tip,
		"at": racer.transform, "velocity": racer.linear_velocity,
		"cat": PackedFloat64Array(cat.crossings if cat else []),
	}


## One car's lap times in another PC's report.
func _times_in(report: Dictionary, lane: int) -> Array:
	return Array(report.times.slice(lane * report.laps, (lane + 1) * report.laps)).filter(func(time: float) -> bool: return time > 0)


## Before a race, or while the last one replays. It starts once everyone who has joined has pressed space,
## so the host starts it by pressing last.
func _wait_for_everyone() -> void:
	if link.hosting():
		_gather()
	else:
		lobby = link.said(link.leader).lobby if link.paired() else PackedInt64Array()
	if race.stage == Race.Stage.READY:
		_stand_in_line()
	var next := _next_race()
	if lobby.size() < 2 or link.id not in lobby:
		ready_for = race_id
	elif race.stage == Race.Stage.READY and Input.is_action_just_pressed("ui_accept") and not _under_way():   # after a race it's one of the choices
		ready_for = next
	if link.hosting():
		if lobby.size() > 1 and ready_for >= next and _unready().is_empty():
			if menu.random and race.stage == Race.Stage.FINISHED and Level.all.size() > 1:
				menu.roll(menu.level)   # then everyone brings that one out
			elif _all_there():
				_begin(next, lobby, race.laps)
	elif link.paired():
		var host := link.said(link.leader)
		if host.race > race_id and host.stage != Race.Stage.READY and link.id in host.grid:
			_begin(host.race, host.grid, host.laps)


## The host keeps the list of who is in the next race, in order of arrival.
func _gather() -> void:
	var there := [link.id] + link.company().filter(func(who: int) -> bool: return link.said(who).follows == link.id)
	var now := PackedInt64Array(Array(lobby).filter(func(who: int) -> bool: return who in there))
	for who: int in there:
		if who not in now and now.size() < Link.MOST:
			now.append(who)
	if now != lobby:
		lobby = now
		ready_for = race_id   # the host starts the race knowing who is in it


## Before the first race, show whoever has joined on the start line, with a lane each.
func _stand_in_line() -> void:
	var now := lobby if link.id in lobby else PackedInt64Array([link.id])
	if grid != now:
		grid = now
		me = grid.find(link.id)
		_set_up(maxi(grid.size(), 2), race.laps)
		if grid.size() < 2:
			lanes[1].hide()
	_dress()


func _dress() -> void:
	for lane in grid.size():
		if lane != me and link.said(grid[lane]):
			var model := clampi(link.said(grid[lane]).car, 0, ToyCar.PAINTS.size() - 1)
			if racers[lane].rules.model != model:
				racers[lane].wear(model)


## The number of the next race: one more than anyone who will be in it has been in.
func _next_race() -> int:
	var last := race_id
	for who in lobby:
		last = maxi(last, link.said(who).get("race", 0))
	return last + 1


## Who else has yet to press space for the next race.
func _unready() -> Array:
	var next := _next_race()
	return Array(lobby).filter(func(who: int) -> bool: return who != link.id and link.said(who).get("ready", 0) < next)


## Has everyone in the next race brought out the host's level?
func _all_there() -> bool:
	return Array(lobby).all(func(who: int) -> bool: return who == link.id or (link.said(who).level == menu.level and not link.said(who).busy))


## Are the others racing without us?
func _under_way() -> bool:
	return link.company().any(func(who: int) -> bool:
		return link.said(who).follows == link.leader and link.said(who).stage in [Race.Stage.COUNTDOWN, Race.Stage.RACING])


## The latest report about this race from the PC driving a car in it, or nothing if it's still telling us about the last one.
func _from(lane: int) -> Dictionary:
	var them := link.said(grid[lane])
	return them if them and them.race == race_id and them.grid == grid and them.stage != Race.Stage.READY else {}


## The cars whose PC any of us has lost in the middle of a race. It doesn't matter once a car is home.
func _lost() -> Array:
	if not link or race.stage not in [Race.Stage.COUNTDOWN, Race.Stage.RACING]:
		return []
	var gone := []
	var missed := []
	for lane in racers.size():
		if lane == me or lane in race.out:
			continue
		var them := _from(lane)
		var starting: bool = them.is_empty() and link.said(grid[lane]).get("ready", 0) == race_id
		if link.here(grid[lane]) and them:
			missed.append_array(them.missing)
		if not link.here(grid[lane]) or not (them or starting) or link.id in link.said(grid[lane]).missing:
			gone.append(lane)
	for who: int in missed:
		if who != link.id and grid.find(who) not in gone + race.out:
			gone.append(grid.find(who))
	gone.sort()
	return gone.filter(func(lane: int) -> bool: return not race.finished(lane))


## Race on without the players who are gone. The other PCs hear of it from this one.
func _carry_on() -> void:
	for lane: int in _lost():
		_drop(lane)


## A player has left for good, so their car goes out with a bang.
func _drop(lane: int) -> void:
	race.out.append(lane)
	racers[lane].show_snapshot([racers[lane].transform, false, 1.0, 0.0], racers[lane].snapshot())


## The others raced on without us, so wait for the next race.
func _step_out() -> void:
	Explosion.clear_all(get_tree())
	_line_up()


## Is the race paused, or counting back in after a pause?
func _held(delta: float) -> bool:
	if race.stage not in [Race.Stage.COUNTDOWN, Race.Stage.RACING]:
		if menu.visible and not _asking():
			menu.close()
		return false
	if not menu.pausing:
		var lost := _lost()
		var pausing := range(grid.size()).filter(func(lane: int) -> bool:
			return lane != me and lane not in race.out and link.here(grid[lane]) and _from(lane).get("paused", false))
		if lost:
			var left := range(grid.size()).filter(func(lane: int) -> bool:
				return lane == me or (lane not in lost + race.out and link.here(grid[lane])))
			menu.wait(_names(lost, "Opponent") + (" is" if lost.size() == 1 else " are") + " reconnecting...",
				_names(lost, "") if left.size() > 1 else "", _carry_on)
		elif pausing:
			menu.wait(_names(pausing, "Opponent") + (" has" if pausing.size() == 1 else " have") + " paused")
		elif menu.visible:
			menu.close()
	if menu.visible:
		race.pause()
		return true
	race.hold = maxf(0, race.hold - delta)
	return race.hold > 0


## Show the other PCs' cars where they must be by now, and pass on what each PC knows about the race.
func _follow_others() -> void:
	for lane in racers.size():
		var them := _from(lane) if lane != me else {}
		if lane != me and race.stage != Race.Stage.FINISHED and link.here(grid[lane]) and link.said(grid[lane]).race > race_id:
			_step_out()   # they have gone on to the next race
			return
		if not them:
			continue
		for each in racers.size():
			var times := _times_in(them, each)
			if each != me and times.size() > race.crossings[each].size():
				race.crossings[each] = times
		race.learn(them.uses, them.slips)
		if lane in race.out:
			continue
		for each in racers.size():
			if grid[each] in them.out and each not in race.out:
				if each != me:
					_drop(each)
				elif not race.finished(me):
					_step_out()
					return
		if race.stage >= Race.Stage.RACING:
			racers[lane].mirror(them, clampf(race.clock - them.clock, -0.25, 0.25) if race.stage == them.stage else 0.0)
		if cat and them.cat.size() > cat.crossings.size():
			cat.crossings = Array(them.cat)


## Each PC knows for certain how often its own car has crashed. Still asked for during the replay, for one that crashed past the finish.
func _learn_crashes() -> void:
	for lane in racers.size():
		var them := _from(lane) if lane != me else {}
		for each in racers.size() if them else 0:
			if each != me:
				racers[each].rules.crashes = maxi(racers[each].rules.crashes, them.crashes[each])


func _race(delta: float) -> void:
	gas = race.can_drive(me) and (driver.call() if driver else Input.is_action_pressed("ui_accept"))
	var before := racer.rules.state
	racer.drive(delta, gas)
	if racers.size() > 1 and not link:
		robot.use_abilities(race, 1, cat != null and cat.in_the_way(cat_clock), cat.like_oil(cat_clock) if cat is Suds else -INF)
		rival.drive(delta, race.can_drive(1) and robot.gas(rival.rules) and not _cat_ahead(rival.rules))
	var won := race.winner
	race.step(delta)
	for lane in racers.size():
		racers[lane].sound.finished = race.finished(lane)
	if won < 0 and race.winner == me and _counts():
		var had := Unlocks.cup(level)
		prizes.append_array(Unlocks.win(level, menu.difficulty))   # saved at once, in case the player leaves before seeing them
		cup_won = Unlocks.cup(level) if Unlocks.cup(level) != had else ""
	_run_cat(delta)
	_show_abilities()
	if race.laps and race.stage >= Race.Stage.RACING:
		replay.record(racers, cat_clock)
		if run and not trial:
			run.record(racer)
			if race.stage == Race.Stage.FINISHED:
				_judge_run()
	if ghost:
		ghost.show_at(float(replay.frames.size() - 1) / Engine.physics_ticks_per_second)   # not race.clock, which starts again at the finish
	if racer.rules.state in [RaceCar.State.FLYING, RaceCar.State.WRECKED]:
		_watch_crash(delta)
	elif before == RaceCar.State.WRECKED:
		_jump_to_car()
	else:
		_chase(delta)
	shake = move_toward(shake, 0, delta * 1.4)
	var t := Time.get_ticks_msec() / 1000.0
	cam.h_offset = shake * shake * 0.22 * sin(t * 71)
	cam.v_offset = shake * shake * 0.22 * sin(t * 83 + 1)


## Can this race win anything? Only against the robot, over enough laps, and with nothing but the player's own hand on the wheel.
func _counts() -> bool:
	return not link and racers.size() > 1 and race.laps >= Unlocks.FEWEST_LAPS and not driver


## Show what every ability is doing at this moment of the race or its replay.
func _show_abilities() -> void:
	race.apply_abilities(cat_clock)
	var patches := race.oil(cat_clock)
	for i: int in patches:
		for lane in racers.size():
			var place := Vector2i(i, lane)
			if race.uses[i].x != lane and not puddles.has(place):
				puddles[place] = AbilityEffect.puddle(track, race.uses[i].w, racers[lane].rules.offset)
				add_child(puddles[place])
	for place: Vector2i in puddles:
		puddles[place].visible = place.x in patches


func _mop_up() -> void:
	for place: Vector2i in puddles:
		puddles[place].queue_free()
	puddles.clear()


## Move the cat along, and trip any car driven here that runs into its paws. The bag and the rack door wreck a fast one instead.
func _run_cat(delta: float) -> void:
	match race.stage:
		Race.Stage.COUNTDOWN:
			cat_clock = -race.clock
		Race.Stage.RACING:
			cat_clock = race.clock
		_:
			cat_clock += delta
	if cat and race.stage == Race.Stage.RACING:
		# Half a lap before the animal's place, in the lap before those it hasn't planned yet
		if not race.laps and racer.rules.dist > (planned * RIDE_PLAN - 0.5) * track.length + cat_place:
			_plan_more()
		if _sends_the_cat():
			cat.decide(cat_clock, cat_plan, racers)
		for car in racers:
			if (car == racer or not link) and car.rules.state == RaceCar.State.DRIVING and cat.trips(cat_clock, car.transform):
				if cat is BagGrab or cat is RackDoor:
					car.crash()
				else:
					car.trip()
		if cat is Spider or cat is Suds:
			for lane in racers.size():
				if cat.catches(cat_clock, lane, racers[lane].rules):
					if cat is Suds:
						race.lather(lane)
					else:
						race.catch(lane)
	_show_cat(cat_clock, delta)


## A Free Ride goes on for ever, so the animal plans it a stretch at a time, as often as in a race of that many laps.
func _plan_more() -> void:
	var gone := planned * RIDE_PLAN * track.length
	cat_plan = level.animal.think_ahead(track, RIDE_PLAN).map(func(lap: Array) -> Array: return [lap[0] + gone] + lap.slice(1))
	planned += 1
	if cat is Spider:   # it only sets off if it hasn't yet
		cat.crossings = []
	else:   # an even number of the old ones go, so that it stays on the same side
		cat.crossings = cat.crossings.slice(maxi(0, cat.crossings.size() - 1) / 2 * 2)


## Every PC has a plan for the cat, but only the first player still in the race puts theirs into effect, and the others copy
## it. So if the host leaves, the next one takes over.
func _sends_the_cat() -> bool:
	for lane in racers.size():
		if lane not in race.out and (lane == me or link and link.here(grid[lane])):
			return lane == me
	return false


## It watches whichever car is nearest.
func _show_cat(clock: float, delta: float) -> void:
	cat_clock = clock
	if not cat:
		return
	var nearest := racer
	for car in racers:
		if car.visible and car.position.distance_to(cat.position) < nearest.position.distance_to(cat.position):
			nearest = car
	cat.show_at(clock, nearest.position, delta)


## Should a careful driver let go because of the cat?
func _cat_ahead(car: RaceCar) -> bool:
	var gap := fposmod(cat_place - car.dist, track.length)
	if (cat is Swing or cat is CrashCymbal or cat is Magpie or cat is DropRing) and not cat.catches(cat_clock, gap, car.speed):
		return false   # it is over the track only briefly, so the driver may pass before or after
	return cat != null and cat.in_the_way(cat_clock) and gap > 1.2 and gap < level.animal.SEEN_FROM * maxf(1, car.speed / RaceCar.TOP_SPEED) ** 2   # a rocket takes longer to stop


## The whole race again from up in a corner of the room, over and over until the next one.
func _replay() -> void:
	_show_cat(replay.clocks[replay.at], 1.0 / Engine.physics_ticks_per_second)
	_show_abilities()
	if ghost:
		ghost.show_at(float(replay.at) / Engine.physics_ticks_per_second)
	replay.play(racers)
	cam.look_at_from_position(level.layout.WHOLE_ROOM_FROM, level.layout.WHOLE_ROOM_AT)
	cam.reset_physics_interpolation()
	_plain_view()


## Robots lap the track while the camera drifts around the room, or one car stands still to be looked at.
func _behind_the_menu(delta: float) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if link and link.paired():
		menu.found()
	elif link:
		menu.look(link.problem())
	var t := Time.get_ticks_msec() / 1000.0
	_plain_view()
	if menu.showing_car:
		_show_car()
		_rev(delta)
		return
	if not rival.visible or racer.rules.model != menu.car:   # back from looking at one car, or a reset locked it
		racer.rules.speed = 0
		racer.wear(menu.car)
		racer.appear()
		rival.wear(_robots_car())
		rival.show()
		showcase.hide()
	for car in racers:
		car.drive(delta, robot.gas(car.rules))
	cam.fov = 62
	cam.transform = level.layout.menu_view(t)


## The car lit up in the list, by itself.
func _show_car() -> void:
	if racer.rules.model != menu.shown:
		racer.rules.speed = 0
		racer.sound.hush()
		racer.wear(menu.shown)
		if menu.hides_car():
			_keep_secret()
	_put_on_show()
	for car in racers:
		car.visible = car == racer
	cam.h_offset = -0.3   # beside the cars' names


## In the Collection, hold space to see and hear what the car on show does at speed. It stays where it is.
func _rev(delta: float) -> void:
	var rules := racer.rules
	var was := rules.speed
	if menu.revs_car():
		var best := racer.car._effect.shows_at if racer.car._effect else RaceCar.TOP_SPEED
		rules.speed = minf(was + RaceCar.ENGINE * (1 - was / RaceCar.TOP_SPEED) * delta, best)
	else:   # twice as fast as on the track, or it takes too long to stop
		rules.speed = move_toward(was, 0, 2 * (RaceCar.FRICTION + RaceCar.DRAG * was) * delta)
	racer.car.roll(rules.speed, true)   # at a standstill too, until everything has burnt out
	if rules.speed > 0:
		racer.sound.play_on("Sound")
		racer.sound.follow(rules, Vector3.ZERO)
	elif was > 0:
		racer.sound.hush()


## Show only the shape of the player's car, until it next changes.
func _keep_secret() -> void:
	var flat := StandardMaterial3D.new()
	flat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flat.albedo_color = Style.SECRET
	for part: MeshInstance3D in racer.car._model.get_children():
		part.material_override = flat
	if racer.car._effect:
		racer.car._effect.hide()   # brake lights would show which one it is


func _plain_view() -> void:
	cam.h_offset = 0
	cam.v_offset = 0
	shake = 0
	lens.dof_blur_far_enabled = false


func _show_messages() -> void:
	if menu.visible:
		return
	var driving := racer.rules.state == RaceCar.State.DRIVING
	var solo := racers.size() == 1
	stalled = driving and gas and (stalled or (racer.rules.speed < 0 and racer.basis.y.y < 0.9))
	hud.tag(racers, race.stage == Race.Stage.FINISHED and race.clock > 1.5)
	match race.stage:
		Race.Stage.READY:
			hud.show_players(_players())
			hud.say(_invitation("Press {space} to race") + " | {esc} Main Menu")
		Race.Stage.COUNTDOWN:
			hud.show_race(race, _in_trial(), ghost)
			hud.say("Hold {space} to go", str(ceili(race.clock)))
		Race.Stage.RACING:
			hud.show_race(race, _in_trial(), ghost)
			var stopped := driving and not gas and absf(racer.rules.speed) < 0.5
			var text := ""
			if race.finished(me) and not solo:
				var still := range(racers.size()).filter(func(lane: int) -> bool: return not race.finished(lane) and lane not in race.out)
				var how := "You win!" if race.winner == me else "Finished!" if racers.size() == 2 else "You're %s!" % Hud.ordinal(race.place(me))
				text = how + " Waiting for " + (_names(still, "your opponent") if link else "the bot")
			elif stalled:
				text = "Let go of {space} to roll back"
			elif stopped and race.clock > 0.8:
				text = "Hold {space} to go"
			elif driving and racer.rules.sudsy:
				text = "Suds on your tyres! Let go early"
			elif driving and racer.rules.oily:
				text = "Oil on your tyres! Let go early"
			elif driving and racer.rules.webbed:
				text = "Caught in the spider's web!"
			elif not solo and race.winner not in [-1, me] and race.clock < race.total_time(race.winner) + 3:
				text = (_names([race.winner], "Your opponent") if link else "The bot") + " wins! Finish your race"
			if race.hold > 0:
				hud.say("Get ready", str(ceili(race.hold)))
			else:
				hud.say(text, "Go" if race.clock < 0.8 else "")
		Race.Stage.FINISHED:
			if watching:
				hud.watch((_invitation("") + " | {space} Show Results").trim_prefix(" | "))
			elif race.clock > 1.5:
				hud.show_results(race, link != null, trial, cup_won, menu.difficulty)
				hud.say((_invitation("") + " | {esc} Main Menu").trim_prefix(" | ") if link else "")
				hud.offer(_what_next(), patience <= 0)
			else:
				if _in_trial():
					hud.show_race(race, true, ghost)   # its time stops at exactly the total
				hud.say(("New best time!" if trial.get("new") else "Finished!") if solo else hud.verdict(race).trim_suffix("!") + "!")


## Cars by the name of whoever drives them. With only two players, the other one is simply the opponent.
func _names(of: Array, opponent: String) -> String:
	if racers.size() == 2:
		return opponent
	var names := of.map(func(lane: int) -> String: return "Player %d" % (lane + 1))
	return names[0] if names.size() == 1 else ", ".join(names.slice(0, -1)) + " and " + names[-1]


## Who has joined and what they're doing, to show on the start line.
func _players() -> Array:
	if not link or link.id not in lobby or _under_way():
		return []
	var unready := _unready()
	return range(grid.size()).map(func(lane: int) -> Array:
		var doing := "Ready"
		if lane == me:
			doing = "Ready" if ready_for > race_id else ""
		elif grid[lane] in unready:
			doing = "Not ready yet" if link.said(grid[lane]).get("at_line", false) else "Choosing a car"
		return [racers[lane].rules.model, hud.names[lane], doing])


## What to say about starting a race: alone, or with players on other PCs who have to press space too.
func _invitation(press: String) -> String:
	if not link:
		return press
	if _under_way():
		return "A race is under way. Wait for the next one"
	if lobby.size() < 2 or not link.paired():
		if racers.size() > 2:
			return "Everyone has left" if link.hosting() else "The host has left. One of you needs to host a new race"
		if link.problem():
			return link.problem()
		if race.stage == Race.Stage.FINISHED:
			return "Your opponent has left"
		return "Waiting for someone to join" if link.hosting() else "Waiting for the host to come back"
	if link.id not in lobby:
		return "This race is full" if lobby.size() == Link.MOST else "Joining..."
	var unready := _unready()
	var known := unready.all(func(who: int) -> bool: return who in grid)
	if race.stage == Race.Stage.FINISHED and known:
		var choosing := unready.filter(func(who: int) -> bool: return not link.said(who).get("at_line", true))
		if choosing:
			return _names(choosing.map(func(who: int) -> int: return grid.find(who)), "Your opponent") + (" is" if choosing.size() == 1 else " are") + " choosing a car"
	if ready_for >= _next_race():
		return "Waiting for %s to press {space}" % (_names(unready.map(func(who: int) -> int: return grid.find(who)), "your opponent") if known and unready else "everyone")
	if race.stage == Race.Stage.FINISHED and not known:
		return "A new player has joined. " + press
	if unready:
		return press
	return ("Your opponent is ready. " if lobby.size() == 2 else "Everyone else is ready. ") + press


func _jump_to_car() -> void:
	_chase(1000)
	cam.reset_physics_interpolation()


func _chase(delta: float) -> void:
	var side := racer.rules.offset * 0.6
	var back := track.pose(racer.rules.dist - 1.75, side)
	var look := track.pose(racer.rules.dist + 1.1, side)
	var t := 1.0 - exp(-14.0 * delta)
	cam.position = cam.position.lerp(back.origin + back.basis.y * 0.62, t)
	cam.basis = cam.basis.orthonormalized().slerp(Basis.looking_at(look.origin + look.basis.y * 0.12 - cam.position, back.basis.y), t)
	cam.fov = 62
	_focus_on(1.9, 0.055)


## Follow the tumbling car from a little above, moving round to wherever nothing hides it.
func _watch_crash(delta: float) -> void:
	var car := racer.global_position
	var away := ((cam.position - car) * Vector3(1, 0, 1)).normalized()
	var eye := cam.position
	var best := 0
	for rise: float in [1.6, 3.5]:
		for turn: float in [0, 35, -35, 70, -70, 105, -105, 140, -140, 180]:
			var spot := car + away.rotated(Vector3.UP, deg_to_rad(turn)) * 4.2 + Vector3.UP * rise
			# Best is a clear view of the car and of the floor below, where it's about to land. Stay put if the car is clear.
			if _by_the_cat(spot, 4.0):
				continue
			var score := (2 if _sees(spot, car) else 0) + (1 if _sees(spot, car * Vector3(1, 0, 1)) else 0)
			if score == 2 and turn == 0:
				score = 3
			if score > best:
				best = score
				eye = spot
			if best == 3:
				break
		if best == 3:
			break
	unseen = 0.0 if _sees(cam.position, car) and not _by_the_cat(cam.position, 3.0) else unseen + delta
	if unseen > 0.04:   # gliding would take too long, so cut
		unseen = 0
		cam.position = eye
		cam.look_at(car)
		cam.reset_physics_interpolation()
	var look := car + Vector3.UP * 0.4
	cam.position = cam.position.lerp(eye, 1.0 - exp(-4.0 * delta))
	cam.basis = cam.basis.orthonormalized().slerp(Basis.looking_at(look - cam.position), 1.0 - exp(-14.0 * delta))
	cam.fov = 62
	_focus_on(cam.position.distance_to(look), 0.055)


## Too near the cat for a camera: it would fill the picture, or walk into it.
func _by_the_cat(spot: Vector3, distance: float) -> bool:
	return cat != null and spot.distance_to(cat.position + Vector3.UP * 1.4) < distance


func _sees(eye: Vector3, car: Vector3) -> bool:
	for height: float in [0.15, 0.5]:
		var ray := PhysicsRayQueryParameters3D.create(car + Vector3.UP * height, eye, Racer.ROOM | Racer.TRACK)
		if get_world_3d().direct_space_state.intersect_ray(ray):
			return false
	return true


func _focus_on(distance: float, blur: float) -> void:
	lens.dof_blur_amount = blur
	lens.dof_blur_far_enabled = Graphics.blurs()
	lens.dof_blur_far_distance = distance * 1.7
	lens.dof_blur_far_transition = distance * 5


func _until(done: Callable) -> void:
	while not done.call():
		await get_tree().physics_frame


func _shots(dir: String) -> void:
	seed(1)
	var snap := func(shot: String) -> void:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, shot])
	var crash := func(shot: String) -> void:
		await _until(func() -> bool: return racer.rules.state == RaceCar.State.FLYING)
		await get_tree().create_timer(0.2).timeout
		await snap.call(shot + "_1_flying")
		await racer.exploded
		var waited := 0.0
		for at: float in [0.05, 0.12, 0.3, 0.8, 1.8]:
			await get_tree().create_timer(at - waited).timeout
			waited = at
			await snap.call("%s_2_blast_%03d" % [shot, at * 100])
		await _until(func() -> bool: return racer.rules.state == RaceCar.State.DRIVING)
		await get_tree().create_timer(0.3).timeout
		await snap.call(shot + "_3_back")
	var pilot := Autopilot.new(track)
	for second: int in [1, 9, 17]:
		await _until(func() -> bool: return Time.get_ticks_msec() > second * 1000 + 3000)
		await snap.call("menu_%d" % second)
	menu._choose_car()
	await get_tree().create_timer(0.7).timeout
	await snap.call("menu_car")
	_line_up()
	await get_tree().create_timer(1.2).timeout
	await snap.call("countdown")
	race.clock = 0

	# Stall in the loop, then run out of speed at the top of it
	driver = func() -> bool: return true
	racer.rules.dist = 17.5
	racer.rules.speed = 5
	await get_tree().create_timer(1.5).timeout
	await snap.call("stall")
	racer.rules.dist = 17.5
	racer.rules.speed = 14
	await crash.call("loop")
	# Drive on to the table, then never let go
	driver = func() -> bool: return pilot.gas(racer.rules)
	await _until(func() -> bool: return racer.rules.dist > 74)
	await snap.call("driving")
	driver = func() -> bool: return true
	await _until(func() -> bool: return racer.rules.tip > 0.5)
	await snap.call("tipping")
	await crash.call("bend")
	driver = func() -> bool: return pilot.gas(racer.rules)
	await _to_replay()
	for second: int in [3, 6, 9]:
		await get_tree().create_timer(3).timeout
		await snap.call("replay_%d" % second)
	get_tree().quit()


## Hurry through the rest of the race.
func _to_replay() -> void:
	Engine.time_scale = 8
	await _until(func() -> bool: return race.stage == Race.Stage.FINISHED)
	Engine.time_scale = 1
	await _until(func() -> bool: return race.clock > 1.6)


## Wall-clock time of every frame in the menu, over a lap, then over crashes at full speed and their replay.
func _perf() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	seed(1)
	var pilot := Autopilot.new(track)
	driver = func() -> bool: return pilot.gas(racer.rules)
	await get_tree().create_timer(1.0).timeout
	var until := Time.get_ticks_msec() + 5000
	await _time_frames("the menu", func() -> bool: return Time.get_ticks_msec() > until)
	_line_up()
	race.clock = 0
	_use_all()
	await _time_frames("a lap", func() -> bool: return racer.rules.dist > track.length + 10)
	robot.limit.fill(RaceCar.TOP_SPEED)   # the rival crashes too
	var first := replay.frames.size()
	for crash in 2:
		driver = func() -> bool: return true
		await _until(func() -> bool: return racer.rules.state == RaceCar.State.FLYING)
		await _time_frames("crash %d, until the car is back" % (crash + 1), func() -> bool: return racer.rules.state == RaceCar.State.DRIVING)
	robot = pilot
	driver = func() -> bool: return pilot.gas(racer.rules)
	await _to_replay()
	replay.at = first
	await _time_frames("the replay, both crashes", func() -> bool: return replay.at > first + 600)
	get_tree().quit()


## With --abilities, use each of them during the timed lap, and drive over some oil.
func _use_all() -> void:
	var spots := [8, 60, 80]
	for ability in 3:
		await _until(func() -> bool: return racer.rules.dist > spots[ability])
		_use(ability)
	if abilities:
		race.uses.append(Vector4(1, RaceCar.Ability.OIL, race.clock, 172))   # as if the robot had left it


func _time_frames(what: String, done: Callable) -> void:
	var ms := PackedFloat32Array()
	var last := Time.get_ticks_usec()
	while not done.call():
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		ms.append((now - last) / 1000.0)
		last = now
	var total := 0.0
	for m in ms:
		total += m
	ms.sort()
	print("PERF %s: average %.1f FPS, worst 1%% %.1f ms, slowest %.1f ms" % [what, ms.size() * 1000 / total, ms[int(ms.size() * 0.99)], ms[-1]])


## Stop every sound and give the mixer a moment to let go, or Godot complains about it on the way out.
func _exit_tree() -> void:
	for kind: String in ["AudioStreamPlayer", "AudioStreamPlayer3D"]:
		for player in find_children("*", kind, true, false):
			player.stop()
	OS.delay_msec(200)
