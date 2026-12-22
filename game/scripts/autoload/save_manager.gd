extends Node
## Saves the game locally and moves saves in and out as JSON files.
##
## - Local save: user://save.json (IndexedDB in browsers, app storage on Android).
## - Export: browser download on the web; the system file picker on Android
##   and desktop, with a clipboard fallback.
## - Import: file picker on every platform, with a clipboard fallback.
##
## The JSON format is documented in docs/SAVE_FORMAT.md. Bump VERSION whenever
## the format changes. Until the Official Alpha an older version's save doesn't
## load at all
## (Deovandski, 2026-12-11, issue #514: "Anyone that has an older version has
## to start a fresh game"): the game starts fresh, keeps the old file as
## user://save.older.json and says so once on the home screen. From the
## Official Alpha on (Deovandski, 2026-12-12: most likely near 0.7 or 0.8, he
## says when) saves carry over every update, and changes migrate.

signal changed
signal message(text: String)

const FORMAT := "sinoi-save"
const VERSION := 101
## Imports only (the game's own save has no limit). 32 MB is far beyond any
## real save, and a wrong file (a video, say) is turned away by its size before
## it's read (issue #134; it was 1 MB; checked before reading since #636).
const MAX_IMPORT_BYTES := 32_000_000

var save_path := "user://save.json"
var data: Dictionary = {}
## True after load_local() set aside an older version's save (issue #514), until
## the home screen has said so.
var older_dropped := false

var _web_callback = null  # Keeps the JavaScript callback alive while the picker is open.


func _ready() -> void:
	# Battery saver (issue #451): the frame cap follows every save that loads.
	changed.connect(func() -> void: BatterySaver.apply(data.get("settings", {})))
	load_local()


# ---------------------------------------------------------------------------
# Data
# ---------------------------------------------------------------------------

static func default_data() -> Dictionary:
	var now := Time.get_datetime_string_from_system(true)
	return {
		"format": FORMAT,
		"version": VERSION,
		"game_version": str(ProjectSettings.get_setting("application/config/version", "0.0.0")),
		"created_at": now,
		"updated_at": now,
		"pearls": Trip.start_pearls(),
		"catches": [],
		# The catches rolled out of the log (#636, CatchLog): each day's
		# totals ({"<day>": {"count", "fish", "places", "night"}}) and how many.
		"catch_days": {},
		"catches_rolled": 0,
		# One entry per fish species caught (see Journal.record()).
		"journal": {},
		# The songs heard so far (issue #953, the jukebox), kept over a new game.
		"songs_heard": [],
		# The Photo album (issue #952, PhotoAlbum): each picture's recipe.
		"album": [],
		"settings": {
			"timing_forgiveness": 0,
			"left_handed": false,
			# Volumes, 0..1 (issue #91; 0 = off).
			"music_volume": 1.0,
			"sounds_volume": 1.0,
			# The game's language (issue #212): "" follows the device, or a
			# code from Languages.LIST.
			"language": "",
			# Battery saver (issue #451): at most 60 frames a second. Off by default.
			"battery_saver": false,
			# The day in review before bed (issue #937). On by default.
			"day_review": true,
			# The home screen's song (issue #953): "" plays it by vibe.
			"home_song": "",
		},
		# Where Sinoi is on the world map (a place id in data/places.json).
		"location": Travel.start(),
		# Play mode (the main loop, docs/white-paper/10-main-loop.md).
		"play": Trip.new_play(),
		# The mini-games the player has met (issue #347): a fight mode's id,
		# or "land:<id>" for a land game. The first time, its card holds 3 s.
		# A game over keeps it.
		"seen_modes": [],
		# Achievements (issue #136): the stats behind them and when each was
		# unlocked. A game over keeps them.
		"achievements": Achievements.new_record(),
		# Looks bought with balls at the tailor shop (issue #581): what's owned
		# and what's in use. A game over keeps them.
		"styles": Styles.new_record(),
		# The True Sanbi King (issue #690): {"met_day", "met_at"} once he's met
		# him; his blessing lifts every Sanbi after. A game over keeps it.
		"true_king": {},
		# Development playtests (see FightSession.to_dict()):
		# fight_modes: per mode, the chosen difficulty and totals per level
		#   (fight-box test);
		# fish: totals and bests per fish (fish test);
		# streak: catches in a row in the fish test, now and best;
		# backpack: what's packed in the backpack test (size and pieces).
		"playtest": {
			"fight_modes": {},
			"fish": {},
			"streak": {"current": 0, "best": 0},
			# The backpack test screen's backpack (scripts/backpack/backpack.gd).
			"backpack": {},
		},
	}


