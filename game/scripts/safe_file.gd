class_name SafeFile
## Writes a file so that the app closed or killed halfway (Android does that)
## leaves the last good one, never half of a new one (#636): the save, and the
## settings kept on the device beside it.


## Writes `text` to `path` through `path`.tmp; the file it replaces becomes
## `backup` (when given). False if it couldn't be written.
static func write(path: String, text: String, backup := "") -> bool:
	var tmp := path + ".tmp"
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		push_error("Could not write %s (error %d)" % [tmp, FileAccess.get_open_error()])
		return false
	var stored := file.store_string(text) and file.get_error() == OK
	file.close()
	if not stored:
		push_error("Could not write all of %s" % tmp)
		DirAccess.remove_absolute(tmp)
		return false
	if backup != "" and FileAccess.file_exists(path):
		DirAccess.rename_absolute(path, backup)
	var err := DirAccess.rename_absolute(tmp, path)
	if err != OK:
		push_error("Could not move %s to %s (error %d)" % [tmp, path, err])
		return false
	return true
