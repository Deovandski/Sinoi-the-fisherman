extends SceneTree
## Fishing competitions (issue #725): the 20 from the issue, each at a real
## fishing spot; on its days every year; a catch there and then counts by its
## type; the other fishermen's results are the same in every game (#636);
## where he placed, the prize, the Champion win and the ribbon; one heads-up
## before; the Sanbi Fish Catch Fish played by hand.

const SaveManagerScript := preload("res://scripts/autoload/save_manager.gd")

var _failures := 0


func _init() -> void:
	_test_the_list()
	_test_dates()
	_test_counting()
	_test_rivals_and_rank()
	_test_result()
	_test_notice()
	_test_hand_game()
	if _failures == 0:
		print("COMPETITIONS OK")
	quit(1 if _failures > 0 else 0)


func _save() -> Dictionary:
	return SaveManagerScript.default_data()


func _test_the_list() -> void:
	var all := Competitions.all()
	_check(all.size() == 20, "20 competitions, as listed (%d)" % all.size())
	var types := {}
	var ids := {}
	for c in all:
		ids[str(c.id)] = true
		types[str(c.type)] = true
		var spots: Array = Travel.fishing(str(c.place)).map(func(f): return str(f.get("spot", "")))
		_check(spots.has(str(c.spot)), "%s is at one of %s's fishing spots (%s)" % [c.id, c.place, c.spot])
		_check(VrakiDate.month_index(str(c.month)) >= 0 and int(c.day) >= 1, "%s has a real date" % c.id)
		_check(Competitions.type_text(str(c.type)) != "", "%s's type says what wins" % c.id)
	_check(ids.size() == 20, "every id is its own")
	_check(types.keys().size() == 5, "five kinds of competition (%s)" % str(types.keys()))
	_check(all.filter(func(c): return str(c.place) == "Sanbi").size() == 3, "Sanbi holds three, the most of any place (the lore: usually Sanbi)")


func _test_dates() -> void:
	var c := Competitions.entry("sanbi_spring_cast")
	var start := Competitions.start_in(c, 1016)
	_check(Competitions.on(c, start) and not Competitions.on(c, start - 1) and not Competitions.on(c, start + 1), "a one-day competition is on its day only")
	_check(Competitions.start_in(c, 1017) == start + VrakiDate.year_days(), "the same date every year")
	_check(Competitions.next_start(c, start + 1) == start + VrakiDate.year_days(), "once it's over, the next is next year's")
	var hunt := Competitions.entry("fog_line_legend_hunt")
	var s2 := Competitions.start_in(hunt, 1016)
	_check(Competitions.on(hunt, s2 + 4) and not Competitions.on(hunt, s2 + 5), "a Legendary hunt runs 5 days")
	_check(Competitions.on_day(start).any(func(x): return str(x.id) == "sanbi_spring_cast"), "the calendar finds it on its day")


func _catch(day: int, fish: String, size: float, spot := "sanbi_docks", place := "Sanbi") -> Dictionary:
	return {"fish": fish, "size_cm": size, "day": day, "place": place, "spot": spot}


func _test_counting() -> void:
	var save := _save()
	var c := Competitions.entry("sanbi_spring_cast")
	var day := Competitions.start_in(c, 1016)
	save.play.day = day
	Competitions.on_catch(save, _catch(day, "sabala", 30.0), TimeKeeper.start() + 100.0)
	Competitions.on_catch(save, _catch(day, "sabala", 40.0), TimeKeeper.start() + 200.0)
	Competitions.on_catch(save, _catch(day, "tainhamu", 35.0), TimeKeeper.start() + 300.0)
	Competitions.on_catch(save, _catch(day, "sabala", 99.0, "sanbi_bay"), TimeKeeper.start() + 300.0)
	Competitions.on_catch(save, {"fish": "junk_old_boot", "junk": true, "place": "Sanbi", "spot": "sanbi_docks"}, 0.0)
	var r := Competitions.record(save, "sanbi_spring_cast")
	_check(int(r.count) == 3, "only fish at its spot count, never junk (%d)" % int(r.count))
	_check((r.kinds as Array).size() == 2 and is_equal_approx(float(r.biggest), 40.0), "kinds and the biggest")
	_check(is_equal_approx(float(r.first), 100.0), "the first fish's minutes after sunrise")
	save.play.day = day + 1
	Competitions.on_catch(save, _catch(day + 1, "sabala", 50.0), 0.0)
	_check(int(Competitions.record(save, "sanbi_spring_cast").count) == 3, "the day after doesn't count")


