@tool
extends EditorPlugin
## Godot has no command-line lightmap bake, so press the editor's own button.


func _enter_tree() -> void:
	if OS.get_environment("NW_BAKE") != "":
		_bake.call_deferred(OS.get_environment("NW_BAKE"))


func _bake(path: String) -> void:
	await _wait(3.0)
	EditorInterface.open_scene_from_path(path)
	await _wait(2.0)
	var gi: LightmapGI = EditorInterface.get_edited_scene_root().find_children("*", "LightmapGI")[0]
	EditorInterface.get_selection().clear()
	EditorInterface.get_selection().add_node(gi)
	EditorInterface.edit_node(gi)
	await _wait(1.0)
	for b: Button in EditorInterface.get_base_control().find_children("*", "Button", true, false):
		if b.text == "Bake Lightmaps":
			print("BAKE start")
			var t := Time.get_ticks_msec()
			b.pressed.emit()
			await _wait(1.0)
			print("BAKE done in ", (Time.get_ticks_msec() - t) / 1000.0, " s, users ", gi.light_data.get_user_count(), ", save ", error_string(EditorInterface.save_scene()))
			break
	for w: AcceptDialog in EditorInterface.get_base_control().find_children("*", "AcceptDialog", true, false):
		if w.visible:
			print("BAKE dialog: ", w.dialog_text)
	await _wait(1.0)
	get_tree().quit()


func _wait(s: float) -> Signal:
	return get_tree().create_timer(s).timeout
