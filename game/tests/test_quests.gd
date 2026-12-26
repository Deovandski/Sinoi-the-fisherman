extends SceneTree
## The Quests list (issues #723, #826): steps toward an achievement, tracked
## (up to five), ignored; the stranger's blood contract as a quest that tells
## how it ended; the gold dot for news.

const SaveManagerScript := preload("res://scripts/autoload/save_manager.gd")

var _failures := 0


func _init() -> void:
	_test_tracking()
	_test_every_quest()
	_test_rumours()
	_test_town_rumours()
	_test_achievements()
	_test_contract_kept()
	_test_contract_broken()
	_test_news()
	_test_views()
	_test_first_steps()
	_test_first_lights()
	_test_intro_line()
	if _failures == 0:
		print("QUESTS OK")
	quit(1 if _failures > 0 else 0)


func _save() -> Dictionary:
	var save := SaveManagerScript.default_data()
	save.play.quests.intro = {"stage": IntroQuests.stages().size(), "end": true}   # the intro line (#887) is tested on its own
	return save


## Tracking (#826): up to five open quests, the oldest first on the map.
func _test_tracking() -> void:
	var save := _save()
	_check(Quests.list(save).is_empty(), "a new game has no quests")
	var ids := []
	for a in Quests.achievements_open(save).slice(0, 7):
		ids.append(Quests.add_achievement(save, str(a.id)))
	_check(Quests.tracked(save).size() == Quests.MAX_TRACKED, "the first five a player picks are tracked")
	_check(not bool(Quests.find(save, int(ids[5])).tracked), "the sixth waits, untracked")
	_check(not Quests.track(save, int(ids[5]), true), "a sixth can't be tracked")
	_check(Quests.track(save, int(ids[0]), false) and Quests.track(save, int(ids[5]), true), "stop one, and another can be")
	var order: Array = Quests.tracked(save).map(func(q): return int(q.id))
	_check(order == [ids[1], ids[2], ids[3], ids[4], ids[5]], "tracked, oldest first (%s)" % str(order))
	_check(Quests.ordered(save).slice(0, 5).all(func(q): return bool(q.tracked)), "the list shows the tracked first")
	Quests.remove(save, int(ids[1]))
	_check(Quests.find(save, int(ids[1])).is_empty() and Quests.tracked(save).size() == 4, "ignored: gone from the list and the tracker")
	_check(not Quests.new().has_method("add_goal"), "no goals of the player's own any more")


## Dev Mode's view (#826): every quest there can be, on a copy.
func _test_every_quest() -> void:
	var save := _save()
	var all := Quests.every_quest(save)
	var achievements := Quests.list(all).filter(func(q): return str(q.kind) == "achievement" and str(q.state) == Quests.OPEN)
	_check(achievements.size() == Achievements.all().size(), "every achievement is an open quest (%d)" % achievements.size())
	_check(Quests.list(all).filter(func(q): return str(q.kind) == "contract").size() == 3, "and the stranger's contracts: out, kept, broken")
	_check(Quests.list(all).filter(func(q): return str(q.kind) == Science.KIND).size() == Science.requests(save).size(), "and the scientist's requests")
	_check(Quests.list(save).is_empty(), "the save it started from is untouched")


## Word of a legend on the road (#828): a quest that raises that legend's
## chance at its place until its days run out, done when landed there.
func _test_rumours() -> void:
	var save := _save()
	var trip := Travel.find("Sanbi", "Forway")
	var word := {}
	for day in range(1, 3000):
		var r := RoadEvents.roll(day, trip, 0)
		if str(r.get("kind", "")) == "legend":
			word = r
			break
	_check(not word.is_empty() and not Travel.fishing(str(word.place)).is_empty() and FishCatalog.at_place(str(word.place)).any(func(f): return str(f.id) == str(word.fish)), "the road tells of a legend that lives where it says (%s at %s)" % [str(word.get("fish", "")), str(word.get("place", ""))])
	var day := int(save.play.day)
	var id := Quests.add_rumour(save, str(word.fish), str(word.place), day + 4)
	var q := Quests.find(save, id)
	_check(str(q.kind) == "rumour" and bool(q.tracked) and bool(q.news), "it becomes a tracked quest, with news")
	_check(Quests.add_rumour(save, str(word.fish), str(word.place), day + 9) == id, "the same word again adds nothing")
	_check(Quests.legend_boost(save, str(word.place), str(word.fish), day + 4) > 1.0, "its legends bite more often there, to its last day")
	_check(Quests.legend_boost(save, str(word.place), "nothing_here", day) == 1.0 and Quests.legend_boost(save, "Nowhere", str(word.fish), day) == 1.0, "only that fish, only there")
	var v := Quests.view(save, q)
	_check(str(v.title) != "" and "%" not in str(v.text) and v.icon is Texture2D, "it reads: a title, its words, the fish's picture")
	Quests.legend_landed(save, str(word.fish), str(word.place))
	_check(str(Quests.find(save, id).state) == Quests.DONE and Quests.legend_boost(save, str(word.place), str(word.fish), day) == 1.0, "landed there: done, and the boost goes")
	var cold := Quests.add_rumour(save, str(word.fish), str(word.place), day + 1)
	save.play.day = day + 2
	Quests.refresh(save)
	_check(str(Quests.find(save, cold).state) == Quests.FAILED, "past its days, the word goes cold")
	# The boost reaches the bite: with it, a legend bites far more often.
	var fish := FishCatalog.entry(str(word.fish))
	var rng := RandomNumberGenerator.new()
	var plain := 0
	var told := 0
	for k in 4000:
		rng.seed = k
		plain += 1 if FishCatalog.is_legend(Trip.age_roll(fish, {"kind": "ocean", "place": str(word.place)}, 1, false, {"rarity": 0.0}, rng)) else 0
		rng.seed = k
		told += 1 if FishCatalog.is_legend(Trip.age_roll(fish, {"kind": "ocean", "place": str(word.place)}, 1, false, {"rarity": 0.0}, rng, false, 6.0)) else 0
	_check(told > plain * 3, "the bite roll takes the boost (%d legends against %d)" % [told, plain])