func _test_rivals_and_rank() -> void:
	var a := Competitions.rivals("lukewarm_lake_derby", 1016)
	_check(a == Competitions.rivals("lukewarm_lake_derby", 1016), "the other fishermen are the same in every game (#636)")
	_check(a.size() == 3 and float(a[0]) >= float(a[1]) and float(a[1]) >= float(a[2]), "first to third")
	_check(a != Competitions.rivals("lukewarm_lake_derby", 1017), "another year, other results")
	var fast := Competitions.rivals("delta_dash", 1016)
	_check(float(fast[0]) <= float(fast[1]), "the fastest: fewer minutes is better")
	var r := {"count": 3, "biggest": float(a[0]) + 1.0}
	_check(Competitions.rank("lukewarm_lake_derby", 1016, r) == 1, "bigger than all of them: first")
	r.biggest = float(a[2]) - 1.0
	_check(Competitions.rank("lukewarm_lake_derby", 1016, r) == 4, "smaller than all: no ribbon")
	_check(Competitions.rank("lukewarm_lake_derby", 1016, {"count": 0}) == 0, "no fish: didn't take part")
	_check(Competitions.rank("delta_dash", 1016, {"count": 1, "first": float(fast[0]) - 1.0}) == 1, "the fastest wins with the fewest minutes")
	_check(Competitions.rank("boiling_lake_dare", 1016, {"count": 1, "legend": true}) == 1 and Competitions.rank("boiling_lake_dare", 1016, {"count": 1}) == 4, "a Legendary hunt: a legend wins")


func _test_result() -> void:
	var save := _save()
	var c := Competitions.entry("lukewarm_lake_derby")
	var day := Competitions.start_in(c, 1016)
	save.play.day = day
	var big := float(Competitions.rivals("lukewarm_lake_derby", 1016)[0]) + 5.0
	Competitions.on_catch(save, _catch(day, "karkoi", big, "flatland_lake", "Flatland"), 0.0)
	_check(Competitions.due_result(save).is_empty(), "nothing to tell while it's on")
	save.play.day = day + 1
	var res := Competitions.due_result(save)
	_check(int(res.get("rank", 0)) == 1 and int(res.prize) == 60, "the day after: first, and 60 pearls")
	var before := int(save.pearls)
	Competitions.settle(save, res)
	_check(int(save.pearls) == before + 60, "the prize is paid")
	_check(Achievements.is_unlocked(save, "champion"), "a win unlocks Champion")
	_check(Competitions.ribbons(save).size() == 1 and int(Competitions.ribbons(save)[0].rank) == 1, "a ribbon in the Journal")
	_check(Competitions.due_result(save).is_empty(), "told once")
	Competitions.settle(save, res)
	_check(int(save.pearls) == before + 60, "paid once")


func _test_notice() -> void:
	var save := _save()
	var c := Competitions.entry("end_lake_cup")
	var start := Competitions.start_in(c, 1016)
	save.play.day = start - 25
	_check(Competitions.due_notice(save).get("id", "") != "end_lake_cup", "no word 25 days out")
	save.play.day = start - 15
	var due := Competitions.due_notice(save)
	_check(not due.is_empty(), "word inside 20 days")
	Roundies.mark_seen(save, str(due.key))
	var again := Competitions.due_notice(save)
	_check(again.is_empty() or str(again.key) != str(due.key), "told once")


func _test_hand_game() -> void:
	var save := _save()
	var c := Competitions.entry("sanbi_fish_catch_fish")
	save.play.day = Competitions.start_in(c, 1016)
	_check(Competitions.mode_at(save, "Sanbi", "sanbi_bay") == "hand_tickle", "the Sanbi Fish Catch Fish is fished by hand (#736)")
	_check(Competitions.mode_at(save, "Sanbi", "sanbi_docks") == "", "only at its spot")
	save.play.day += 1
	_check(Competitions.mode_at(save, "Sanbi", "sanbi_bay") == "", "and only on its day")


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		printerr("FAIL: " + what)
