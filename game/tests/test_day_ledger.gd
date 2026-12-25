extends SceneTree
## The day in review (issue #937): the purse counted into the day's balls in
## and out, the day closed at dawn, the card due only after a sleep, the
## best fish, tomorrow's pointers, and "Don't show again". And the end of trip
## card: a fishing trip with days at sea, the road, straight to bed.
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
	_test_trip_at_sea()
	_test_trip_one_day()
	_test_trip_road()
	_test_trip_to_bed()
	await _test_trip_cards()
	print("DAY LEDGER: %s (%d failures)" % ["OK" if _failures == 0 else "FAILED", _failures])
	quit(1 if _failures > 0 else 0)


func _save() -> Dictionary:
	var save: Dictionary = SaveManagerScript.default_data()
	save.pearls = 100
	DayLedger.forget()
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
	# A first step already done stays tracked (#855), but it isn't tomorrow's.
	var fresh := _save()
	Quests.refresh(fresh)
	var steps := DayLedger.tomorrow(fresh, 2).size()
	for q in Quests.tracked(fresh):
		q.state = Quests.DONE
		break
	_check(steps > 0 and DayLedger.tomorrow(fresh, 2).size() == steps - 1, "a done first step isn't listed for tomorrow")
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


## Days at sea on the way out, then two fish (Deovandski: the end of day card
## "is not taking into account the end of the trip").
func _test_trip_at_sea() -> void:
	var save := _save()
	save.location = "Triangle"
	var day := int(save.play.day)
	var spot: Dictionary = Travel.fishing("Triangle").filter(func(f): return str(f.kind) == "ocean")[0].duplicate()
	for z in Waters.zones("Triangle"):
		if int(z.steps) > 0:
			spot["water"] = str(z.water)
	var nights := Trip.days_for("Triangle", spot)
	_check(nights > 0, "a zone days out")
	var cost := Trip.fee_for("Triangle", spot)
	var r := Trip.start(save, "Triangle", spot)
	_check(bool(r.ok), "he sets out (%s)" % str(r))
	_check(int(save.play.day) == day + nights and not DayLedger.due(), "nights on deck leave no day in review to show after the trip")
	var today := int(save.play.day)
	CatchLog.add(save, {"fish": "sanbi", "quality": 1, "size_cm": 30.0, "day": today})
	CatchLog.add(save, {"fish": "sanbi", "quality": 0, "size_cm": 31.0, "day": today})
	CatchLog.add(save, {"fish": "magatum", "quality": 2, "size_cm": 20.0, "day": today})
	Trip.end(save)
	var due := DayLedger.take_due()
	_check(due.size() == 1 and bool(due[0].trip), "back on the map: the end of trip card, alone (%s)" % str(due))
	if due.size() == 1:
		var t: Dictionary = due[0].review
		_check(int(t.fish) == 3 and str(t.best.fish) == "magatum", "it counts the trip's fish and the best (%s)" % str(t))
		_check(str(t.kinds) == str([["sanbi", 2], ["magatum", 1]]), "each kind, the most caught first (%s)" % str(t.kinds))
		_check(int(t.nights) == nights and int(t.day) == day, "its nights at sea, from the day he set out")
		_check(int(t.out) >= cost, "the fee is in the balls out (%d of %d)" % [int(t.out), cost])
	_check(not DayLedger.due() and not DayLedger.state(save).has("trip"), "shown once, and the trip is over in the save")


func _test_trip_one_day() -> void:
	var save := _save()
	CatchLog.add(save, {"fish": "karkoi", "quality": 4, "size_cm": 90.0, "day": int(save.play.day)})   # before the trip
	Trip.start(save, "Sanbi", Travel.fishing("Sanbi")[0])
	Trip.end(save)
	_check(not DayLedger.due(), "straight back with nothing done: no card")
	Trip.start(save, "Sanbi", Travel.fishing("Sanbi")[0])
	TimeKeeper.play(save, 10.0)
	Trip.end(save)
	var due := DayLedger.take_due()
	_check(due.size() == 1 and int(due[0].review.fish) == 0 and int(due[0].review.out) == Trip.fee(), "he fished and caught nothing: the card says so, without the fish from before (%s)" % str(due))
	DayLedger.set_trip_wanted(save, false)
	Trip.start(save, "Sanbi", Travel.fishing("Sanbi")[0])
	TimeKeeper.play(save, 10.0)
	Trip.end(save)
	_check(not DayLedger.due() and DayLedger.wanted(save), "Don't show again: no end of trip card, and the day in review stays on")