## Word of a legend in town (#728; Deovandski, 2026-12-18: 5 times as often,
## about 1 in 4): a night at an inn or a meal brings it, the same for the same
## day and town, about a place in town or one road away, and its quest says
## where he heard it.
func _test_town_rumours() -> void:
	_check(is_equal_approx(RoadEvents.legend_boost(), 5.0), "a rumour's legends bite 5 times as often")
	var heard := 0
	var near_ok := true
	for day in range(1, 401):
		var word := RoadEvents.town_word("Forway", day, "inn")
		_check(word == RoadEvents.town_word("Forway", day, "inn"), "the same day and town hear the same (#636)")
		if word.is_empty():
			continue
		heard += 1
		var place := str(word.place)
		var one_road := place == "Forway"
		for r in Travel.routes():
			if (str(r.from) == "Forway" and str(r.to) == place) or (str(r.to) == "Forway" and str(r.from) == place):
				one_road = true
		near_ok = near_ok and one_road and not Travel.fishing(place).is_empty() \
			and FishCatalog.can_be_legend(FishCatalog.entry(str(word.fish)))
	_check(heard > 60 and heard < 140, "about 1 night in 4 brings word (%d of 400)" % heard)
	_check(near_ok, "about a fishing place in town or one road away, and a fish that can be a legend")
	var save := _save()
	var word := {}
	for day in range(1, 50):
		word = RoadEvents.town_word("Sanbi", day, "meal")
		if not word.is_empty():
			break
	var id := Quests.add_rumour(save, str(word.fish), str(word.place), 9, "meal")
	_check(str(Quests.find(save, id).get("from", "")) == "meal", "the quest keeps where he heard it")
	_check(str(Quests.view(save, Quests.find(save, id)).text).begins_with("Word over a meal"), "and says so")
	_check(Quests.heard(save, str(word.fish), str(word.place)), "the same word is already heard")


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
	_check(str(q.kind) == "contract" and int(q.amount) == int(l.amount) and bool(q.news) and bool(q.tracked), "lending makes a tracked quest, with news (Deo: \"if the user accepts it becomes trackable there\")")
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


## The first steps (#840): catch a fish, sell a fish, go to sleep; handed out
## tracked, each done on its own counter; then the intro line's next card
## (Zico's, #887) is due.
func _test_first_steps() -> void:
	var save := SaveManagerScript.default_data()
	var stats: Dictionary = Achievements.record(save).stats
	stats["fish_caught"] = 50   # carried from an earlier game: it doesn't count
	Quests.refresh(save)
	var firsts := IntroQuests.steps(save)
	_check(firsts.size() == 3, "a new game hands out the three first steps (%d)" % firsts.size())
	_check(firsts.all(func(q): return str(q.state) == Quests.OPEN and bool(q.tracked)), "open and tracked")
	_check(firsts.all(func(q): return str(Quests.view(save, q).title) != ""), "each has a title")
	Quests.refresh(save)
	_check(IntroQuests.steps(save).size() == 3, "handed out once")
	stats["fish_caught"] = 51
	Quests.refresh(save)
	_check(not IntroQuests.open(save, "catch") and IntroQuests.open(save, "sell"), "a catch ticks off Catch a fish only")
	_check(IntroQuests.due_card(save) == "", "no card with two left")
	stats["fish_sold"] = 1
	save.play.woke = float(save.play.woke) + 600.0   # a night's sleep moves it on
	_check(IntroQuests.due_card(save) == "zico", "all three done: Zico's card is due")


