extends SceneTree
## White Roundies (issue #161): a winter visitor that trades trinkets for fish.

const SaveManagerScript = preload("res://scripts/autoload/save_manager.gd")

var _failures := 0


func _init() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	# Only in winter, and the same all day.
	var winter_days := 0
	var seen := 0
	for d in range(1, 366):
		save.play.day = d
		var here := Roundies.here(save, "Freeish")
		_check(here == Roundies.here(save, "Freeish"), "the same all day")
		if Seasons.of(d) != "winter":
			_check(not here, "no Roundie outside winter (day %d)" % d)
		else:
			winter_days += 1
			seen += 1 if here else 0
	_check(seen > winter_days / 3, "often at Freeish in winter (%d of %d days)" % [seen, winter_days])
	var sanbi := 0
	for d in range(1, 48):
		save.play.day = d
		sanbi += 1 if Roundies.here(save, "Sanbi") else 0
	_check(sanbi > 0 and sanbi < seen, "sometimes as far as Sanbi (%d days)" % sanbi)
	save.play.day = 1
	var none := true
	for d in range(1, 48):
		save.play.day = d
		if Roundies.here(save, "Waterfall"):
			none = false
	_check(none, "never inland")
	# Better fish, likelier payback, rarer trinkets.
	_check(Roundies.payback_chance(40) > Roundies.payback_chance(4) and Roundies.payback_chance(1000) <= 0.95, "the better the fish, the likelier the payback")
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var rare_cheap := 0
	var rare_good := 0
	for i in 3000:
		if Roundies.pick_trinket(2, rng) in ["roundie_hair", "old_sigil"]:
			rare_cheap += 1
		if Roundies.pick_trinket(60, rng) in ["roundie_hair", "old_sigil"]:
			rare_good += 1
	_check(rare_good > rare_cheap * 2, "better fish bring rarer trinkets (%d vs %d)" % [rare_good, rare_cheap])
	# Feeding it: three a day, trinkets kept, achievements counted.
	var day := 1
	while true:
		save.play.day = day
		if Roundies.here(save, "Freeish"):
			break
		day += 1
	save.location = "Freeish"
	_check(Roundies.gifts_left(save, "Freeish") == 3, "it eats three fish a day")
	var got := 0
	for i in 3:
		var r := Roundies.give(save, {"fish": "sanbi", "value": 400}, rng)
		_check(bool(r.ok), "it takes fish %d" % (i + 1))
		got += 1 if str(r.trinket) != "" else 0
	_check(got >= 1, "great fish bring something back (%d of 3)" % got)
	_check(not bool(Roundies.give(save, {"fish": "sanbi", "value": 400}, rng).ok) and Roundies.gifts_left(save, "Freeish") == 0, "then it's full")
	save.play.day = day + 1
	_check(Roundies.visit(save, "Freeish").given == 0, "a new day starts again")
	var mine := Roundies.owned(save)
	var total := 0
	for id in mine:
		total += int(mine[id])
	_check(total == got, "the trinkets are kept (%s)" % [mine])
	_check(int(Achievements.record(save).stats.get("roundie_fed", 0)) == 3 and Achievements.is_unlocked(save, "roundie_friend"), "Roundie Friend unlocks")
	# Selling: Forway takes its share while you owe it.
	var id: String = mine.keys()[0]
	var price := int(Roundies.trinket(id).pearls)
	save.pearls = 0
	var kept := Roundies.sell(save, id)
	_check(kept == price and int(save.pearls) == price, "a market buys a trinket for its price (%d)" % price)
	Loans.loans(save).forway = {"owed": 500.0, "since_day": 1}
	save.play.trinkets = {"old_sigil": 1}
	kept = Roundies.sell(save, "old_sigil")
	_check(kept < 90 and kept > 0, "Forway takes its share of a trinket sale (kept %d of 90)" % kept)
	_check(Roundies.sell(save, "old_sigil") == -1, "can't sell what you don't have")
	# The festival (issue #164): from the first Forrday of Adrian (issue #272), five days at Freeish, heads-ups 20 and 10 days before.
	var start := Roundies.festival_start(1016)
	_check(Roundies.next_festival(1) == start and start == 332 and VrakiDate.is_rest_day(start), "the first festival starts on Adrian's first Forrday, the 5th, 1016 A.G. (day %d)" % start)
	_check(not Roundies.festival_on(1) and Roundies.festival_on(start) and Roundies.festival_on(start + 4) and not Roundies.festival_on(start + 5), "it lasts five days")
	var fest: Dictionary = SaveManagerScript.default_data()
	fest.location = "Freeish"
	fest.play.day = start - 25
	_check(Roundies.due_notice(fest).is_empty(), "no news 25 days before")
	fest.play.day = start - 20
	var n20 := Roundies.due_notice(fest)
	_check(int(n20.get("days", 0)) == 20, "a heads-up 20 days before")
	Roundies.mark_seen(fest, str(n20.key))
	_check(Roundies.due_notice(fest).is_empty(), "once")
	fest.play.day = start - 15
	_check(Roundies.due_notice(fest).is_empty(), "nothing new between the two")
	fest.play.day = start - 10
	var n10 := Roundies.due_notice(fest)
	_check(int(n10.get("days", 0)) == 10 and str(n10.key) != str(n20.key), "and again 10 days before")
	Roundies.mark_seen(fest, str(n10.key))
	fest.play.day = start - 3
	_check(Roundies.due_notice(fest).is_empty(), "then no more")
	var away: Dictionary = SaveManagerScript.default_data()
	away.play.day = start - 14
	_check(int(Roundies.due_notice(away).get("days", 0)) == 14, "a heads-up missed while away still shows")
	fest.play.day = start + 1
	_check(Roundies.here(fest, "Freeish"), "during the festival one is always on Freeish's shore")
	_check(Roundies.gifts_left(fest, "Freeish") == 6, "and it eats six fish a day")
	_check(Roundies.payback_chance(4, true) > Roundies.payback_chance(4), "it pays back more often at the festival")
	Roundies.give(fest, {"fish": "sanbi", "value": 10}, rng)
	_check(Achievements.is_unlocked(fest, "festival_friend"), "Festival Friend unlocks")
	_check(Roundies.next_festival(start + 10) == Roundies.festival_start(1017) and VrakiDate.is_rest_day(Roundies.festival_start(1017)), "then it's next year's, on a Forrday too")
	_gift_rolls()
	if _failures == 0:
		print("All roundie tests passed.")
	quit(1 if _failures > 0 else 0)


## A gift's thank-you is the day's roll (#636): the same in every game for the
## day, the place and the fish's turn, another roll for the next fish.
func _gift_rolls() -> void:
	var save := {"play": {"day": 40}}
	var again := {"play": {"day": 40}}
	_check(Roundies.gift_rng(save, "Freeish").seed == Roundies.gift_rng(again, "Freeish").seed, "the same gift rolls the same in every game")
	Roundies.visit(save, "Freeish").given = 1
	_check(Roundies.gift_rng(save, "Freeish").seed != Roundies.gift_rng(again, "Freeish").seed, "the next fish has its own roll")
	again.play.day = 41
	_check(Roundies.gift_rng(again, "Freeish").seed != Roundies.gift_rng({"play": {"day": 40}}, "Freeish").seed, "and so has another day")


func _check(ok: bool, label: String) -> void:
	if not ok:
		_failures += 1
		print("  FAIL ", label)
