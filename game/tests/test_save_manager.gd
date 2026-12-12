extends SceneTree
## Headless tests for SaveManager. Run from the repo root:
##   godot --headless --path game -s res://tests/test_save_manager.gd
## Exits with code 1 if any check fails (CI relies on this).

const SaveManagerScript := preload("res://scripts/autoload/save_manager.gd")

var _failures := 0


func _init() -> void:
	var sm: Node = SaveManagerScript.new()
	sm.save_path = "user://test_save.json"

	# Fresh data is valid and round-trips.
	sm.data = SaveManagerScript.default_data()
	sm.data.pearls = 42
	sm.data.catches.append({"fish": "magatum", "pearls": 5, "caught_at": "2026-11-08T12:00:00"})
	var text: String = sm.to_json()
	var other: Node = SaveManagerScript.new()
	var result: Dictionary = other.apply_json(text)
	_check(result.ok, "valid save is accepted")
	_check(int(other.data.pearls) == 42, "pearls survive the round trip")
	_check(other.data.catches.size() == 1, "catches survive the round trip")

	# Local save writes and reads back.
	_check(sm.save_local(), "local save writes")
	var reloaded: Node = SaveManagerScript.new()
	reloaded.save_path = sm.save_path
	reloaded.load_local()
	_check(int(reloaded.data.pearls) == 42, "local save reads back")

	# Bad input is rejected without touching current data.
	other.data.pearls = 7
	_check(not other.apply_json("not json").ok, "non-JSON is rejected")
	_check(not other.apply_json("[1, 2, 3]").ok, "a JSON array is rejected")
	_check(not other.apply_json('{"format": "something-else", "version": 1}').ok, "wrong format is rejected")
	_check(not other.apply_json('{"format": "sinoi-save"}').ok, "missing version is rejected")
	_check(not other.apply_json('{"format": "sinoi-save", "version": 999}').ok, "newer version is rejected")
	_check(int(other.data.pearls) == 7, "rejected imports leave data untouched")

	# Missing keys are filled and wrong types are replaced by defaults.
	var partial: Dictionary = other.apply_json('{"format": "sinoi-save", "version": %d, "pearls": "lots"}' % SaveManagerScript.VERSION)
	_check(partial.ok, "partial save is accepted")
	_check(int(other.data.pearls) == Trip.start_pearls(), "wrong-typed value falls back to the default")
	_check(other.data.has("settings") and other.data.settings.has("left_handed"), "missing keys are filled")
	_check(float(other.data.settings.get("music_volume")) == 1.0 and float(other.data.settings.get("sounds_volume")) == 1.0, "music and sound effects start at full volume")
	_check(str(other.data.location) == "Sanbi" and other.data.play.intro_seen == false and int(other.data.play.progress.level) == 1, "a save with no play section gets a new one, at Sanbi, level 1")

	_older_saves(other)

	# Version 36 (issue #307): the backpack in tabs, and the tabs' colours.
	var v36: Dictionary = SaveManagerScript.new().default_data()
	_check(typeof(v36.play.get("tab_colors")) == TYPE_ARRAY, "a new save has the tabs' colours")
	_check(int(v36.play.backpack.get("page", 0)) == 4, "and its backpack is in 4-row tabs")
	# Version 37 (issue #321): the good ending, shown once.
	_check(int(v36.play.get("made_it", -1)) == 0, "a new save hasn't seen the good ending")
	# Version 38 (issue #347): the mini-games met, so a first card holds.
	_check(typeof(v36.get("seen_modes")) == TYPE_ARRAY and (v36.seen_modes as Array).is_empty(), "a new save hasn't met any mini-game")
	# Version 39 (issue #373): a Forway loan counts what's been paid on it.
	_check(SaveManagerScript.VERSION >= 39 and (v36.play.loans.forway as Dictionary).is_empty(), "a new save owes Forway nothing, so nothing paid yet")
	# Version 40 (issue #399): Winga mail to the loan sharks.
	_check((v36.play.loans.get("contacted", null) as Array).is_empty() and (v36.play.loans.get("pleas", null) as Dictionary).is_empty(), "a new save has met no loan shark and sent no Winga mail")

	# Version 41 (issue #269): a legend's catch and backpack piece say so.
	var v41: Node = SaveManagerScript.new()
	_check(SaveManagerScript.VERSION >= 41 and v41.apply_json('{"format": "sinoi-save", "version": %d, "pearls": 5, "catches": [{"fish": "hash_sanbi", "pearls": 0, "quality": 1, "size_cm": 300.0, "streak": 0, "caught_at": "a", "legend": true}]}' % SaveManagerScript.VERSION).ok and bool(v41.data.catches[0].get("legend", false)), "a legend's catch keeps its legend mark")

	# Version 42 (issue #429): the months bought from each shark.
	var v42: Node = SaveManagerScript.new()
	_check(SaveManagerScript.VERSION >= 42 and v42.apply_json('{"format": "sinoi-save", "version": %d, "pearls": 5, "play": {"loans": {"sharks": {"sanbi": {"owed": 400.0, "due_day": 61, "late": 0}}, "bought": {"sanbi": 1}}}}' % SaveManagerScript.VERSION).ok and Loans.times_bought(v42.data, "sanbi") == 1, "the months bought from a shark are kept")

	_check(typeof(SaveManagerScript.new().default_data().playtest.get("backpack")) == TYPE_DICTIONARY, "the backpack test has a place in the save")
	# Playtest results survive a round trip.
	sm.data.playtest.fight_modes = {"wake_trail": {"difficulty": 7, "levels": {"7": {"catches": 2, "escapes": 1, "catch_seconds": 21.5, "good": 8.0, "judged": 10.0}}}}
	var round_trip: Node = SaveManagerScript.new()
	_check(round_trip.apply_json(sm.to_json()).ok, "save with playtest results is accepted")
	_check(int(round_trip.data.playtest.fight_modes.wake_trail.difficulty) == 7, "the chosen difficulty survives the round trip")
	sm.data.playtest.fish = {"sanbi": {"catches": 1, "escapes": 2, "catch_seconds": 40.0, "good": 5.0, "judged": 9.0}}
	sm.data.playtest.streak = {"current": 2, "best": 6}
	sm.data.journal = {"sanbi": {"caught": 4, "pearls_total": 70, "biggest_cm": 88.2, "biggest_quality": 3, "best_quality": 3, "first_caught_at": "a", "last_caught_at": "b"}}
	_check(round_trip.apply_json(sm.to_json()).ok and int(round_trip.data.playtest.fish.sanbi.escapes) == 2, "fish-test results survive the round trip")
	_check(int(round_trip.data.playtest.streak.best) == 6, "the streak survives the round trip")
	sm.data.play.intro_seen = true
	sm.data.location = "Forway"
	_check(round_trip.apply_json(sm.to_json()).ok and str(round_trip.data.location) == "Forway" and round_trip.data.play.intro_seen == true, "where Sinoi is and the play section survive the round trip")
	_check(int(round_trip.data.journal.sanbi.caught) == 4 and is_equal_approx(float(round_trip.data.journal.sanbi.biggest_cm), 88.2), "the journal survives the round trip")
	var restored := FightSession.from_dict(round_trip.data.playtest.fight_modes.wake_trail.levels["7"])
	_check(restored.catches == 2 and is_equal_approx(restored.average_catch_time(), 10.75), "playtest totals restore into a session")
	round_trip.free()

	# The import limit (32 MB, issue #134) is for imports only: a long game's
	# own save always loads, and a long game's export imports back.
	var big: Node = SaveManagerScript.new()
	big.save_path = "user://test_big_save.json"
	big.data = SaveManagerScript.default_data()
	big.data.pearls = 77
	for i in 8000:
		big.data.catches.append({"fish": "karkoi", "pearls": 3, "quality": 1, "size_cm": 20.0, "streak": 0, "caught_at": "2026-12-03T10:00:00"})
	big.save_local()
	_check(big.to_json().length() > 1_000_000, "the big save is over the old 1 MB limit")
	_check(SaveManagerScript.MAX_IMPORT_BYTES >= 32_000_000, "imports take up to 32 MB")
	var reimport: Node = SaveManagerScript.new()
	reimport.save_path = "user://test_big_import.json"
	_check(reimport.apply_json(big.to_json()).ok and reimport.data.catches.size() == 8000, "a long game's export (8,000 catches) imports back")
	reimport.free()
	_check(not big.apply_json(big.to_json(), 1000).ok, "an import over the limit is refused")
	var big_reloaded: Node = SaveManagerScript.new()
	big_reloaded.save_path = big.save_path
	big_reloaded.load_local()
	_check(int(big_reloaded.data.pearls) == 77 and big_reloaded.data.catches.size() == 8000, "a long local save still loads")
	for path in big.local_files():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	big.free()
	big_reloaded.free()

	# An unreadable local save is kept before the fresh game writes over it.
	var bad := FileAccess.open("user://test_bad_save.json", FileAccess.WRITE)
	bad.store_string('{"format": "sinoi-save", "version": 999, "pearls": 5}')
	bad.close()
	var fresh: Node = SaveManagerScript.new()
	fresh.save_path = "user://test_bad_save.json"
	fresh.load_local()
	_check(int(fresh.data.pearls) == Trip.start_pearls(), "an unreadable local save starts a fresh game")
	_check(FileAccess.get_file_as_string(fresh.unreadable_path()).contains('"version": 999'), "the unreadable save is kept as %s" % fresh.unreadable_path())
	DirAccess.remove_absolute(ProjectSettings.globalize_path(fresh.save_path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(fresh.unreadable_path()))
	fresh.free()

	for path in sm.local_files():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	sm.free()
	other.free()
	reloaded.free()
	_steen_habit()
	_battery_saver()
	_journey_slept()
	_safe_writes()
	_import_size_first()
	_catch_log_v55()

	if _failures == 0:
		print("All SaveManager tests passed.")
	quit(1 if _failures > 0 else 0)


## Version 43 (issue #435): Sinoi's Steen habit. A save without one gets a
## fresh one; a save with one keeps its days without.
func _steen_habit() -> void:
	var v42: Node = SaveManagerScript.new()
	_check(SaveManagerScript.VERSION >= 43 and v42.apply_json(('{"format": "sinoi-save", "version": %d, "pearls": 5, "play": {"day": 40}}' % SaveManagerScript.VERSION)).ok and Steen.without(v42.data) == 0 and Steen.sticks(v42.data) > 0, "a save without a Steen habit starts with a fresh one")
	var v43: Node = SaveManagerScript.new()
	_check(v43.apply_json(('{"format": "sinoi-save", "version": %d, "pearls": 5, "play": {"steen": {"sticks": 2, "without": 5}}}' % SaveManagerScript.VERSION)).ok and Steen.sticks(v43.data) == 2 and Steen.without(v43.data) == 5, "the Steen habit is kept")
	v42.free()
	v43.free()


## Version 44 (issue #451): the Battery saver switch, off by default, and the
## frame cap follows the save that loads.
func _battery_saver() -> void:
	var fresh := SaveManagerScript.default_data()
	_check(not BatterySaver.is_on(fresh.settings), "a new game has the battery saver off")
	BatterySaver.apply(fresh.settings)
	_check(Engine.max_fps == 0, "off: no frame cap")
	BatterySaver.apply({"battery_saver": true})
	_check(Engine.max_fps == BatterySaver.FPS, "on: at most %d frames a second" % BatterySaver.FPS)
	var v43: Node = SaveManagerScript.new()
	_check(SaveManagerScript.VERSION >= 44 and v43.apply_json(('{"format": "sinoi-save", "version": %d, "pearls": 5, "settings": {"music_volume": 0.5}}' % SaveManagerScript.VERSION)).ok and not BatterySaver.is_on(v43.data.settings), "a save without the setting has it off")
	v43.free()
	# A save with it on turns the cap on when the game starts.
	var file := FileAccess.open("user://test_battery_save.json", FileAccess.WRITE)
	file.store_string('{"format": "sinoi-save", "version": %d, "pearls": 5, "settings": {"battery_saver": true}}' % SaveManagerScript.VERSION)
	file.close()
	Engine.max_fps = 0
	var starting: Node = SaveManagerScript.new()
	starting.save_path = "user://test_battery_save.json"
	starting._ready()
	_check(Engine.max_fps == BatterySaver.FPS, "the game starts capped when the save has it on")
	starting.data = SaveManagerScript.default_data()
	starting.changed.emit()
	_check(Engine.max_fps == 0, "loading a save with it off lifts the cap")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(starting.save_path))
	starting.free()


