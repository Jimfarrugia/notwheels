class_name CarSound
extends Node3D
## The engine, wheels, squeal and knocks of one car, worked out from what its RaceCar is doing, and what goes with its
## SpeedEffect. That works for the other PC's car too, without the network saying whether its player is holding space.

const GEARS := [9.0, 14.0, 19.0, 25.0]   # the speed each gear reaches at full revs
const IDLE := 1000.0
const FULL := 7500.0       # only a boost takes the engine past this
const LOOPS := [1000.0, 3300.0, 5000.0, 7200.0]   # recorded engine speeds, faded into each other
const DEEP := 0.62         # the pitch of the Batmobile's backfire, out of one big exhaust
const KNOCK := 2.5         # smallest sudden change of speed in the air that counts as hitting something
const HORN := "res://assets/sounds/party_horn.ogg"      # not in git (see tools/build_sounds.py): without it, the horn is silent

var home := "Cars"         # or "Rivals", which is a third quieter, for all but the car driven here
var finished := false      # past the finish, where nobody is driving it any more
var gear := 0
var revs := IDLE
var throttle := 0.0        # 0 is coasting, 1 is pulling
var squeal := 0.0
var _voice := 1.0          # so two cars side by side don't sound like one
var _was := 0.0            # last tick's speed...
var _moving := Vector3.ZERO   # ...and movement through the air
var _flying := false
var _engine: Array[AudioStreamPlayer3D] = []
var _wheels := _player("wheels", 3.0)
var _squeal := _player("squeal", 4.0)
var _lightning := _player("lightning", 4.0)
var _chimes := _add(load("res://assets/sounds/chimes.ogg"), 4.0)
var _neon := _player("neon", 3.0)
var _chatter := _player("chatter", 4.0)
var _horn := _add(load(HORN) if ResourceLoader.exists(HORN) else null, 5.0)
var _knock := _shots("crash", 5.0)
var _backfire := _shots("backfire", 5.0)
var _slam := _add(load("res://assets/sounds/slam.ogg"), 5.0)
var _flames := 0.0         # how strongly it was backfiring last tick...
var _blown := false        # has the party horn had its go, this time round...
var _blowing := 0.0        # ...and how loud it is, from 0 to 1
var _ringing := 0.0        # how loud the chimes are, from 0 to 1...
var _tune := 0.0           # ...and where in the tune they fell silent


func _init(voice: float) -> void:
	_voice = voice
	process_mode = PROCESS_MODE_PAUSABLE   # the cars themselves carry on through a pause
	for at: float in LOOPS:
		_engine.append(_player("engine_%d" % at, 3.0))
	visibility_changed.connect(func() -> void:
		if not is_visible_in_tree():
			hush())


func _player(sound: String, loudness: float) -> AudioStreamPlayer3D:
	return _add(load("res://assets/sounds/%s.wav" % sound), loudness)


## For short sounds, a few of which can overlap.
func _shots(sound: String, loudness: float) -> AudioStreamPlayer3D:
	var p := _add(pick(sound), loudness)
	p.max_polyphony = 3
	return p


