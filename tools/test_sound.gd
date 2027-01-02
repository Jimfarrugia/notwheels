extends SceneTree
## Checks what is heard and when, by measuring what comes out of the mixer. No GPU, and nothing is played aloud.
## Run: godot --headless --path . -s tools/test_sound.gd
## Add "-- --record=/absolute/file.wav" to save a sample race to listen to instead: start, lap, squeal, crash, blast.
## Add "--car=2" too for another car, by its place in ToyCar.PAINTS from 0. The robot gets the next one.

const SILENT := -60.0
var game: Node
var failed := false


func _initialize() -> void:
	game = (load("res://game.tscn") as PackedScene).instantiate()
	root.add_child(game)
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Music"), true)
	AudioServer.set_bus_volume_linear(AudioServer.get_bus_index("Sound"), 1)   # whatever this PC's settings say
	seed(1)
	var record := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--record="):
			record = arg.trim_prefix("--record=")
	await create_timer(0.5).timeout
	if record:
		await _record(record)
	else:
		_gears()
		await _race()
		await _effects()
		await _music()
		print("FAILED" if failed else "All sound checks passed")
	quit(1 if failed else 0)


func _gears() -> void:
	var gear := 0
	var changes := 0
	for i in 480:   # up to top speed and back down, wobbling as it goes
		var speed := 24.0 * (1 - absf(i - 240) / 240.0) + 0.3 * sin(i)
		var next := CarSound.gear_for(speed, gear)
		changes += absi(next - gear)
		gear = next
	_check(changes == 6 and gear == 0, "the engine goes up and down its gears once each (%d changes)" % changes)
	var even := true
	for revs in range(1000, 7500, 50):
		var power := 0.0
		for level in CarSound.loops_for(revs):
			power += level * level
		even = even and is_equal_approx(power, 1)
	_check(even, "the engine is equally loud at all revs")
	var told := true
	for speed in range(6, 35):   # a boost reaches 34, and then holding space slows the car as well
		var held := RaceCar.ENGINE * (1 - speed / RaceCar.TOP_SPEED) / 60
		var let_go := -(RaceCar.FRICTION + RaceCar.DRAG * speed) / 60
		told = told and not CarSound.is_coasting(speed + held, speed, Basis()) and CarSound.is_coasting(speed + let_go, speed, Basis())
	_check(told, "it knows holding space from letting go at any speed, also after a boost")
	told = true
	for speed in range(6, 25):
		var held := RaceCar.ENGINE * (1 - speed / RaceCar.TOP_SPEED) / 60
		var let_go := -(RaceCar.FRICTION + RaceCar.DRAG * speed) * RaceCar.OILY / 60
		told = told and not CarSound.is_coasting(speed + held, speed, Basis(), true) and CarSound.is_coasting(speed + let_go, speed, Basis(), true)
	_check(told, "and on oily tyres, up to top speed")