## Version 45 (issue #456): a journey remembers where he slept at each
## circle. A journey saved without them carries on, with none remembered yet.
func _journey_slept() -> void:
	var v44: Node = SaveManagerScript.new()
	_check(SaveManagerScript.VERSION >= 45 and v44.apply_json(('{"format": "sinoi-save", "version": %d, "pearls": 5, "play": {"journey": {"from": "Forway", "to": "Sanbi", "day": 3, "at": 2}}}' % SaveManagerScript.VERSION)).ok and str(v44.data.play.journey.get("to", "")) == "Sanbi" and not v44.data.play.journey.has("slept"), "a journey without the nights carries on, with none remembered yet")
	v44.free()


## The local save is written safely (#636): through a file of its own, with
## the save before it kept as a backup. A half-written or damaged save falls
## back to that backup, and so does a save lost between the two renames.
func _safe_writes() -> void:
	var sm: Node = SaveManagerScript.new()
	sm.save_path = "user://test_safe_save.json"
	for path in sm.local_files():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	sm.data = SaveManagerScript.default_data()
	sm.data.pearls = 11
	_check(sm.save_local(), "safe writes: the first save writes")
	_check(not FileAccess.file_exists(sm.backup_path()), "safe writes: no backup before there's a save to back up")
	sm.data.pearls = 22
	sm.save_local()
	_check(FileAccess.file_exists(sm.backup_path()) and FileAccess.get_file_as_string(sm.backup_path()).contains('"pearls":11'), "safe writes: the save before is the backup")
	_check(not FileAccess.file_exists(sm.save_path + ".tmp"), "safe writes: nothing half-written is left")
	_check(not FileAccess.get_file_as_string(sm.save_path).contains("\n"), "safe writes: the local save is compact JSON")
	_check(sm.to_json().contains("\n"), "safe writes: an export is still indented")
	# The app killed halfway through writing: the save is cut short.
	var text := FileAccess.get_file_as_string(sm.save_path)
	var cut := FileAccess.open(sm.save_path, FileAccess.WRITE)
	cut.store_string(text.left(text.length() / 2))
	cut.close()
	var back: Node = SaveManagerScript.new()
	back.save_path = sm.save_path
	back.load_local()
	_check(int(back.data.pearls) == 11, "safe writes: a damaged save falls back to the backup (%d pearls)" % int(back.data.pearls))
	_check(FileAccess.file_exists(back.unreadable_path()), "safe writes: and the damaged one is kept")
	# Stopped between the renames: no save, only the backup.
	DirAccess.remove_absolute(ProjectSettings.globalize_path(sm.save_path))
	var lost: Node = SaveManagerScript.new()
	lost.save_path = sm.save_path
	lost.load_local()
	_check(int(lost.data.pearls) == 11, "safe writes: no save but a backup loads the backup")
	for path in sm.local_files():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	for n in [sm, back, lost]:
		n.free()


