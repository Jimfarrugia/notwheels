extends SceneTree
## Checks the graphics levels: what a new PC gets, what the button in Settings does and saves, and that High changes nothing.
## Run: godot --headless --path . -s tools/test_graphics.gd

var failed := false


func _initialize() -> void:
	Menu.settings = "user://test_graphics.cfg"
	DirAccess.remove_absolute(Menu.settings)
	_check(Graphics.pick(RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU, "Intel(R) HD Graphics 520 (SKL GT2)") == "Low", "a laptop's built-in graphics get Low")
	_check(Graphics.pick(RenderingDevice.DEVICE_TYPE_DISCRETE_GPU, "AMD Radeon R9 380 Series (RADV TONGA)") == "Medium", "an R9 380 gets Medium")
	_check(Graphics.pick(RenderingDevice.DEVICE_TYPE_DISCRETE_GPU, "AMD Radeon RX 580 Series (RADV POLARIS10)") == "High", "an RX 580 gets High")

	_check(String(ProjectSettings.get_setting("rendering/driver/depth_prepass/disable_for_vendors")).contains("Intel"), "Intel graphics skip the depth pass that made white flashes")

	var track: Track = Level.all[0].track(2)
	var open := track.pieces(2)
	var apart := 0.0      # the widest gap left, and the most that two pieces overlap
	var overlap := 0.0
	for i in open.size():
		var joint := track.pose(track.length * (i + 1) / open.size()).affine_inverse()
		var behind := joint * (Track.close_gap(open[i]).surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array)
		var end := INF
		for v in behind:
			if v.length_squared() < 4:
				end = minf(end, v.z)   # forward is -Z
		apart = maxf(apart, end)
		overlap = maxf(overlap, -end)
	_check(apart <= 0 and overlap < 0.003, "on Low, the track's pieces meet (from %.4f apart to %.4f over)" % [apart, overlap])

	var game: Node = (load("res://game.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await process_frame
	var menu: Menu = game.menu
	menu._save("volume", "Music", 50)
	Graphics.choose("High")
	var untouched: Node3D = game.level.room()
	_check(_same(game.room.get_node("Environment").environment, untouched.get_node("Environment").environment)
		and _same(game.room.get_node("Sun"), untouched.get_node("Sun")), "High leaves the room's light and effects alone")
	untouched.free()
	menu._settings()
	_check(_press(menu, "Graphics: High") == ["Graphics: Medium"] and not Graphics.blurs(), "Medium comes after High, at once")
	if game.cat:
		await physics_frame
		await physics_frame
		var layers := 0
		var under: Material = game.cat._skin
		while under.next_pass:
			layers += 1
			under = under.next_pass
		_check(layers == 4, "and thins out the cat's fur (%d layers)" % layers)
	_check(_press(menu, "Graphics: Medium") == ["Graphics: Low After a Restart", "Restart Now"], "Low says it needs a restart")
	_check(_saved("graphics", "level") == "Low" and _saved("rendering", "renderer/rendering_method") == "gl_compatibility", "Low and its renderer are saved for next time")
	_check(_press(menu, "Graphics: Low After a Restart") == ["Graphics: High"] and Graphics.blurs(), "High comes back at once")
	_check(_saved("graphics", "level") == "High" and _saved("rendering", "renderer/rendering_method") == null, "and is saved, with the usual renderer")
	_check(_saved("volume", "Music") == 50, "the other settings are kept")
	DirAccess.remove_absolute(Menu.settings)
	print("FAILED" if failed else "All graphics checks passed")
	quit(1 if failed else 0)


## Press a line in Settings, and say what its graphics lines read afterwards.
func _press(menu: Menu, line: String) -> Array:
	for button in menu._list.get_children():
		if button is Button and button.text == line:
			button.pressed.emit()
			break
	return menu._list.get_children().filter(func(b: Node) -> bool: return b is Button and (b.text.begins_with("Graphics") or b.text.begins_with("Restart"))).map(func(b: Button) -> String: return b.text)


func _saved(section: String, key: String) -> Variant:
	var file := ConfigFile.new()
	file.load(Menu.settings)
	return file.get_value(section, key) if file.has_section_key(section, key) else null


func _same(a: Object, b: Object) -> bool:
	for property in a.get_property_list():
		var kind := typeof(a.get(property.name))
		if property.usage & PROPERTY_USAGE_STORAGE and kind != TYPE_OBJECT and a.get(property.name) != b.get(property.name):
			print("  differs: ", property.name)
			return false
	return true


func _check(ok: bool, what: String) -> void:
	print("ok      " if ok else "FAILED  ", what)
	failed = failed or not ok
