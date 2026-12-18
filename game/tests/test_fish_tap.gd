extends SceneTree
## A tap on a fish picture opens the fish pop-up (issue #940): the calendar,
## the market's requests, the catch card. A drag isn't a tap, junk does
## nothing, a picture outside the chips has no mumble, and the catch card's
## has no Journal button.
##   godot --headless --path game -s res://tests/test_fish_tap.gd

var _failures := 0


func _initialize() -> void:
	await process_frame
	_test_species()
	await _test_tap()
	await _test_catch_card()
	await _test_explain_more()
	print("FISH TAP: %s (%d failures)" % ["OK" if _failures == 0 else "FAILED", _failures])
	quit(1 if _failures > 0 else 0)


func _test_species() -> void:
	_check(FishTap.species("sanbi") == "sanbi", "a fish is itself")
	_check(FishTap.species("sanbi_shiny") == "sanbi", "a shiny fish is its species")
	_check(FishTap.species("sanbi" + FishCatalog.YOUNG_SUFFIX) == "sanbi", "a young fish is its species")
	_check(FishTap.species("magatum" + FishCatalog.LEGEND_SUFFIX) == "magatum", "a legend is its species")
	var junk := str(Junk.items()[0].id)
	_check(FishTap.species(junk) == "", "junk isn't a fish")
	_check(FishTap.species("") == "" and FishTap.species("no_such_fish") == "", "nothing isn't a fish")
	var pic := TextureRect.new()
	FishTap.attach(pic, junk)
	_check(pic.mouse_filter != Control.MOUSE_FILTER_STOP and not pic.has_meta("pad_focus"), "a junk picture isn't made tappable")
	pic.free()


func _test_tap() -> void:
	var screen := Control.new()
	screen.size = Vector2(201, 448)
	root.add_child(screen)
	var pic := TextureRect.new()
	pic.texture = FishCatalog.art("sanbi", 16)
	pic.custom_minimum_size = Vector2(16, 16)
	screen.add_child(pic)
	FishTap.attach(pic, "sanbi_shiny")
	_check(pic.mouse_filter == Control.MOUSE_FILTER_STOP, "the picture takes a tap")
	_check(bool(pic.get_meta("pad_focus", false)), "a controller's A taps it")
	_check(str(pic.get_meta("fish_tap", "")) == "sanbi", "it opens its species")
	# A drag (scrolling a list) opens nothing.
	_press(pic, Vector2(4, 4), true)
	_press(pic, Vector2(4, 30), false)
	await process_frame
	_check(_popup(screen) == null, "a drag isn't a tap")
	# A tap (press and release in place) opens it.
	_press(pic, Vector2(4, 4), true)
	_press(pic, Vector2(5, 5), false)
	await process_frame
	var tapped := _popup(screen)
	_check(tapped != null and tapped.fish_id == "sanbi", "a tap opens its species' pop-up")
	if tapped != null:
		tapped.close()
	await process_frame
	# A tap does, with the save handed in.
	var save := {"location": "Sanbi", "journal": {"sanbi": {"caught": 2}}, "play": {"day": 11}}
	var popup := FishTap.open(pic, "sanbi", "Sanbi", true, save)
	await process_frame
	_check(popup != null and popup.fish_id == "sanbi", "open() shows the pop-up")
	if popup != null:
		_check(popup.said == "", "no mumble: it isn't about today's chips")
		_check(_has_button(popup, "Journal"), "the Journal button shows where leaving is fine")
		popup.close()
	await process_frame
	var p2 := FishTap.open(pic, "sanbi", "Sanbi", false, save)
	await process_frame
	_check(p2 != null and not _has_button(p2, "Journal"), "no Journal button where leaving would lose something")
	if p2 != null:
		p2.close()
	await process_frame
	screen.queue_free()
	await process_frame


func _test_catch_card() -> void:
	var dialog := CatchDialog.new()
	root.add_child(dialog)
	await process_frame
	dialog.open(FishCatalog.art("sanbi", 32), "Caught Sanbi!", ["Great, 42.0 cm"], ["Keep"])
	_check(dialog.fish_id == "", "a card opens with no fish until it's told")
	dialog.fish_id = "sanbi_shiny"
	_check(dialog.fish_id == "sanbi", "the catch card knows its fish")
	var junk := str(Junk.items()[0].id)
	dialog.open(FishCatalog.art(junk, 32), "Found", [], ["Keep"])
	dialog.fish_id = junk
	_check(dialog.fish_id == "", "junk on the card isn't tappable")
	dialog.queue_free()
	await process_frame


func _test_explain_more() -> void:
	var screen := Control.new()
	screen.size = Vector2(201, 448)
	root.add_child(screen)
	var hit := [false]
	var d := ExplainDialog.show_for(screen, {"title": "Sanbi", "more": ["More about this fish", func() -> void: hit[0] = true]})
	await process_frame
	var more: Button = null
	for b in d.find_children("*", "Button", true, false):
		if (b as Button).text == "More about this fish":
			more = b
	_check(more != null, "the explain box has the More button")
	if more != null:
		more.pressed.emit()
		await process_frame
		_check(hit[0], "it calls its action")
	screen.queue_free()
	await process_frame


func _press(c: Control, at: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = at
	c.gui_input.emit(e)


func _popup(screen: Node) -> FishPopup:
	for c in screen.get_children() + root.get_children():
		if c is FishPopup and not c.is_queued_for_deletion():
			return c
	return null


func _has_button(n: Node, text: String) -> bool:
	for b in n.find_children("*", "Button", true, false):
		if text in (b as Button).text:
			return true
	return false


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: ", what)