## Version 55 (#636): the catch log's rolled days and count, empty in a new save.
func _catch_log_v55() -> void:
	var fresh := SaveManagerScript.default_data()
	_check(SaveManagerScript.VERSION >= 55, "the catch log's totals (55)")
	_check(typeof(fresh.get("catch_days")) == TYPE_DICTIONARY and (fresh.catch_days as Dictionary).is_empty() and int(fresh.get("catches_rolled", -1)) == 0, "a new save has rolled nothing")


## A file over the import limit is turned away before it's read (#636).
func _import_size_first() -> void:
	var path := "user://test_import_too_big.json"
	var file := FileAccess.open(path, FileAccess.WRITE)
	var bytes := PackedByteArray()
	bytes.resize(SaveManagerScript.MAX_IMPORT_BYTES + 1)
	file.store_buffer(bytes)
	file.close()
	var sm: Node = SaveManagerScript.new()
	sm.data = SaveManagerScript.default_data()
	sm.data.pearls = 31
	var said: Array[String] = []
	sm.message.connect(func(text: String) -> void: said.append(text))
	sm._on_import_path_chosen(true, PackedStringArray([ProjectSettings.globalize_path(path)]), 0)
	_check(said.size() == 1 and said[0].contains("too big"), "import: a file over the limit is turned away (%s)" % ", ".join(said))
	_check(int(sm.data.pearls) == 31, "import: and the game in play is left alone")
	sm._on_web_file_text(["", true])
	_check(said.size() == 2 and said[1].contains("too big"), "import: so is one the browser found too big")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	sm.free()