func _race() -> void:
	var me: Racer = game.racer
	var rival: Racer = game.rival
	var pilot := Autopilot.new(game.track)
	_check(await _loudest(0.7) < SILENT, "the cars behind the menu are silent")
	game.menu._choose_car()
	_check(await _loudest(0.5) < SILENT, "so is the car being chosen")
	game.menu.mode = Menu.Mode.FREE_RIDE
	game.menu.laps = 0
	game._line_up()
	await create_timer(0.3).timeout
	_check(me.sound._engine[0].playing and not rival.sound._engine[0].playing, "on a Free Ride, only one car is heard")
	game._to_menu()
	game.menu.laps = 3

	game.menu.mode = Menu.Mode.RACE
	game._line_up()
	await create_timer(0.4).timeout
	_check(await _loudest(0.5) > -40, "engines idle on the start line")
	game.race.clock = 0
	game.driver = func() -> bool: return pilot.gas(me.rules)
	await create_timer(1.5).timeout
	var buses := func(car: Racer) -> Array: return car.sound.get_children().map(func(p: Node) -> StringName: return p.bus)
	var theirs := AudioServer.get_bus_index("Rivals")
	_check(buses.call(me).all(func(bus: String) -> bool: return bus == "Cars") and buses.call(rival).all(func(bus: String) -> bool: return bus == "Rivals")
		and absf(db_to_linear(AudioServer.get_bus_volume_db(theirs)) - 0.67) < 0.01 and AudioServer.get_bus_send(theirs) == "Cars", "all of the other car's sounds are a third quieter")
	_check(me.sound.revs > 3000 and me.sound.throttle > 0.9, "holding space revs the engine (%.0f)" % me.sound.revs)
	_check(rival.sound.revs > 2500 and rival.sound._engine[1].playing, "the other car's engine revs too (%.0f)" % rival.sound.revs)
	var racing: float = await _loudest(0.5)
	_check(racing > -30, "a race is loud (%.0f dB)" % racing)
	game.driver = func() -> bool: return false
	await create_timer(0.5).timeout
	_check(me.sound.throttle < 0.1, "letting go quietens it")
	game.menu.pause()
	await create_timer(0.3).timeout
	_check(await _loudest(0.7) < SILENT, "a pause is silent")
	game.menu.close()
	game.race.hold = 0

	me.rules.dist = 40
	game.driver = func() -> bool: return true
	await _until(func() -> bool: return me.rules.tip > 0)
	_check(me.sound.squeal > 0.95 and me.sound._squeal.playing, "the tyres are squealing before the car tips")
	await _until(func() -> bool: return me.rules.state == RaceCar.State.FLYING)
	var left_at: float = me.sound.revs
	await create_timer(0.4).timeout
	_check(me.rules.state == RaceCar.State.FLYING and me.sound.revs < left_at * 0.6, "off the track the engine winds down, even with space held (%.0f, then %.0f)" % [left_at, me.sound.revs])
	me.sound._knock.stop()
	me.sound._listen_for_knocks(me.linear_velocity + Vector3.UP * 8)
	_check(me.sound._knock.playing, "hitting something is heard")
	await me.exploded
	await process_frame
	var blast := get_nodes_in_group("explosions")[0].get_children().filter(func(n: Node) -> bool: return n is AudioStreamPlayer3D)
	_check(blast.size() == 1 and blast[0].playing and not me.sound._engine[3].playing, "the blast is heard, and the engine stops")
	game.driver = func() -> bool: return pilot.gas(me.rules)

	var copy := {"state": RaceCar.State.DRIVING, "speed": 12.0, "strain": 0.95, "tip": 0.0, "dist": 40.0, "at": Transform3D(), "velocity": Vector3.ZERO}
	rival.mirror(copy, 0)
	_check(rival.sound.squeal > 0.9, "a car driven on the other PC squeals too")

	await _past_the_finish(me)
	await game._to_replay()
	await create_timer(0.3).timeout
	_check(await _loudest(1.5) < SILENT, "the replay is silent")
	game._to_menu()
	_check(await _loudest(0.5) < SILENT, "and so is the menu afterwards")


## An engine that nobody drives idles, even if the car rolls back down a hill.
func _past_the_finish(me: Racer) -> void:
	await _until(func() -> bool: return me.rules.state == RaceCar.State.DRIVING)
	for i in 40:
		me.rules.speed = -12
		await physics_frame
	_check(me.sound.revs < 1500, "a car that rolls back doesn't rev (%.0f)" % me.sound.revs)
	for lane in 2:   # the other car too
		game.race.crossings[lane].clear()
		var car: Racer = game.racers[lane]
		car.rules.put_at(40)
		for i in 30:
			car.rules.dist = 40
			car.rules.speed = 18
			await physics_frame
		var racing: float = car.sound.revs
		game.race.crossings[lane].append_array(range(game.race.laps).map(func(lap: int) -> float: return 10.0 * (lap + 1)))
		for i in 30:
			car.rules.dist = 40
			car.rules.speed = 18
			await physics_frame
		_check(racing > 5000 and car.sound.revs < racing * 0.5, "past the finish car %d's engine winds down, however fast it still rolls (%.0f, then %.0f)" % [lane + 1, racing, car.sound.revs])
		if lane == 0:
			_check(game.race.stage == Race.Stage.RACING, "while the other one races on")