## The save as indented JSON, for exports and people to read.
func to_json() -> String:
	return JSON.stringify(data, "  ")


## The save as compact JSON: the local file, written after every catch, is
## about a third smaller and quicker to write this way (#636).
func to_compact_json() -> String:
	return JSON.stringify(data)


## Validates and applies a save. Returns {"ok": bool, "message": String}.
## `max_bytes` guards imports against huge files (in characters here; a file is
## checked in bytes before it's read); the game's own local save passes 0 (no
## limit), so a long game's save is never thrown away for its size.
func apply_json(text: String, max_bytes := MAX_IMPORT_BYTES) -> Dictionary:
	if max_bytes > 0 and text.length() > max_bytes:
		return _fail(tr("That file is too big to be a save."))
	# The town was written "SweetLake" until 2026-12-22; it is the World Lore's Sweetlake.
	text = text.replace("SweetLake", "Sweetlake")
	var json := JSON.new()
	if json.parse(text) != OK:
		return _fail(tr("That file isn't valid save data (not JSON)."))
	var parsed = json.data
	if typeof(parsed) != TYPE_DICTIONARY:
		return _fail(tr("That file isn't valid save data (not JSON)."))
	if parsed.get("format", "") != FORMAT:
		return _fail(tr("That JSON isn't a Sinoi the Fisherman save."))
	var version := int(parsed.get("version", 0))
	if version < 1:
		return _fail(tr("That save has no version number."))
	if version > VERSION:
		return _fail(tr("That save comes from a newer version of the game. Update the game first."))
	if version < VERSION:
		# Before the Official Alpha an older save doesn't load (issue #514): a new game.
		var out := _fail(tr("That save comes from an older version of the game. Until the Official Alpha, older saves can't be loaded."))
		out["older"] = true
		return out
	data = _merge_defaults(parsed, default_data())
	data["version"] = VERSION
	# A save standing at a place the game left out (Fork Point, 2026-12-22)
	# wakes at the place next to it (places.json travel.left_out).
	data["location"] = Travel.here(str(data.get("location", "")))
	changed.emit()
	return {"ok": true, "message": tr("Save loaded.")}


func _fail(text: String) -> Dictionary:
	return {"ok": false, "message": text}


## Fills in keys a save is missing and drops values of the wrong type.
static func _merge_defaults(save: Dictionary, defaults: Dictionary) -> Dictionary:
	var out := defaults.duplicate(true)
	for key in save.keys():
		if not out.has(key):
			out[key] = save[key]
		elif typeof(out[key]) == TYPE_DICTIONARY and typeof(save[key]) == TYPE_DICTIONARY:
			out[key] = _merge_defaults(save[key], out[key])
		elif _same_kind(out[key], save[key]):
			out[key] = save[key]
	return out


static func _same_kind(a, b) -> bool:
	var numbers := [TYPE_INT, TYPE_FLOAT]
	if typeof(a) in numbers and typeof(b) in numbers:
		return true
	return typeof(a) == typeof(b)


# ---------------------------------------------------------------------------
# Local save
# ---------------------------------------------------------------------------