func _add(stream: AudioStream, loudness: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.stream = stream
	p.unit_size = loudness   # full volume within this distance
	p.bus = "Cars"
	add_child(p)
	return p


## One of three versions of a sound at random, never quite the same twice.
static func pick(sound: String) -> AudioStreamRandomizer:
	var any := AudioStreamRandomizer.new()
	for i in 3:
		any.add_stream(i, load("res://assets/sounds/%s_%d.ogg" % [sound, i + 1]))
	any.random_pitch = 1.08
	return any


## "Cars" is only heard in a race. A car on show plays on "Sound" instead, until it's hushed, so that no cat or bark is heard with it.
func play_on(bus: String) -> void:
	for p: AudioStreamPlayer3D in get_children():
		p.bus = bus


## Silent and back to idling, until the next follow().
func hush() -> void:
	play_on(home)
	for p: AudioStreamPlayer3D in _engine + [_wheels, _squeal, _lightning, _chimes, _neon, _chatter, _horn, _backfire, _slam]:
		p.stop()
	gear = 0
	revs = IDLE
	throttle = 0
	squeal = 0
	_flames = 0
	_blown = false
	_blowing = 0
	_ringing = 0
	_tune = 0
	_was = 0
	_flying = false


## Call once per physics tick while the car is racing. `velocity` only matters while it flies.
func follow(car: RaceCar, velocity: Vector3) -> void:
	if car.state == RaceCar.State.WRECKED:
		return
	var delta := get_physics_process_delta_time()
	var flying := car.state == RaceCar.State.FLYING
	if _flying:   # coming down on the track is a knock too
		_listen_for_knocks(velocity)
	_moving = velocity
	_flying = flying

	var speed := absf(car.speed)
	gear = gear_for(speed, gear)
	var pulling := not flying and not is_coasting(car.speed, _was, global_basis, car.oily)
	_was = car.speed
	throttle = lerpf(throttle, float(pulling), 1 - exp(-10 * delta))
	if flying or finished:   # nothing drives the wheels, whatever car.speed says
		revs = lerpf(revs, IDLE, 1 - exp(-3 * delta))
	else:
		revs = lerpf(revs, maxf(car.speed / GEARS[gear] * FULL, IDLE), 1 - exp(-16 * delta))
	squeal = 0.0 if flying else smoothstep(0.6, 1.0, absf(car.strain))

	var mix := loops_for(revs)
	for i in LOOPS.size():
		_play(_engine[i], mix[i] * lerpf(0.14, 0.32, throttle) * lerpf(0.7, 1, revs / FULL), revs / LOOPS[i] * _voice)
	var rolling := 0.0 if flying or car.state == RaceCar.State.JUMPING else speed / RaceCar.TOP_SPEED
	_play(_wheels, rolling * 0.25, 0.6 + 0.8 * rolling)
	_play(_squeal, squeal * 0.4, (0.92 + 0.08 * squeal + 0.15 * car.tip) * _voice)
	var effect := (get_parent() as Racer).car._effect
	if effect is SpeedEffect.NeonSign:
		_play(_neon, effect.lit * 0.08, 1)
	elif effect is SpeedEffect.Dashboard:
		_play(_chatter, effect.strength * 0.085, 1)
	elif effect is SpeedEffect.Confetti and can_process():
		_blow(effect.strength > (0.0 if _blown else 0.3), delta)
	elif effect is SpeedEffect.TimeTravel:
		_play(_lightning, effect.strength * 0.3, 1)
	elif effect is SpeedEffect.Backfire and can_process():
		_bang(effect.strength, DEEP if ToyCar.PAINTS.keys()[car.model] == "Batmobile" else 1.0)
	elif effect is SpeedEffect.SpinningCone and can_process():
		_ring(effect.strength > (0.0 if _ringing > 0 else 0.3), delta)     # once it plays, it goes on a little longer


func _play(p: AudioStreamPlayer3D, volume: float, pitch: float) -> void:
	p.volume_linear = volume
	p.max_db = p.volume_db   # or a camera closer than its unit_size would make it louder still
	p.pitch_scale = pitch
	if not p.playing:
		p.play(randf() * p.stream.get_length())


## A bang as the flames burst out, then crackles that come less often as they die down.
func _bang(flames: float, pitch: float) -> void:
	if flames > _flames + 0.5 or randf() < flames * 0.25:
		_backfire.volume_linear = lerpf(0.21, 0.53, flames) * sqrt(pitch)   # a deeper bang lasts longer, and would seem louder
		_backfire.max_db = _backfire.volume_db
		_backfire.pitch_scale = pitch
		_backfire.play()
	_flames = flames


## One toot as the confetti starts, which fades in and out like the chimes. A wreck hides the car, and that hushes it.
func _blow(on: bool, delta: float) -> void:
	_blowing = move_toward(_blowing, float(on), delta / 0.4)
	_horn.volume_linear = _blowing * 0.25
	_horn.max_db = _horn.volume_db
	if _blowing > 0 and not _blown:
		_blown = true
		_horn.play()
	elif _blowing == 0:
		_blown = false
		_horn.stop()


## The rear coming down after a jump, louder after a harder landing.
func slam(force: float) -> void:
	if can_process():
		_slam.volume_linear = lerpf(0.35, 1, force)
		_slam.max_db = _slam.volume_db
		_slam.pitch_scale = randf_range(0.96, 1.04)
		_slam.play()


## The chimes fade in and out, and carry on from the same note when the car has only slowed down for a moment.
func _ring(on: bool, delta: float) -> void:
	_ringing = move_toward(_ringing, float(on), delta / 0.4)
	_chimes.volume_linear = _ringing * 0.18
	_chimes.max_db = _chimes.volume_db
	if _ringing > 0 and not _chimes.playing:
		_chimes.play(_tune)
	elif _ringing == 0 and _chimes.playing:
		_tune = _chimes.get_playback_position()
		_chimes.stop()


## Gravity and the odd lost report only ever pull a flying car down, so any other jolt is something it hit.
func _listen_for_knocks(velocity: Vector3) -> void:
	var jolt := velocity - _moving
	jolt.y = maxf(jolt.y, 0)
	if jolt.length() > KNOCK:
		_knock.volume_linear = clampf(jolt.length() / 12, 0.2, 1)
		_knock.max_db = _knock.volume_db
		_knock.play()


## Has the driver let go? Told from how the speed changed in the last tick, less what the hill explains.
static func is_coasting(speed: float, was: float, facing: Basis, oily := false) -> bool:
	var push := (speed - was) * Engine.physics_ticks_per_second - RaceCar.GRAVITY * facing.z.y
	# Halfway between holding space and coasting. After a boost, holding space slows the car too, down to top speed.
	return push <= (1 - 0.3 * RaceCar.OILY * absf(speed) if oily else minf(1 - 0.3 * absf(speed), 16 - absf(speed)))


## Change up near full revs, and down only well below them, so it never flutters between two gears.
static func gear_for(speed: float, now: int) -> int:
	while now < GEARS.size() - 1 and speed > GEARS[now] * 0.96:
		now += 1
	while now > 0 and speed < GEARS[now] * 0.5:
		now -= 1
	return now


## How loud each engine loop is. The two nearest the engine's speed share it.
static func loops_for(at: float) -> Array[float]:
	var mix: Array[float] = [0, 0, 0, 0]
	for i in LOOPS.size() - 1:
		if at <= LOOPS[i + 1] or i == LOOPS.size() - 2:
			var t := clampf(inverse_lerp(log(LOOPS[i]), log(LOOPS[i + 1]), log(at)), 0, 1)
			mix[i] = cos(t * PI / 2)
			mix[i + 1] = sin(t * PI / 2)
			break
	return mix