## Before 1.0, an older version's save doesn't load (issue #514; Deovandski:
## "Anyone that has an older version has to start a fresh game"). An import
## says why; the game's own save is kept aside and a new game starts.
func _older_saves(other: Node) -> void:
	other.data.pearls = 7
	var v52: Dictionary = other.apply_json('{"format": "sinoi-save", "version": %d, "pearls": 9}' % (SaveManagerScript.VERSION - 1))
	_check(not v52.ok and v52.get("older", false), "the version before this one is refused")
	_check(str(v52.message).contains("older"), "and the message says it's from an older version")
	_check(int(other.data.pearls) == 7, "the game in play is left alone")
	_check(not other.apply_json('{"format": "sinoi-save", "version": 1, "pearls": 5}').ok, "so is the first version")
	var file := FileAccess.open("user://test_older_save.json", FileAccess.WRITE)
	file.store_string('{"format": "sinoi-save", "version": %d, "pearls": 444}' % (SaveManagerScript.VERSION - 1))
	file.close()
	var starting: Node = SaveManagerScript.new()
	starting.save_path = "user://test_older_save.json"
	starting.load_local()
	_check(int(starting.data.pearls) == Trip.start_pearls() and not bool(starting.data.play.intro_seen), "an older local save: a new game, from the intro")
	_check(starting.older_dropped, "and the home screen will say so")
	_check(FileAccess.get_file_as_string(starting.older_path()).contains('"pearls": 444'), "the older save is kept as %s" % starting.older_path())
	_check(not FileAccess.file_exists(starting.unreadable_path()), "not as an unreadable one")
	for path in [starting.save_path, starting.older_path()]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	starting.free()
	_check(SaveManagerScript.VERSION >= 53, "the reset version (53)")


func _check(condition: bool, label: String) -> void:
	if condition:
		print("  ok   ", label)
	else:
		_failures += 1
		printerr("  FAIL ", label)