## The backfire and the lightning, for the car driven here and one driven on another PC. And the engine during a boost.
func _effects() -> void:
	var cars := ToyCar.PAINTS.keys()
	var me: Racer = game.racer
	var rival: Racer = game.rival
	game.menu.car = cars.find("Not Rod")
	game.menu.mode = Menu.Mode.RACE
	game._line_up()
	game.race.clock = 0
	game.driver = func() -> bool: return true
	await _until(func() -> bool: return me.rules.speed > 14)
	_check(not me.sound._backfire.playing, "the Not Rod doesn't backfire while it's pulling")
	game.driver = func() -> bool: return false
	var until := Time.get_ticks_msec() + 500
	await _until(func() -> bool: return me.sound._backfire.playing or Time.get_ticks_msec() > until)   # a bang is over in 0.3 seconds
	_check(me.sound._backfire.playing and me.sound._backfire.pitch_scale == 1, "it does when the driver lets go")
	game.menu.pause()
	await _until(func() -> bool: return paused)   # from the game's next tick
	me.sound._backfire.stop()
	_follow(me, 14, -0.2)
	_check(not me.sound._backfire.playing, "but not during a pause")
	game.menu.close()
	game.race.hold = 0
	await _until(func() -> bool: return not paused)

	rival.wear(cars.find("Not Rod"))
	_follow(rival, 10, 0.3)
	_check(not rival.sound._backfire.playing, "another PC's Not Rod is quiet while it's pulling")
	_follow(rival, 14, -0.2)
	_check(rival.sound._backfire.playing, "and backfires as it slows down")
	rival.sound.hush()
	rival.wear(cars.find("Batmobile"))
	if not rival.car._effect:   # until it has flames of its own
		rival.car._effect = SpeedEffect.Backfire.new()
		rival.car.add_child(rival.car._effect)
	_follow(rival, 14, -0.2)
	_check(rival.sound._backfire.playing and rival.sound._backfire.pitch_scale < 0.8, "the Batmobile's backfire is deeper")

	for racer: Racer in [me, rival]:
		var whose := "the Great Scoot" if racer == me else "another PC's Great Scoot"
		racer.wear(cars.find("Great Scoot"))
		racer.sound.hush()
		_follow(racer, 17, 0)
		_check(racer.sound._lightning.volume_linear < 0.01, "%s has no lightning below its speed" % whose)
		_follow(racer, 22, 0)
		_check(racer.sound._lightning.playing and racer.sound._lightning.volume_linear > 0.25, "and it crackles near top speed")

	game.set_physics_process(false)     # or the race itself would slow them down meanwhile
	for racer: Racer in [me, rival]:
		var whose := "the Ice Cream Van" if racer == me else "another PC's Ice Cream Van"
		var chimes := racer.sound._chimes
		racer.wear(cars.find("Ice Cream Van"))
		racer.sound.hush()
		_follow(racer, 17, 0)
		_check(not chimes.playing, "%s is silent below its speed" % whose)
		_follow(racer, 22, 0)
		_check(chimes.playing and chimes.volume_linear > 0.15, "and plays its tune near top speed")
		await create_timer(1).timeout
		var at := chimes.get_playback_position()
		for speed in [18, 22]:     # slowing down for a moment
			_follow(racer, speed, 0)
			_check(chimes.playing == (speed == 22), "its tune stops at speed 18" if speed == 18 else "and goes on at speed 22")
		await create_timer(0.1).timeout
		_check(at > 0.8 and absf(chimes.get_playback_position() - at) < 0.4, "from where it was: %.1f seconds in, then %.1f" % [at, chimes.get_playback_position()])
	_check((me.sound._chimes.stream as AudioStreamOggVorbis).loop, "the tune goes round and round")
	rival.sound._chimes.play(rival.sound._chimes.stream.get_length() - 0.3)
	await create_timer(0.8).timeout
	_check(rival.sound._chimes.playing and rival.sound._chimes.get_playback_position() < 1, "past its end to its start")
	for racer: Racer in [me, rival]:
		for car: String in ["Tour Bus", "KITT", "Clown Car"]:
			racer.wear(cars.find(car))
			racer.sound.hush()
			var player: AudioStreamPlayer3D = {"Tour Bus": racer.sound._neon, "KITT": racer.sound._chatter, "Clown Car": racer.sound._horn}[car]
			_follow(racer, 17, 0)
			_check(not player.playing or player.volume_linear < 0.01, "%s%s is quiet below its speed" % ["" if racer == me else "another PC's ", car])
			for i in 2:     # long enough for the sign to have flickered on
				_follow(racer, 22, 0)
			if player.stream:     # the horn isn't in git
				_check(player.playing and player.volume_linear > 0.05, "and is heard near top speed")
	me.wear(cars.find("Clown Car"))
	me.sound.hush()
	var horn := me.sound._horn
	if horn.stream:     # not in git
		_follow(me, 22, 0)
		_check(horn.playing, "the party horn plays as the effect starts")
		await create_timer(horn.stream.get_length() + 0.2).timeout
		_follow(me, 22, 0)
		_check(not horn.playing, "only once while the effect lasts")
		_follow(me, 17, 0)
		_follow(me, 22, 0)
		_check(horn.playing, "and again the next time")
		_follow(me, 17, 0)
		_check(not horn.playing, "gone when the car slows down")
		me.sound._blow(true, 0.1)
		_check(horn.playing and is_equal_approx(horn.volume_linear, 0.25 / 4), "it fades in")
		me.sound._blow(true, 1)
		me.sound._blow(false, 0.1)
		_check(horn.playing and is_equal_approx(horn.volume_linear, 0.75 / 4), "and out")
	me.sound.hush()
	game.set_physics_process(true)
	rival.wear(cars.find("Green"))
	rival.sound.hush()
	_follow(rival, 24, 0)
	var top := rival.sound.revs
	_follow(rival, 34, 0)
	_check(top < CarSound.FULL and rival.sound.revs > top * 1.3 and rival.sound._engine[3].pitch_scale > 1.3,
		"a boost revs the engine past its usual limit (%.0f, then %.0f)" % [top, rival.sound.revs])
	_check(not rival.sound._lightning.playing and not rival.sound._backfire.playing and not rival.sound._chimes.playing and
		not rival.sound._neon.playing and not rival.sound._chatter.playing and not rival.sound._horn.playing, "a car without these effects makes none of these sounds")
	game._to_menu()


