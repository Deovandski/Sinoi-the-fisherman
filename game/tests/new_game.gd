extends Node
## A new game starts with the starting pearls (issue #135): with no save, with
## an unreadable save, with an older version's save (issue #514, before 1.0),
## and when the intro is reached before Play (Debug › Intro). Run with the autoloads on:
##   godot --headless --path game res://tests/new_game.tscn
## and look for NEW GAME OK.

var _failures := 0


func _ready() -> void:
	await get_tree().process_frame
	var save := get_node("/root/SaveManager")
	save.save_path = "user://new_game_test.json"
	var start := Trip.start_pearls()
	_check(start == 25, "a new game starts with 25 pearls")
	# No save (and no backup of one, #636).
	for p in save.local_files():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	save.load_local()
	_check(int(save.data.pearls) == start, "no save: %d pearls" % int(save.data.pearls))
	# An unreadable save.
	var f := FileAccess.open(save.save_path, FileAccess.WRITE)
	f.store_string("{not json")
	f.close()
	save.data.pearls = 999
	save.load_local()
	_check(int(save.data.pearls) == start, "an unreadable save: a new game with %d pearls" % int(save.data.pearls))
	# An older version's save (issue #514): a new game, and the home screen
	# says so once.
	f = FileAccess.open(save.save_path, FileAccess.WRITE)
	f.store_string('{"format": "sinoi-save", "version": %d, "pearls": 999, "play": {"intro_seen": true}}' % (save.VERSION - 1))
	f.close()
	save.older_dropped = false
	save.load_local()
	_check(int(save.data.pearls) == start and not bool(save.data.play.intro_seen), "an older save: a new game from the intro, %d pearls" % int(save.data.pearls))
	_check(save.older_dropped, "the home screen will say why")
	var home: Node = load("res://scenes/main.tscn").instantiate()
	get_tree().root.add_child(home)
	for i in 3:
		await get_tree().process_frame
	_check(not save.older_dropped and home.get_children().any(func(c): return c is CatchDialog and c.visible), "it says so, once")
	home.queue_free()
	await get_tree().process_frame
	# Pearls added before Play (a debug test screen), then Debug › Intro.
	save.data.pearls = 750
	save.data.play.intro_seen = false
	await _finish_intro()
	_check(int(save.data.pearls) == start and bool(save.data.play.intro_seen), "the intro reached before Play starts a new game: %d pearls" % int(save.data.pearls))
	# An ongoing game isn't reset by watching the intro again.
	save.data.pearls = 640
	await _finish_intro()
	_check(int(save.data.pearls) == 640, "watching the intro again keeps the purse")
	await _import_asks(save)
	for p in save.local_files():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	if _failures == 0:
		print("NEW GAME OK")
	get_tree().quit(1 if _failures > 0 else 0)


## Importing over a game in progress asks first, as the resets do; with no game
## started there's nothing to lose, so it goes straight on.
func _import_asks(save: Node) -> void:
	var host := Control.new()
	get_tree().root.add_child(host)
	get_tree().current_scene = host
	var panel := SettingsPanel.show_for(host)
	var went := [0]
	save.data.play.intro_seen = true
	panel.ask_replace("Import save", func(): went[0] += 1)
	await get_tree().process_frame
	var asks := host.get_children().filter(func(c): return c is ConfirmPanel)
	_check(went[0] == 0 and asks.size() == 1, "importing over a game in progress asks first")
	for b in asks[0].find_children("*", "Button", true, false):
		if b.text == "Import save":
			b.pressed.emit()
	_check(went[0] == 1, "and goes on when he says so")
	save.data.play.intro_seen = false
	panel.ask_replace("Import save", func(): went[0] += 1)
	_check(went[0] == 2, "with no game started it doesn't ask")
	host.queue_free()
	await get_tree().process_frame


## Opens the intro as the current scene and finishes it (it then moves on to
## the map, which replaces it, not this test).
func _finish_intro() -> void:
	var intro: Node = load("res://scenes/intro.tscn").instantiate()
	get_tree().root.add_child(intro)
	get_tree().current_scene = intro
	await get_tree().process_frame
	intro.call("finish")
	for i in 3:
		await get_tree().process_frame


func _check(ok: bool, label: String) -> void:
	if not ok:
		_failures += 1
		print("  FAIL ", label)
