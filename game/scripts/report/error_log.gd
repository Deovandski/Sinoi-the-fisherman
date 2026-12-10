class_name ErrorLog
extends Logger
## The game's last errors, for a bug report (issue #475): Godot hands every
## error and warning to this logger (OS.add_logger, from BugReport.start()).
## It keeps the last few in memory and in user://errors.log, so after a crash
## the next start still knows what went wrong. Nothing leaves the device
## unless the player sends a report (Settings › Report issue).
##
## Godot may call it from any thread, so the list is behind a mutex.

const PATH := "user://errors.log"
const KEEP := 12

var _lines: PackedStringArray = []
var _lock := Mutex.new()
var _writing := false


func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, script_backtraces: Array[ScriptBacktrace]) -> void:
	var kind: String = ["ERROR", "WARNING", "SCRIPT ERROR", "SHADER ERROR"][clampi(error_type, 0, 3)]
	var what := rationale if rationale != "" else code
	var where := "%s:%d" % [file.get_file(), line]
	# A script error says where in the game's own scripts it happened.
	for bt in script_backtraces:
		if bt != null and bt.get_frame_count() > 0:
			where = "%s:%d (%s)" % [bt.get_frame_file(0).get_file(), bt.get_frame_line(0), bt.get_frame_function(0)]
			break
	if where.begins_with(":"):
		where = function
	add("%s: %s at %s" % [kind, what.strip_edges().replace("\n", " ").left(200), where])


func _log_message(_message: String, _error: bool) -> void:
	pass


## Adds one line (the newest last), and writes the list down.
func add(text: String) -> void:
	_lock.lock()
	_lines.append(text)
	while _lines.size() > KEEP:
		_lines.remove_at(0)
	var copy := _lines.duplicate()
	var writing := _writing
	_writing = true
	_lock.unlock()
	if writing:   # an error while writing the file: don't write again
		return
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f != null:
		f.store_string("\n".join(copy))
		f.close()
	_lock.lock()
	_writing = false
	_lock.unlock()


## The errors so far this session, oldest first.
func lines() -> PackedStringArray:
	_lock.lock()
	var copy := _lines.duplicate()
	_lock.unlock()
	return copy


## Reads the errors the last session left (before this one writes over them).
static func previous() -> PackedStringArray:
	if not FileAccess.file_exists(PATH):
		return PackedStringArray()
	var text := FileAccess.get_file_as_string(PATH)
	return PackedStringArray() if text.strip_edges() == "" else text.split("\n", false)