func _test_trip_road() -> void:
	var save := _save()
	save.pearls = 500
	var to := str(Travel.routes().filter(func(r): return str(r.from) == "Sanbi")[0].to)
	var r := Travel.go(save, to)
	_check(bool(r.ok), "he sets off to %s" % to)
	RoadNights.sleep(save, Inn.CAMPFIRE, 0)
	RoadNights.sleep(save, "pearl", 3)
	_check(not DayLedger.due(), "a night on the road leaves no day in review to show on arrival")
	DayLedger.end_trip(save)
	var due := DayLedger.take_due()
	_check(due.size() == 1 and str(due[0].review.kind) == "road" and int(due[0].review.nights) == 2, "arriving: one card for the whole road (%s)" % str(due))
	if due.size() == 1:
		_check(int(due[0].review.out) >= int(r.trip.get("price", 0)) + 3 and str(due[0].review.to) == to, "the fare and the inn are in it")
		_check(TripReviewCard.where(due[0].review).contains("From Sanbi to"), "it says where from and to")


func _test_trip_to_bed() -> void:
	var save := _save()
	Trip.start(save, "Sanbi", Travel.fishing("Sanbi")[0])
	TimeKeeper.play(save, 10.0)
	Trip.end(save)
	Trip.sleep(save)
	var due := DayLedger.take_due()
	_check(due.size() == 1 and not bool(due[0].trip), "straight to bed after a day's trip: only the day in review")
	Trip.start(save, "Sanbi", Travel.fishing("Sanbi")[0])
	TimeKeeper.wait_until(save, "dawn")   # through sunrise
	Trip.end(save)
	Trip.sleep(save)
	due = DayLedger.take_due()
	_check(due.size() == 2 and bool(due[0].trip) and not bool(due[1].trip), "after a longer trip: its card, then the day in review")
	Trip.start(save, "Sanbi", Travel.fishing("Sanbi")[0])
	TimeKeeper.play(save, 10.0)
	Trip.end(save)
	Trip.begin_game(save)
	_check(not DayLedger.due(), "a new game shows no card from the last one")


## Both cards, one after the other, then the map or the bed goes on.
func _test_trip_cards() -> void:
	var save := _save()
	var screen := Control.new()
	screen.size = Vector2(201, 426)
	root.add_child(screen)
	DayLedger.trip_pending = {"kind": "fishing", "place": "Sanbi", "to": "Sanbi", "day": 3, "until": 5, "nights": 2, "fish": 3,
		"best": {"fish": "magatum", "quality": 2, "size_cm": 20.0}, "kinds": [["sanbi", 2], ["magatum", 1]], "in": 0, "out": 7, "debt_was": 0, "debt": 0}
	DayLedger.pending = DayLedger.review(save)
	var went_on := [0]
	DayReviewCard.show_due(screen, save, func(): went_on[0] += 1)
	await process_frame
	var cards := root.find_children("*", "Control", true, false).filter(func(c): return c is DayReviewCard)
	_check(cards.size() == 1 and cards[0] is TripReviewCard, "the end of trip card first")
	var texts := []
	for l in cards[0].find_children("*", "Label", true, false):
		texts.append((l as Label).text)
	var all := " / ".join(texts)
	for want in ["End of trip", "Fishing at Sanbi", "2 nights away", "3 fish caught", "Best: Magatum", "2 × Sanbi"]:
		_check(all.contains(want), "it says %s: %s" % [want, all])
	_check(not all.contains("Tomorrow"), "and nothing about tomorrow")
	cards[0].close()
	for i in 3:
		await process_frame
	cards = root.find_children("*", "Control", true, false).filter(func(c): return c is DayReviewCard)
	_check(cards.size() == 1 and not cards[0] is TripReviewCard and went_on[0] == 0, "then the day in review")
	if cards.size() == 1:
		cards[0].close()
	for i in 3:
		await process_frame
	_check(went_on[0] == 1, "then the screen goes on")
	screen.queue_free()
	await process_frame


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: ", what)
