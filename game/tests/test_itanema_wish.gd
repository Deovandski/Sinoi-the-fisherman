extends SceneTree
## Itanema wants a toy (issue #962): every few days a wish becomes a quest;
## its toy is cheap at the farthest store that has it and dear at the
## nearest; in time it makes her happier, missed it makes her sad; the same
## wish in every game (#636).
##   godot --headless --path game -s res://tests/test_itanema_wish.gd

const SaveManagerScript := preload("res://scripts/autoload/save_manager.gd")
var _failures := 0


func _initialize() -> void:
	await process_frame
	_test_wishes()
	_test_prices()
	_test_quest_done()
	_test_quest_missed()
	_test_in_person()
	_test_letter_waits()
	print("ITANEMA WISH: %s (%d failures)" % ["OK" if _failures == 0 else "FAILED", _failures])
	quit(1 if _failures > 0 else 0)


func _save(day: int) -> Dictionary:
	var save: Dictionary = SaveManagerScript.new().default_data()
	save.play = Trip.new_play()
	save.play.day = day
	save.pearls = 5000
	save.location = "Sanbi"
	return save


func _test_wishes() -> void:
	var r := ItanemaWish.rules()
	_check(ItanemaWish.at(int(r.first) - 1).is_empty(), "no wish before day %d" % int(r.first))
	var w := ItanemaWish.at(int(r.first))
	_check(not w.is_empty() and not ItanemaCare.gift(str(w.gift)).is_empty(), "a wish for a known toy on day %d" % int(r.first))
	_check(str(w.cheap) != str(w.dear), "a cheap store and a dear one: %s, %s" % [w.cheap, w.dear])
	_check(ItanemaWish._away(str(w.cheap)) >= ItanemaWish._away(str(w.dear)), "the cheap one is the farther")
	_check(ItanemaWish.at(int(w.end) + 1).is_empty(), "it ends after %d days" % int(r.lasts))
	_check(JSON.stringify(ItanemaWish.at(int(r.first) + int(r.every))) != JSON.stringify(w), "a new wish next time")
	_check(JSON.stringify(ItanemaWish.of(3)) == JSON.stringify(ItanemaWish.of(3)), "the same wish in every game")
	var gifts := {}
	for i in 20:
		gifts[str(ItanemaWish.of(i).gift)] = true
	_check(gifts.size() > 3, "different toys over time (%d)" % gifts.size())


func _test_prices() -> void:
	var day := int(ItanemaWish.rules().first)
	var save := _save(day)
	var w := ItanemaWish.at(day)
	var base := int(ItanemaCare.gift(str(w.gift)).pearls)
	_check(ItanemaWish.price(save, str(w.gift), str(w.cheap)) < base, "cheaper far away")
	_check(ItanemaWish.price(save, str(w.gift), str(w.dear)) > base, "dearer close by")
	var other := _save(int(w.end) + 1)
	_check(ItanemaWish.price(other, str(w.gift), str(w.cheap)) == base, "the usual price when there's no wish for it")
	var before := int(save.pearls)
	_check(ItanemaCare.send(save, str(w.gift), str(w.cheap)) >= 0, "sent from the cheap store")
	_check(before - int(save.pearls) == ItanemaWish.price(save, str(w.gift), str(w.cheap)) + Winga.price(), "paid the cheap price, and a pearl for the Winga")


func _test_quest_done() -> void:
	# A wish whose toy can reach her by Winga in 4 days (some are sold only far
	# away, Blood's doll: those he brings home himself).
	var day := int(ItanemaWish.rules().first)
	for k in 30:
		var at := int(ItanemaWish.rules().first) + k * int(ItanemaWish.rules().every)
		var wk := ItanemaWish.at(at)
		if ItanemaCare.gifts_at("Sanbi").any(func(g): return str(g.id) == str(wk.gift)) or Winga.days(str(wk.dear), "Sanbi") <= 4:
			day = at
			break
	var save := _save(day)
	ItanemaWish.morning(save)
	var qs := Quests.list(save).filter(func(q): return str(q.kind) == ItanemaWish.KIND)
	_check(qs.size() == 1 and bool(qs[0].tracked) and bool(qs[0].news), "the wish is a tracked quest with news")
	ItanemaWish.morning(save)
	_check(Quests.list(save).filter(func(q): return str(q.kind) == ItanemaWish.KIND).size() == 1, "only once")
	var v := Quests.view(save, qs[0])
	_check(str(v.title) != "" and str(v.text) != "", "the Journal shows it: " + str(v.title))
	var w := ItanemaWish.at(day)
	var before := ItanemaCare.happy(save)
	ItanemaCare.send(save, str(w.gift), "Sanbi") if ItanemaCare.gifts_at("Sanbi").any(func(g): return str(g.id) == str(w.gift)) else ItanemaCare.send(save, str(w.gift), str(w.dear))
	save.play.day = day + 4
	ItanemaCare.morning(save)
	_check(str(qs[0].state) == Quests.DONE, "the toy reached her in time: done")
	_check(ItanemaCare.happy(save) > before, "she's happier")