## Writes the save safely (#636): the new save goes to a file of its own
## first, the last one becomes the backup, and only then does the new one take
## its name. The app closed or killed halfway through (Android does that) leaves
## the last good save, never a half-written one.
func save_local() -> bool:
	DayLedger.count(data)   # the day's balls in and out (#937)
	data["updated_at"] = Time.get_datetime_string_from_system(true)
	var ok := write_safely(save_path, to_compact_json(), backup_path())
	if OS.has_feature("web"):
		JavaScriptBridge.force_fs_sync()
	return ok


## Writes `text` to `path` through `path`.tmp; the file it replaces becomes
## `backup` (when given). False if it couldn't be written.
static func write_safely(path: String, text: String, backup := "") -> bool:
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


func load_local() -> void:
	# No save, but a backup: the app stopped between the two renames.
	var path := save_path
	if not FileAccess.file_exists(path) and FileAccess.file_exists(backup_path()):
		path = backup_path()
	if FileAccess.file_exists(path):
		var result := apply_json(FileAccess.get_file_as_string(path), 0)
		if result.ok:
			return
		# An unreadable save with a good backup (#636): the backup, one save
		# back, rather than a new game. The unreadable one is kept.
		if not result.get("older", false) and path == save_path and FileAccess.file_exists(backup_path()):
			if apply_json(FileAccess.get_file_as_string(backup_path()), 0).ok:
				DirAccess.copy_absolute(save_path, unreadable_path())
				push_warning("Local save unreadable, loaded the backup (kept the bad one as %s): %s" % [unreadable_path(), result.message])
				return
		if result.get("older", false):
			# An older version's save (issue #514): kept aside, a new game, and
			# the home screen says so once.
			DirAccess.copy_absolute(path, older_path())
			older_dropped = true
			push_warning("Local save is from an older version, starting fresh (kept as %s)" % older_path())
		else:
			# Keep the unreadable save (a newer version's, or damaged) before
			# the fresh game's first save writes over it.
			DirAccess.copy_absolute(path, unreadable_path())
			push_warning("Local save unreadable, starting fresh (kept as %s): %s" % [unreadable_path(), result.message])
	data = default_data()
	changed.emit()


## Where load_local() keeps a save it couldn't read: user://save.unreadable.json.
func unreadable_path() -> String:
	return save_path.get_basename() + ".unreadable.json"


## Where load_local() keeps an older version's save: user://save.older.json.
func older_path() -> String:
	return save_path.get_basename() + ".older.json"


## The save before the last one (#636): user://save.bak.json.
func backup_path() -> String:
	return save_path.get_basename() + ".bak.json"


## Every file the local save uses: the save, its backup, its half-written copy
## and the ones set aside. For tests that start from no save at all.
func local_files() -> Array[String]:
	return [save_path, backup_path(), save_path + ".tmp", unreadable_path(), older_path()]


## Hard reset (Settings › Save, issue #726): the whole save goes, the
## achievements, the Journal, his XP and the merchants' hearts too.
func reset() -> void:
	data = default_data()
	save_local()
	changed.emit()


## Soft reset (issue #726; Deovandski: "Soft reset basically resets the save
## as if it is a instant game over"): a new game, as after a game over's
## Start again (Trip.start_over). The achievements, the Journal, his XP and
## the merchants' hearts stay. A ready-made save from Dev Mode starts from
## nothing instead, as the hard reset does ("Dev mode games require a full
## fresh start (Hard reset) once one of its saves are loaded").
func soft_reset() -> void:
	if DevMode.ready_made(data):
		data = default_data()
	else:
		Trip.start_over(data)
	save_local()
	changed.emit()


# ---------------------------------------------------------------------------
# Export
# ---------------------------------------------------------------------------

func export_file_name() -> String:
	var stamp := Time.get_datetime_string_from_system(false).replace(":", "").replace("-", "").replace("T", "-")
	return "sinoi-save-%s.json" % stamp


