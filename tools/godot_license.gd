extends SceneTree
## Writes the licences of Godot and everything inside it, which must go with the app, to the file named after "--".


func _initialize() -> void:
	var file := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	file.store_line("Not Wheels is made with Godot Engine, https://godotengine.org\n\n" + Engine.get_license_text())
	for part in Engine.get_copyright_info():
		file.store_line("\n" + part.name)
		for piece in part.parts:
			file.store_line("  (c) %s\n  Licence: %s" % ["\n  (c) ".join(piece.copyright), piece.license])
	var texts := Engine.get_license_info()
	for title: String in texts:
		file.store_line("\n--- %s ---\n\n%s" % [title, texts[title]])
	quit()
