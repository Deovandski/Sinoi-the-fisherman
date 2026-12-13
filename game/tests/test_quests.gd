extends SceneTree
## The Quests list (issue #723): the player's own goals and steps toward an
## achievement, pinned, finished, ignored; the stranger's blood contract as a
## quest that tells how it ended; the gold dot for news.

const SaveManagerScript := preload("res://scripts/autoload/save_manager.gd")

var _failures := 0


func _init() -> void:
	_test_goals()
	_test_order()
	_test_achievements()
	_test_contract_kept()
	_test_contract_broken()
	_test_news()
	_test_views()
	if _failures == 0:
		print("QUESTS OK")
	quit(1 if _failures > 0 else 0)


func _save() -> Dictionary:
	return SaveManagerScript.default_data()


func _test_goals() -> void:
	var save := _save()
	_check(Quests.list(save).is_empty(), "a new game has no quests")
	_check(Quests.add_goal(save, "   ") == 0, "an empty goal isn't added")
	var id := Quests.add_goal(save, "  Catch a Sanbi at night  ")
	var q := Quests.find(save, id)
	_check(str(q.text) == "Catch a Sanbi at night" and bool(q.pinned) and str(q.state) == Quests.OPEN and not bool(q.news), "the player's goal: trimmed, pinned, open, no news")
	Quests.pin(save, id, false)
	_check(not bool(Quests.find(save, id).pinned), "unpinned")
	Quests.finish(save, id)
	_check(str(Quests.find(save, id).state) == Quests.DONE, "the player says it's done")
	Quests.remove(save, id)
	_check(Quests.find(save, id).is_empty(), "ignored: gone from the list")
	_check(Quests.add_goal(save, "x".repeat(200)) > 0 and str(Quests.list(save)[-1].text).length() == 80, "a goal is kept to 80 letters")


func _test_order() -> void:
	var save := _save()
	var a := Quests.add_goal(save, "a")
	var b := Quests.add_goal(save, "b")
	var c := Quests.add_goal(save, "c")
	Quests.pin(save, b, false)
	Quests.finish(save, a)
	var order: Array = Quests.ordered(save).map(func(q): return int(q.id))
	_check(order == [c, b, a], "pinned first, then the rest, finished last (%s)" % str(order))


func _test_achievements() -> void:
	var save := _save()
	var open_before := Quests.achievements_open(save).size()
	var id := Quests.add_achievement(save, "first_bite")
	_check(Quests.add_achievement(save, "first_bite") == id, "the same achievement isn't added twice")
	_check(Quests.achievements_open(save).size() == open_before - 1, "the builder no longer offers it")
	_check(str(Quests.find(save, id).state) == Quests.OPEN, "open until it unlocks")
	Achievements.count(save, "fish_caught", 1)
	Quests.refresh(save)
	var q := Quests.find(save, id)
	_check(str(q.state) == Quests.DONE and bool(q.news), "done, with news, once the achievement unlocks")


func _contract(pays: bool) -> Dictionary:
	var save := _save()
	save.pearls = 100
	var rng := RandomNumberGenerator.new()
	# Find a seed whose roll pays (or doesn't), as Bank.lend rolls it.
	for s in 200:
		rng.seed = s
		var copy := save.duplicate(true)
		var r := Bank.lend(copy, rng)
		if int(r.amount) > 0 and bool((Bank.state(copy).lent as Array)[0].pays) == pays:
			return copy
	return {}


func _test_contract_kept() -> void:
	var save := _contract(true)
	_check(not save.is_empty(), "a contract that pays")
	var l: Dictionary = (Bank.state(save).lent as Array)[0]
	var q := Quests.find(save, int(l.quest))
	_check(str(q.kind) == "contract" and int(q.amount) == int(l.amount) and bool(q.news) and bool(q.pinned), "lending makes a pinned quest, with news (Deo: \"if the user accepts it becomes trackable there\")")
	save.play.day = int(l.due)
	Bank.overnight(save)
	q = Quests.find(save, int(l.quest))
	_check(int(q.get("back", 0)) == int(l.amount) * 3 and str(q.state) == Quests.OPEN, "kept: the quest says what to collect")
	Bank.collect_repaid(save)
	_check(str(Quests.find(save, int(l.quest)).state) == Quests.DONE, "collected: the quest is done")


func _test_contract_broken() -> void:
	var save := _contract(false)
	_check(not save.is_empty(), "a contract that doesn't pay")
	var l: Dictionary = (Bank.state(save).lent as Array)[0]
	Quests.seen(save)
	save.play.day = int(l.due)
	Bank.overnight(save)
	var q := Quests.find(save, int(l.quest))
	_check(str(q.state) == Quests.FAILED and bool(q.news), "broken: the quest says so, with news (Deo: \"notified on the quest, not on the embassy screen\")")


func _test_news() -> void:
	var save := _contract(true)
	_check(Quests.news_count(save) == 1, "a new contract is news")
	Quests.seen(save)
	_check(Quests.news_count(save) == 0, "seen: no more news")


func _test_views() -> void:
	var save := _contract(true)
	Quests.add_goal(save, "Visit every lake")
	Quests.add_achievement(save, "trophy_wall")
	var ok := true
	for q in Quests.list(save):
		var v := Quests.view(save, q)
		ok = ok and str(v.title) != "" and str(v.text) != "" and v.icon is Texture2D
	_check(ok, "every kind of quest has a title, words and an icon")
	var contract: Dictionary = Quests.list(save).filter(func(q): return str(q.kind) == "contract")[0]
	var v := Quests.view(save, contract)
	_check("%s" in str(v.text) and (v.amounts as Array).size() == 1, "a contract's balls are drawn into its words")
	var ach: Dictionary = Quests.list(save).filter(func(q): return str(q.kind) == "achievement")[0]
	_check((Quests.view(save, ach).progress as Array) == [0, 10], "a step toward an achievement shows how far (0 of 10)")


func _check(ok: bool, what: String) -> void:
	if ok:
		print("  ok   ", what)
	else:
		_failures += 1
		print("  FAIL ", what)
