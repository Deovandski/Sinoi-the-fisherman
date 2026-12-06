extends SceneTree
## The fish pop-up (issue #290): tapping a fish chip opens it, Sinoi says a
## line that fits, every chip row naming the fish adds its line, uncaught
## fish stay "???" with no price, and a hold still explains the row.
##   godot --headless --path game -s res://tests/test_fish_popup.gd

var _failures := 0


func _initialize() -> void:
	await process_frame
	# Sinoi has a line for every fish moment.
	for moment in ["fish_more", "fish_fewer", "fish_none", "fish_unknown"]:
		_check(FishPopup.mumble(moment) != "", "Sinoi has a line for %s" % moment)
	_check(FishPopup.mumble("no_such_moment") == "", "no line for an unknown moment")
	_check(FishPopup.moment_for(false, 1) == "fish_unknown", "an uncaught fish: he hasn't seen it")
	_check(FishPopup.moment_for(true, 1) == "fish_more" and FishPopup.moment_for(true, -1) == "fish_fewer" and FishPopup.moment_for(true, 0) == "fish_none", "a known fish: what the row does")

	var save := {
		"location": "Sanbi",
		"journal": {"sanbi": {"caught": 2}},
		"play": {"day": 11, "progress": {"level": 1, "xp": 0, "points": 0, "skills": {"sense": 0}}},
	}
	var screen := Control.new()
	screen.size = Vector2(201, 448)
	root.add_child(screen)
	var box := VBoxContainer.new()
	screen.add_child(box)
	var winter := Seasons.changes("winter")
	var weather := {"more": ["sanbi"], "fewer": [], "none": ["fihi"], "fight": 1}
	var w_row := FishChips.new(Weather.icon("cloudy"), weather, save, "Cloudy today", "sentence")
	box.add_child(w_row)
	var s_row := FishChips.new(Seasons.icon("winter"), winter, save, "Winter", "sentence")
	box.add_child(s_row)
	await process_frame

	# Tapping a chip opens the pop-up; a quick press and release is a tap.
	var chip := _chip(w_row, 1)
	_tap(chip)
	await process_frame
	var popup := _popup(screen)
	_check(popup != null and popup.fish_id == "sanbi", "a tap on the Sanbi chip opens its pop-up")
	if popup != null:
		_check(popup.said != "", "Sinoi says something")
		_check(popup.is_in_group("closes_on_back"), "Back closes it")
		var texts := _texts(popup)
		_check(texts.has(FishCatalog.display_name(FishCatalog.entry("sanbi"))), "a caught fish shows its name")
		var reasons := 0
		for t in texts:
			if t.ends_with(": more bite") or t.ends_with(": fewer bite") or t.ends_with(": none bite"):
				reasons += 1
		var expected := 1 + (1 if s_row.mark_of("sanbi") != null else 0)
		_check(reasons == expected, "every row naming the fish adds a line (%d of %d)" % [reasons, expected])
		_check(_has_button(popup, "Journal"), "the Journal button shows")
		_check(_has_prefix(texts, "Sells here today:"), "today's price shows at a market")
		popup.close()
		await process_frame

	# Today's price counts his Bartering, as the market does (issue #309).
	var barter := save.duplicate(true)
	barter.play.progress.skills["barter"] = 3
	var plain_price := Market.price({"fish": "sanbi", "value": 20}, "Sanbi", 11)
	var with_bonus := Market.price_today(barter, {"fish": "sanbi", "value": 20}, "Sanbi")
	_check(with_bonus == Market.price({"fish": "sanbi", "value": 20}, "Sanbi", 11, Skills.market_bonus(barter)), "price_today is the market's price with his bonus")
	_check(Skills.market_bonus(barter) <= 1.0 or with_bonus > plain_price, "and Bartering raises it (%d > %d)" % [with_bonus, plain_price])

	# An uncaught fish: "???", no price.
	var dark := FishChips.new(null, {"more": [], "fewer": [], "none": ["fihi"]}, save, "Storm", "")
	dark.journal = false
	box.add_child(dark)
	await process_frame
	var p2 := dark.open_fish("fihi", 0)
	await process_frame
	var texts2 := _texts(p2)
	_check(texts2.has("???"), "an uncaught fish stays ???")
	_check(not _has_prefix(texts2, "Sells here today:"), "and shows no price")
	_check(not _has_button(p2, "Journal"), "no Journal button where the screen says so")
	p2.close()
	await process_frame

	# A hold is not a tap: the row explains itself, no pop-up.
	var held := _chip(w_row, 1)
	held._gui_input(_press(true))
	held._down -= int(Explain.HOLD * 1000.0) + 50   # as if held that long
	held._gui_input(_press(false))
	await process_frame
	_check(_popup(screen) == null, "a long press doesn't open the pop-up")
	# Sliding off isn't a tap either.
	held._gui_input(_press(true))
	var move := InputEventMouseMotion.new()
	move.position = Vector2(20, 0)
	held._gui_input(move)
	held._gui_input(_press(false))
	await process_frame
	_check(_popup(screen) == null, "sliding a finger over a chip doesn't open it")
	# The hook explains the row.
	var hook: FishChips.Chip = null
	for c in w_row.get_children():
		if c is FishChips.Chip and c.fight:
			hook = c
	_check(hook != null, "a harder fight shows the hook")
	if hook != null:
		_tap(hook)
		await process_frame
		var explained := false
		for c in screen.get_children() + root.get_children():
			if c is ExplainDialog:
				explained = true
				c.close()
		_check(explained, "a tap on the hook explains the row")
	screen.queue_free()
	await process_frame

	if _failures == 0:
		print("All fish pop-up tests passed.")
	quit(1 if _failures > 0 else 0)


func _chip(row: FishChips, nth: int) -> FishChips.Chip:
	var n := 0
	for c in row.get_children():
		if c is FishChips.Chip and not c.fight:
			n += 1
			if n == nth:
				return c
	return null


func _press(down: bool) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = Vector2(4, 4)
	return e


func _tap(chip: Control) -> void:
	chip._gui_input(_press(true))
	chip._gui_input(_press(false))


func _popup(screen: Node) -> FishPopup:
	for c in screen.get_children() + root.get_children():
		if c is FishPopup and not c.is_queued_for_deletion():
			return c
	return null


func _texts(n: Node) -> Array:
	var out := []
	if n is Label:
		out.append(n.text)
	elif n is RichTextLabel:   # money in words (MoneyText, issue #346)
		out.append((n as RichTextLabel).get_parsed_text())
	for c in n.get_children():
		out.append_array(_texts(c))
	return out


func _has_prefix(texts: Array, prefix: String) -> bool:
	for t in texts:
		if str(t).begins_with(prefix):
			return true
	return false


func _has_button(n: Node, text: String) -> bool:
	if n is Button and n.text == text:
		return true
	for c in n.get_children():
		if _has_button(c, text):
			return true
	return false


func _check(ok: bool, label: String) -> void:
	if not ok:
		_failures += 1
		print("  FAIL ", label)
