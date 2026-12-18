extends SceneTree
## The day in review (issue #937): the purse counted into the day's balls in
## and out, the day closed at dawn, the card due only after a sleep, the
## best fish, tomorrow's pointers, and "Don't show again".
##   godot --headless --path game -s res://tests/test_day_ledger.gd

const SaveManagerScript := preload("res://scripts/autoload/save_manager.gd")

var _failures := 0


func _initialize() -> void:
	await process_frame
	_test_counting()
	_test_dawn_and_sleep()
	_test_best_fish()
	_test_tomorrow()
	await _test_card()
	print("DAY LEDGER: %s (%d failures)" % ["OK" if _failures == 0 else "FAILED", _failures])
	quit(1 if _failures > 0 else 0)


func _save() -> Dictionary:
	var save: Dictionary = SaveManagerScript.default_data()
	save.pearls = 100
	DayLedger.pending = {}
	DayLedger.last = {}
	return save


func _test_counting() -> void:
	var save := _save()
	DayLedger.count(save)
	var s := DayLedger.state(save)
	_check(int(s.in) == 0 and int(s.out) == 0 and int(s.last) == 100, "a fresh count starts from the purse, nothing in or out")
	save.pearls = 160   # a sale
	DayLedger.count(save)
	save.pearls = 130   # a meal
	DayLedger.count(save)
	save.pearls = 150   # another sale
	DayLedger.count(save)
	_check(int(s.in) == 80 and int(s.out) == 30, "in 80, out 30 (got %d, %d)" % [int(s.in), int(s.out)])
	_check(DayLedger.wanted(save), "the card is on by default")
	_check(bool(save.settings.get("day_review", false)), "a new save has the setting on")


func _test_dawn_and_sleep() -> void:
	var save := _save()
	DayLedger.count(save)
	save.pearls = 140
	var day := int(save.play.day)
	Trip.dawn(save)   # fishing through sunrise: a new day, no card
	_check(int(DayLedger.last.get("day", 0)) == day and int(DayLedger.last.get("in", 0)) == 40, "dawn closes the day before it (in 40)")
	_check(DayLedger.pending.is_empty(), "no card without a sleep")
	_check(int(DayLedger.state(save).in) == 0, "the new day's money starts over")
	save.pearls = 120
	Trip.sleep(save)
	_check(not DayLedger.pending.is_empty() and int(DayLedger.pending.day) == day + 1, "a sleep leaves the card for the day just ended")
	_check(int(DayLedger.pending.get("out", 0)) == 20, "its balls out: 20")
	var card := DayLedger.take()
	_check(not card.is_empty() and DayLedger.pending.is_empty(), "the card is taken once")
	DayLedger.set_wanted(save, false)
	Trip.sleep(save)
	_check(DayLedger.pending.is_empty(), "Don't show again: no card")


func _test_best_fish() -> void:
	var save := _save()
	var day := int(save.play.day)
	CatchLog.add(save, {"fish": "sanbi", "quality": 1, "size_cm": 30.0, "day": day})
	CatchLog.add(save, {"fish": "magatum", "quality": 2, "size_cm": 20.0, "day": day})
	CatchLog.add(save, {"fish": "fihi", "quality": 2, "size_cm": 25.0, "day": day})
	CatchLog.add(save, {"fish": "karkoi", "quality": 4, "size_cm": 90.0, "day": day - 1})
	var r := DayLedger.review(save)
	_check(int(r.fish) == 3, "only today's fish count (got %d)" % int(r.fish))
	_check(str(r.best.get("fish", "")) == "fihi", "the best is the highest quality, then the biggest (got %s)" % r.best.get("fish", ""))


func _test_tomorrow() -> void:
	var save := _save()
	var day := int(save.play.day)
	_check(DayLedger.tomorrow(save, day + 1).is_empty(), "a new game: nothing on the books")
	# A tracked quest, a line ready tomorrow, word of a legend ending, a loan due.
	Quests.add_rumour(save, "magatum", "Sanbi", day + 1)
	Lines.state(save)["Sanbi|sanbi_docks"] = {"set": day}
	Loans.loans(save).sharks["sanbi"] = {"owed": 100.0, "due_day": day + 1, "late": 0}
	var lines := DayLedger.tomorrow(save, day + 1)
	var text := " / ".join(lines)
	_check(text.contains("Quest:"), "a tracked quest is listed: " + text)
	_check(text.contains("line is ready"), "a line ready tomorrow is listed")
	_check(text.contains("Last day of the word"), "word of a legend ending is listed")
	_check(text.contains("loan falls due"), "a loan falling due is listed")
	# A competition starting tomorrow.
	var c := Competitions.all()[0] as Dictionary
	var start := Competitions.next_start(c, day)
	var starts := " / ".join(DayLedger.tomorrow(save, start))
	_check(starts.contains("Starts tomorrow"), "a competition starting is listed: " + starts)
	var later := " / ".join(DayLedger.tomorrow(save, start + 1))
	_check(not later.contains(TranslationServer.translate(str(c.name))) or Competitions.length(c) == 1, "only on its first day")
	_check(int(DayLedger.review(save).debt) >= 100, "what he owes counts the shark's loan")


func _test_card() -> void:
	var save := _save()
	var screen := Control.new()
	screen.size = Vector2(201, 426)
	root.add_child(screen)
	var day := int(save.play.day)
	CatchLog.add(save, {"fish": "sanbi", "quality": 1, "size_cm": 30.0, "day": day})
	var r := DayLedger.review(save)
	r["in"] = 50
	r["tomorrow"] = ["Quest: something (1 of 3)"]
	var closed := [false]
	var card := DayReviewCard.show_for(screen, r, save)
	card.done.connect(func(): closed[0] = true)
	await process_frame
	var texts := []
	for l in card.find_children("*", "Label", true, false):
		texts.append((l as Label).text)
	var all := " / ".join(texts)
	_check(all.contains("1 fish caught") and all.contains("Best:"), "Today shows the fish and the best: " + all)
	_check(all.contains("Quest: something"), "Tomorrow shows its lines")
	_check(card.is_in_group("closes_on_back"), "Back closes it")
	var never: Button = null
	for b in card.find_children("*", "Button", true, false):
		if (b as Button).text == "Don't show again":
			never = b
	_check(never != null, "it has Don't show again")
	if never != null:
		never.pressed.emit()
		await process_frame
		_check(closed[0] and not DayLedger.wanted(save), "Don't show again turns it off and closes")
	screen.queue_free()
	await process_frame


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: ", what)