## Half a second of reports from a car on another PC, ending at `speed` and gaining `gain` with each.
func _follow(racer: Racer, speed: float, gain: float) -> void:
	for i in range(-29, 1):
		racer.mirror({"state": RaceCar.State.DRIVING, "speed": speed + gain * i, "strain": 0.0, "tip": 0.0, "dist": 10.0, "at": Transform3D(),
			"velocity": Vector3.ZERO}, 0)


## A song, a file that isn't one, and a song still locked away, in a folder of their own.
func _music() -> void:
	var real := Music.folder
	Music.folder = "user://test_music/"
	DirAccess.make_dir_recursive_absolute(Music.folder + "locked")
	var song := "res://assets/sounds/wheels.wav"
	DirAccess.copy_absolute(song, Music.folder + "locked/song.wav")
	var music := Music.new()
	root.add_child(music)
	await create_timer(0.5).timeout
	_check(not music.playing, "a song that isn't unlocked doesn't play")
	DirAccess.copy_absolute(song, Music.folder + "song.wav")
	FileAccess.open(Music.folder + "notes.txt", FileAccess.WRITE).store_string("not a song")
	music._next()
	await create_timer(0.5).timeout
	_check(music.playing, "a song in the music folder plays")
	music.free()
	var others := range(20).map(func(i: int) -> String: return "%d.wav" % i)
	for other: String in others:
		DirAccess.copy_absolute(song, Music.folder + other)
	DirAccess.copy_absolute("res://assets/sounds/blast_1.ogg", Music.folder + Music.FIRST)
	music = Music.new()
	root.add_child(music)
	await create_timer(0.5).timeout
	_check(music.playing and music.stream is AudioStreamOggVorbis and Music.FIRST not in music._songs, "the game always starts with the same song")
	music.set_racing(true)
	await create_timer(0.7).timeout
	_check(music.playing and music.stream is AudioStreamWAV and is_equal_approx(music.volume_linear, Music.RACE), "the first race skips to another one, more quietly")
	var playing := music.stream
	music.set_racing(false)
	await create_timer(0.7).timeout
	music.set_racing(true)
	await create_timer(0.7).timeout
	_check(music.playing and music.stream == playing, "which carries on in the menu and the next race")
	music.free()
	for file: String in others + [Music.FIRST, "song.wav", "notes.txt", "locked/song.wav", "locked", Music.SPECIAL, ""]:
		DirAccess.remove_absolute(Music.folder + file)
	Music.folder = real


func _record(path: String) -> void:
	var tape := AudioEffectRecord.new()
	AudioServer.add_bus_effect(0, tape)
	var me: Racer = game.racer
	var pilot := Autopilot.new(game.track)
	game.driver = func() -> bool: return pilot.gas(me.rules)
	game.menu.mode = Menu.Mode.RACE
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--car="):
			game.menu.car = int(arg.trim_prefix("--car="))
	game._line_up()
	tape.set_recording_active(true)
	await _until(func() -> bool: return me.rules.dist > game.track.length)
	game.driver = func() -> bool: return true
	await me.exploded
	game.driver = func() -> bool: return pilot.gas(me.rules)
	await create_timer(7).timeout
	tape.set_recording_active(false)
	tape.get_recording().save_to_wav(path)
	print("Saved ", path)


## The loudest moment of the next few seconds, in dB. Beeps are over by then.
func _loudest(seconds: float) -> float:
	var most := -200.0
	var end := Time.get_ticks_msec() + seconds * 1000
	await create_timer(0.1).timeout   # what was already mixed
	while Time.get_ticks_msec() < end:
		await process_frame
		most = maxf(most, AudioServer.get_bus_peak_volume_left_db(AudioServer.get_bus_index("Cars"), 0))
	return most


func _until(done: Callable) -> void:
	while not done.call():
		await physics_frame


func _check(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	failed = failed or not ok