## The rest of the intro line (#887): Zico's card hands out his gift and
## "Give the gift to Itanema"; giving it brings Itanema's Finger Cake card;
## then Go to Waterfall, Buy 10 Finger Cakes and Bring them to Itanema; then
## the end card, once.
func _test_intro_line() -> void:
	var save := SaveManagerScript.default_data()
	Trip.begin_game(save)
	Quests.refresh(save)
	Achievements.record(save).stats["fish_caught"] = 1
	Achievements.record(save).stats["fish_sold"] = 1
	save.play.woke = float(save.play.woke) + 600.0
	_check(IntroQuests.due_card(save) == "zico", "stage 1 done: Zico's card")
	IntroQuests.advance(save)
	var bag := Bags.backpack(save.play)
	_check(ItanemaCare.carried(bag).any(func(t): return str(t.gift) == "zico_gift"), "Thanks: his gift is in the backpack")
	_check(IntroQuests.open(save, "give_gift") and IntroQuests.due_card(save) == "", "and Give the gift to Itanema is open")
	_check(IntroQuests.glows(save, "home", "Sanbi") and not IntroQuests.glows(save, "home", "Forway"), "Sanbi's Home button glows, nowhere else's")
	_check(not ItanemaCare.gifts_at("Sanbi").any(func(g): return str(g.id) == "zico_gift"), "no toy store sells Zico's gift")
	ItanemaCare.give(save, bag, "zico_gift")
	IntroQuests.event(save, "give_gift")
	_check(IntroQuests.due_card(save) == "cakes", "given: Itanema's Finger Cake card")
	IntroQuests.advance(save)
	_check(IntroQuests.open(save, "go_waterfall") and IntroQuests.open(save, "buy_cakes") and IntroQuests.open(save, "bring_cakes"), "Let's go!: the three Finger Cake steps")
	_check(IntroQuests.glow_place(save, "travel") == "Waterfall" and IntroQuests.glows(save, "travel", "Waterfall") and not IntroQuests.glows(save, "travel", "Forway"), "the way to Waterfall glows")
	_check(not IntroQuests.glows(save, "home") and not IntroQuests.glows(save, "market"), "buying and bringing don't glow")
	save.location = "Waterfall"
	Quests.refresh(save)
	_check(not IntroQuests.open(save, "go_waterfall") and IntroQuests.glow_place(save, "travel") == "", "at Waterfall: done, and the glow goes")
	save.pearls = 500
	bag = Bags.backpack(save.play)
	Food.take_away(save, bag, Food.dish("finger_cake_pack"))
	for k in 3:
		Food.take_away(save, bag, Food.dish("finger_cake"))
	var cakes: Array = IntroQuests.step("buy_cakes").done.carry
	_check(IntroQuests.carried(save, cakes) == 9 and IntroQuests.open(save, "buy_cakes"), "a pack and three cakes: 9 of 10")
	var q: Dictionary = IntroQuests.steps(save).filter(func(x): return str(x.step) == "buy_cakes")[0]
	_check(Quests.view(save, q).progress == [9, 10], "its progress says 9 of 10")
	_check(not IntroQuests.give_cakes(save), "not enough to give yet")
	Food.take_away(save, Bags.backpack(save.play), Food.dish("finger_cake"))
	Quests.refresh(save)
	_check(not IntroQuests.open(save, "buy_cakes"), "ten carried: Buy 10 Finger Cakes is done")
	save.location = "Sanbi"
	_check(IntroQuests.give_cakes(save) and IntroQuests.carried(save, cakes) == 0, "given at home: all ten handed over")
	_check(Bags.backpack(save.play).pieces.any(func(p): return str(p.item) == "food_finger_cake_pack"), "the empty pack stays, for a refill")
	_check(IntroQuests.due_card(save) == "end", "the line is done: the end card")
	IntroQuests.advance(save)
	_check(IntroQuests.due_card(save) == "" and IntroQuests.finished(save), "shown once, and the line is over")
	_check(Quests.tracked(save).is_empty(), "nothing of it left on the tracker")
	_check(IntroQuests.steps(save).size() == 7, "seven steps in all (%d)" % IntroQuests.steps(save).size())


## The first steps on the tracker (#855): a single light each, off until the
## step is done; a done one stays, lit, until all three are done.
func _test_first_lights() -> void:
	var save := SaveManagerScript.default_data()
	Quests.refresh(save)
	var views := func() -> Array: return Quests.tracked(save).map(func(q): return Quests.view(save, q))
	_check(views.call().size() == 3 and views.call().all(func(v): return not bool(v.done)), "three first steps, their lights off")
	Achievements.record(save).stats["fish_caught"] = 1
	Quests.refresh(save)
	var lit: Array = views.call().filter(func(v): return bool(v.done))
	_check(views.call().size() == 3 and lit.size() == 1, "Catch a fish lights up and stays on the tracker")
	Achievements.record(save).stats["fish_sold"] = 1
	save.play.woke = float(save.play.woke) + 600.0
	Quests.refresh(save)
	_check(Quests.tracked(save).is_empty(), "all three done: they leave the tracker together")
	var tracker := QuestTracker.new()
	tracker.compact = true
	var fresh := SaveManagerScript.default_data()
	tracker.refresh(fresh)
	_check(tracker.find_children("Light", "", true, false).size() == 3, "the fishing screen's card shows a light per first step")
	tracker.free()