## Call from a button press: browsers only allow downloads from user input.
func export_save() -> void:
	save_local()
	var text := to_json()
	var file_name := export_file_name()
	if OS.has_feature("web"):
		JavaScriptBridge.download_buffer(text.to_utf8_buffer(), file_name, "application/json")
		message.emit(tr("Save downloaded as %s.") % file_name)
	elif DisplayServer.has_feature(DisplayServer.FEATURE_NATIVE_DIALOG_FILE):
		DisplayServer.file_dialog_show(tr("Export save"), OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS),
			file_name, false, DisplayServer.FILE_DIALOG_MODE_SAVE_FILE,
			PackedStringArray(["*.json ; " + tr("JSON save")]), _on_export_path_chosen.bind(text))
	else:
		_export_to_clipboard(text)


func _on_export_path_chosen(status: bool, paths: PackedStringArray, _filter: int, text: String) -> void:
	if not status or paths.is_empty():
		message.emit(tr("Export cancelled."))
		return
	var file := FileAccess.open(paths[0], FileAccess.WRITE)
	if file == null:
		_export_to_clipboard(text)
		return
	file.store_string(text)
	file.close()
	message.emit(tr("Save exported."))


func _export_to_clipboard(text: String) -> void:
	DisplayServer.clipboard_set(text)
	message.emit(tr("Save copied to the clipboard. Paste it into a .json file to keep it."))


# ---------------------------------------------------------------------------
# Import
# ---------------------------------------------------------------------------

## Call from a button press: browsers only open file pickers from user input.
func import_save() -> void:
	if OS.has_feature("web"):
		_web_pick_file()
	elif DisplayServer.has_feature(DisplayServer.FEATURE_NATIVE_DIALOG_FILE):
		DisplayServer.file_dialog_show(tr("Import save"), OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS),
			"", false, DisplayServer.FILE_DIALOG_MODE_OPEN_FILE,
			PackedStringArray(["*.json ; " + tr("JSON save")]), _on_import_path_chosen)
	else:
		import_from_clipboard()


func _on_import_path_chosen(status: bool, paths: PackedStringArray, _filter: int) -> void:
	if not status or paths.is_empty():
		message.emit(tr("Import cancelled."))
		return
	var file := FileAccess.open(paths[0], FileAccess.READ)
	if file == null:
		message.emit(tr("Couldn't open that file. Try copying the save text and using Paste save."))
		return
	if file.get_length() > MAX_IMPORT_BYTES:   # turned away before it's read (#636)
		message.emit(tr("That file is too big to be a save."))
		return
	_finish_import(file.get_as_text())


func import_from_clipboard() -> void:
	_finish_import(DisplayServer.clipboard_get())


func _finish_import(text: String) -> void:
	var result := apply_json(text)
	if result.ok:
		save_local()
	message.emit(result.message)


func _web_pick_file() -> void:
	_web_callback = JavaScriptBridge.create_callback(_on_web_file_text)
	var window = JavaScriptBridge.get_interface("window")
	window.sinoiReceiveSave = _web_callback
	JavaScriptBridge.eval("""
		(function () {
			var input = document.createElement('input');
			input.type = 'file';
			input.accept = '.json,application/json';
			input.onchange = function (event) {
				var file = event.target.files && event.target.files[0];
				if (!file) { return; }
				if (file.size > %d) { window.sinoiReceiveSave('', true); return; }
				var reader = new FileReader();
				reader.onload = function () { window.sinoiReceiveSave(String(reader.result)); };
				reader.readAsText(file);
			};
			input.click();
		})();
	""" % MAX_IMPORT_BYTES, true)


func _on_web_file_text(args: Array) -> void:
	if args.is_empty():
		return
	if args.size() > 1 and bool(args[1]):   # too big: never read (#636)
		message.emit(tr("That file is too big to be a save."))
		return
	_finish_import(str(args[0]))
