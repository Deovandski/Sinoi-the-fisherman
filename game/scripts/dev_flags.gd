class_name DevFlags
extends RefCounted
## Dev Mode's switches, kept on this device in user://debug.json (not the
## save, so no save version; PRIVACY.md names the file): Show performance
## ("fps_graph", issue #550) and the land games' wide frame ("land_frame",
## issue #733). Each switch keeps the others when it's written.
##
##   DevFlags.on("land_frame")
##   DevFlags.set_on("land_frame", true)

const PATH := "user://debug.json"


static func _read() -> Dictionary:
	if not FileAccess.file_exists(PATH):
		return {}
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return data if data is Dictionary else {}


static func on(key: String) -> bool:
	return bool(_read().get(key, false))


static func set_on(key: String, value: bool) -> void:
	var data := _read()
	data[key] = value
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data, "\t"))
		f.close()