func _test_quest_missed() -> void:
	var day := int(ItanemaWish.rules().first)
	var save := _save(day)
	ItanemaWish.morning(save)
	var q: Dictionary = Quests.list(save).filter(func(x): return str(x.kind) == ItanemaWish.KIND)[0]
	ItanemaCare.state(save).happy = 80
	save.play.day = int(q.until) + 1
	ItanemaWish.morning(save)
	_check(str(q.state) == Quests.FAILED, "missed: failed")
	_check(ItanemaCare.happy(save) == 80 - int(ItanemaWish.rules().sad), "and she's sad")


func _test_in_person() -> void:
	var day := int(ItanemaWish.rules().first)
	var save := _save(day)
	var w := ItanemaWish.at(day)
	ItanemaWish.morning(save)
	save.location = str(w.cheap)
	var bag := Bags.backpack(save.play)
	var r := ItanemaCare.carry(save, bag, str(w.gift))
	_check(bool(r.ok), "carried from the cheap store")
	save.location = "Sanbi"
	ItanemaCare.give(save, bag, str(w.gift))
	var q: Dictionary = Quests.list(save).filter(func(x): return str(x.kind) == ItanemaWish.KIND)[0]
	_check(str(q.state) == Quests.DONE, "given at home: done")


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: ", what)


## She writes by Winga: with no embassy where he is, her letter waits (#1148).
func _test_letter_waits() -> void:
	var day := int(ItanemaWish.rules().first)
	var save := _save(day)
	save.location = "Minala"
	ItanemaWish.morning(save)
	var wishes := func() -> int: return Quests.list(save).filter(func(q): return str(q.kind) == ItanemaWish.KIND).size()
	_check(wishes.call() == 0 and LettersToSinoi.waiting(save) == 1, "in Minala he doesn't know: the letter waits")
	save.location = "Deltacross"
	_check(LettersToSinoi.pick_up(save) and wishes.call() == 1 and LettersToSinoi.waiting(save) == 0, "in Deltacross he reads it")
	_check(not LettersToSinoi.pick_up(save), "once")
	# Never read, it still makes her sad the day after (#1176), once.
	var away := _save(day)
	away.location = "Minala"
	ItanemaWish.morning(away)
	var happy := int(ItanemaCare.state(away).happy)
	var last := int(ItanemaWish.at(day).end)
	for d in range(day + 1, last + 1):
		away.play.day = d
		ItanemaWish.morning(away)
	_check(int(ItanemaCare.state(away).happy) == happy, "not before its last day")
	for d in [last + 1, last + 2]:
		away.play.day = d
		ItanemaWish.morning(away)
	_check(int(ItanemaCare.state(away).happy) == happy - int(ItanemaWish.rules().sad), "the letter went unread: she's sad, once (%d from %d)" % [int(ItanemaCare.state(away).happy), happy])
	var missed := Quests.list(away).filter(func(q): return str(q.kind) == ItanemaWish.KIND)
	_check(missed.size() == 1 and str(missed[0].state) == Quests.FAILED and not bool(missed[0].tracked) and ItanemaWish.view(away, missed[0]).text.contains("embassy"), "the Journal says why")
	# The very toy she wished for, sent before he read of it.
	var lucky := _save(day)
	lucky.location = "Minala"
	ItanemaWish.morning(lucky)
	_check(ItanemaWish.got(lucky, str(ItanemaWish.at(day).gift)) > 0, "the right toy by luck makes her happier")
	lucky.play.day = last + 1
	var after := int(ItanemaCare.state(lucky).happy)
	ItanemaWish.morning(lucky)
	_check(int(ItanemaCare.state(lucky).happy) == after, "and nothing was missed")
	var pearls := int(save.pearls)
	var toy := str(ItanemaCare.gifts_at("Minala")[0].id)
	_check(ItanemaCare.send(save, toy, "Minala") == -1 and int(save.pearls) == pearls, "no gift is sent from Minala, and nothing is paid")
