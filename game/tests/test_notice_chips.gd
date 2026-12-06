extends SceneTree
## Notice chips (issue #305): a row of tiles under a group icon; a tap or a
## hold says the sentence a tile stands for, or does its own tap; numbers
## widen a tile; a row with nothing in it isn't shown.
##   godot --headless --path game -s res://tests/test_notice_chips.gd

var _failures := 0


func _initialize() -> void:
	await process_frame
	var screen := Control.new()
	screen.size = Vector2(201, 448)
	root.add_child(screen)

	var empty := NoticeChips.new(HudIcons.icon("pin"))
	_check(not empty.has_chips(), "a row with only its group icon has no chips")
	empty.free()

	var row := NoticeChips.new(HudIcons.icon("pin"))
	screen.add_child(row)
	var hash := row.chip(HudIcons.icon("market"), {"mark": "up", "tone": "gold"}, {"title": "Market", "text": "Its market buys Hash fish, and pays extra."})
	var owed := row.chip(HudIcons.icon("shark"), {"text": "120", "tone": "red"}, {"title": "Loan shark", "money": ["Owe this region's shark %s", [120]]})
	var tapped := [0]
	var roundie := row.chip(HudIcons.icon("roundie"), {"tone": "gold"}, {"title": "A White Roundie is on the shore!"}, func(): tapped[0] += 1)
	var stat := row.stat(HudIcons.icon("circle"), "12", Color.WHITE, {"title": "The way there", "text": "12 circles"})
	_check(row.has_chips(), "chips make the row worth showing")
	_check(owed.custom_minimum_size.x > hash.custom_minimum_size.x, "a number widens its tile")
	_check(NoticeChips.text_width("120") == 11, "three 3 px glyphs with gaps")
	await process_frame

	# A tap says the sentence.
	NoticeChips.tap(hash)
	await process_frame
	var dialog := _dialog()
	_check(dialog != null and str(dialog.info.get("text", "")).begins_with("Its market buys Hash fish"), "a tap opens the tile's sentence")
	if dialog != null:
		_check(dialog.info.get("icon") != null, "with the tile's icon")
		dialog.close()
		await process_frame
	# A money line shows in the dialog.
	NoticeChips.tap(owed)
	await process_frame
	dialog = _dialog()
	_check(dialog != null and dialog.info.has("money"), "a call-out says what's owed, with balls")
	if dialog != null:
		dialog.close()
		await process_frame
	# Its own tap replaces the sentence (the White Roundie opens its screen).
	NoticeChips.tap(roundie)
	await process_frame
	_check(tapped[0] == 1 and _dialog() == null, "a tile with its own tap does that instead")
	# A long press is the hold's, not a tap.
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	roundie.gui_input.emit(down)
	roundie.set_meta("down_ms", int(roundie.get_meta("down_ms")) - int(Explain.HOLD * 1000.0) - 50)
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	roundie.gui_input.emit(up)
	await process_frame
	_check(tapped[0] == 1, "a long press isn't a tap")
	# A stat's number can change (the nights follow the way picked).
	NoticeChips.set_stat(stat, "18", Color("ffd166"))
	var shown := ""
	for c in stat.get_children():
		if c is Label:
			shown = c.text
	_check(shown == "18", "a stat's number follows the way")
	NoticeChips.tap(stat)
	await process_frame
	dialog = _dialog()
	_check(dialog != null and str(dialog.info.get("title", "")) == "The way there", "a stat explains itself too")
	if dialog != null:
		dialog.close()
	# Every new icon draws.
	for name in ["pin", "face", "eye", "danger", "roundie", "circle", "road", "buff", "pennant"]:
		var tex := HudIcons.icon(name)
		_check(tex != null and tex.get_width() == 9, "the %s icon is 9 px" % name)
	screen.queue_free()
	await process_frame
	if _failures == 0:
		print("All notice chip tests passed.")
	quit(1 if _failures > 0 else 0)


func _dialog() -> ExplainDialog:
	for c in root.get_children():
		if c is ExplainDialog and not c.is_queued_for_deletion():
			return c
	return null


func _check(ok: bool, label: String) -> void:
	if not ok:
		_failures += 1
		print("  FAIL ", label)
