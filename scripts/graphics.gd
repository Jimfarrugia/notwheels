class_name Graphics
extends RefCounted
## The three graphics levels. High is the approved look and changes nothing. Medium leaves out the costliest effects.
## Low uses Godot's simpler Compatibility renderer, which can only be chosen as the game starts, so going to or from it
## needs a restart. Only looks change: players on different levels can race each other.
## To try a level without saving it: "-- --graphics=Medium", or "--rendering-method gl_compatibility" before the "--" for Low.

const LEVELS := ["High", "Medium", "Low"]   # in the order the button goes through them
const SIMPLE := "gl_compatibility"
const LOW_FPS := 30   # an even 30 looks smoother than a rate that wobbles. 60 is next, once the laptop has shown it can hold it

static var chosen := "High"   # in Settings. Low, or leaving it, waits for a restart
static var _room: Node3D


## Call once, with the room in the scene.
static func start(room: Node3D) -> void:
	_room = room
	var saved := ConfigFile.new()
	saved.load(Menu.settings)
	chosen = saved.get_value("graphics", "level", "")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--graphics="):
			chosen = a.trim_prefix("--graphics=")
	if chosen not in LEVELS:
		chosen = "Low" if _is_simple() else pick(RenderingServer.get_video_adapter_type(), RenderingServer.get_video_adapter_name())
		if not _is_simple() and DisplayServer.get_name() != "headless":   # started normally, on a real screen
			save()
			if needs_restart():   # the first run on a PC that needs Low
				restart()
	_apply()


## A level for a PC that has never run the game. Players can change it.
static func pick(type: RenderingDevice.DeviceType, card: String) -> String:
	if type != RenderingDevice.DEVICE_TYPE_DISCRETE_GPU:
		return "Low"
	# shortcut: only knows the older Radeons, like Dad's R9 380. Measure a few frames instead if other cards turn up
	return "Medium" if card.contains("Radeon R") and not card.contains("Radeon RX") else "High"


## Call whenever another level's room comes into the scene.
static func use(room: Node3D) -> void:
	_room = room
	_apply()


static func choose(level: String) -> void:
	chosen = level
	save()
	_apply()


## Godot reads the renderer from the same file as it starts: see "project_settings_override" in project.godot.
static func save() -> void:
	var saved := ConfigFile.new()
	saved.load(Menu.settings)
	saved.set_value("graphics", "level", chosen)
	saved.set_value("rendering", "renderer/rendering_method", SIMPLE if chosen == "Low" else null)
	saved.save(Menu.settings)


static func needs_restart() -> bool:
	return (chosen == "Low") != _is_simple()


static func restart() -> void:
	OS.set_restart_on_exit(true, OS.get_cmdline_args() + PackedStringArray(["--"]) + OS.get_cmdline_user_args())
	_room.get_tree().quit()


## Blur what's far behind the car?
static func blurs() -> bool:
	return chosen == "High"


## Are shaders only built when something first needs them?
static func builds_late() -> bool:
	return _is_simple()


## How many layers of fur the cat has. Goes by the renderer that's running: Low, or leaving it, waits for a restart.
static func fur() -> int:
	return 0 if _is_simple() else 9 if chosen == "High" else 4


## May moving effects light up the track? Each new mix of light and material makes Low stop to build a shader mid-race.
static func effects_shine() -> bool:
	return not _is_simple()


static func _is_simple() -> bool:
	return RenderingServer.get_current_rendering_method() == SIMPLE


static func _apply() -> void:
	var env: Environment = _room.get_node("Environment").environment
	if not _is_simple():
		env.ssr_enabled = chosen == "High"
		return
	# Low, whatever is chosen for after a restart. Glow stays: without it the track turns yellow
	env.ssao_enabled = false
	env.fog_enabled = true   # a plain haze instead of the sunlit one
	env.fog_light_color = env.get_meta("low_haze", Color(0.80, 0.66, 0.50))   # sunlit indoors. A level outdoors has its own
	env.fog_density = env.get_meta("low_haze_density", 0.003)
	env.fog_sky_affect = 0
	_room.get_node("Dust").hide()
	var sun: DirectionalLight3D = _room.get_node("Sun")
	sun.light_energy = sun.get_meta("low", 3.4)   # this renderer whites out sooner. A level may say how strong it is there
	sun.directional_shadow_max_distance = sun.get_meta("low_reach", sun.directional_shadow_max_distance)   # one shadow map covers it all, so less is sharper
	sun.shadow_normal_bias = sun.get_meta("low_bias", sun.shadow_normal_bias)
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL   # split shadows lose whatever is far from the camera here
	var screen := _room.get_viewport()
	screen.msaa_3d = Viewport.MSAA_2X   # TAA needs the other renderer
	screen.scaling_3d_scale = 0.58      # the writing stays sharp
	screen.mesh_lod_threshold = 4       # simpler shapes for what's small on the screen
	RenderingServer.directional_shadow_atlas_set_size(2048, true)
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW)
	Engine.max_fps = LOW_FPS
	_dull()


## Call for whichever track is shown. On Low, close the gaps between its pieces, and let a plain strip throw its shadow.
static func simplify_track(part: Node3D) -> void:
	var shade: Node3D = part.get_node_or_null("Shade")   # there's none under the pillars or grass
	if not _is_simple() or not shade or shade.visible:
		return
	shade.show()
	for piece: MeshInstance3D in part.find_children("Piece*", "MeshInstance3D", true, false):
		piece.mesh = Track.close_gap(piece.mesh)
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piece.material_override.albedo_color = Color(0.98, 0.34, 0.12)   # without the sky's reflection, sunlit track turned yellow


## No shine or fine surface detail on the room and track, which cost a third of a frame on the laptop. Cars keep theirs, or their paint turns black.
static func _dull() -> void:
	_room.get_node("RoomReflection").reflection_mask = ToyCar.VISUAL_LAYER
	for part: GeometryInstance3D in _room.find_children("*", "GeometryInstance3D", true, false):
		var looks: Array[Material] = [part.material_override, part.material_overlay]
		var mesh: Mesh = part.mesh if part is MeshInstance3D else part.multimesh.mesh if part is MultiMeshInstance3D else null
		for i in mesh.get_surface_count() if mesh else 0:
			looks.append(part.get_active_material(i) if part is MeshInstance3D else mesh.surface_get_material(i))
		for look in looks:
			if look is BaseMaterial3D:
				look.specular_mode = BaseMaterial3D.SPECULAR_DISABLED   # the sun's
				look.metallic_specular = 0   # and the sky's. Turning that off in the environment would take it from the cars too
				look.clearcoat_enabled = false
				look.normal_enabled = false
				look.metallic = 0   # bare metal shows nothing but reflections, so it would be black
