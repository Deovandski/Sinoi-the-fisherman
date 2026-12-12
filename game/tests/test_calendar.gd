extends SceneTree
## The Vraki calendar (issue #144).

var _failures := 0


func _init() -> void:
	_check(VrakiDate.year_days() == 365, "a year is 365 days")
	var d := VrakiDate.of(1)
	_check(int(d.year) == 1015 and d.month == "Adrian" and int(d.day) == 39, "day 1 is Adrian 39th, 1015 A.G.")
	_check(d.weekday == "Gannday", "Adrian 39th is a Gannday (each month starts on Freeday; got %s)" % d.weekday)
	_check(VrakiDate.text(1) == "Adrian 39th, 1015 A.G.", "written the lore's way: %s" % VrakiDate.text(1))
	_check(VrakiDate.of(2).weekday == "Forrday" and VrakiDate.is_rest_day(2), "day 2 is Forrday, the rest day")
	_check(VrakiDate.of(3).weekday == "Freeday", "then the week starts again")
	var last := VrakiDate.of(47)
	_check(last.month == "Adrian" and int(last.day) == 85 and int(last.year) == 1015, "day 47 is Adrian 85th, the year's last")
	var new_year := VrakiDate.of(48)
	_check(new_year.month == "Asa" and int(new_year.day) == 1 and int(new_year.year) == 1016 and new_year.weekday == "Freeday", "day 48 is Asa 1st, 1016 A.G., a Freeday")
	_check(VrakiDate.of(48 + 85).month == "Paulin" and int(VrakiDate.of(48 + 85 + 109).day) == 110, "Paulin has 110 days")
	_check(VrakiDate.day_of(1016, "Asa", 1) == 48 and VrakiDate.day_of(1015, "Adrian", 39) == 1, "a date back to its game day")
	_check(VrakiDate.ordinal(1) == "1st" and VrakiDate.ordinal(2) == "2nd" and VrakiDate.ordinal(3) == "3rd" and VrakiDate.ordinal(11) == "11th" and VrakiDate.ordinal(22) == "22nd" and VrakiDate.ordinal(39) == "39th", "ordinals")
	# The series' birthdays: in 1015 A.G. Itanema (1012 A.G.) is 3 and Sinoi (965 A.G.) is 50.
	_check(int(VrakiDate.of(1).year) - 1012 == 3 and int(VrakiDate.of(1).year) - 965 == 50, "Itanema is 3 and Sinoi 50 at the start")
	# The good ending (issue #321): Asa 1st, 1025 A.G.; shown once, never after a game over.
	var end := GoodEnding.day()
	_check(VrakiDate.of(end).year == 1025 and VrakiDate.of(end).month == "Asa" and int(VrakiDate.of(end).day) == 1 and end == 47 + 9 * 365 + 1, "the good ending is on Asa 1st, 1025 A.G. (day %d)" % end)
	var player := {"play": {"day": end - 1, "made_it": 0, "game_over": false}}
	_check(not GoodEnding.due(player), "not the day before")
	player.play.day = end
	_check(GoodEnding.due(player), "due on the day")
	GoodEnding.mark(player)
	_check(int(player.play.made_it) == end and not GoodEnding.due(player), "shown once")
	_check(not GoodEnding.due({"play": {"day": end + 5, "made_it": 0, "game_over": true}}), "never after a game over")
	# The calendar's catch log (issue #146): only catches with a game day.
	var save := {"catches": [
		{"fish": "magatum", "quality": 0, "size_cm": 90.0, "caught_at": "x"},
		{"fish": "magatum", "quality": 1, "size_cm": 95.0, "caught_at": "x", "day": 2, "place": "Sanbi", "night": false},
		{"fish": "sanbi", "quality": 0, "size_cm": 40.0, "caught_at": "x", "day": 2, "place": "Sanbi", "night": true},
		{"fish": "magatum", "quality": 0, "size_cm": 80.0, "caught_at": "x", "day": 2, "place": "Sanbi", "night": false},
		{"fish": "karkoi", "quality": 0, "size_cm": 30.0, "caught_at": "x", "day": 5, "place": "Waterfall", "night": false},
	]}
	var days := DayLog.days(save)
	_check(days.size() == 2 and days.has(2) and days.has(5), "catches without a day stay off the calendar")
	_check(int(days[2].count) == 3 and int(days[2].fish.magatum) == 2 and int(days[2].night) == 1, "day 2: three fish, two Magatum, one at night")
	_check(DayLog.on(save, 2).size() == 3 and DayLog.on(save, 3).is_empty(), "the catches of one day")
	_check(DayLog.place_on(save, 5) == "Waterfall" and DayLog.place_on(save, 4) == "", "where he fished that day")
	_check(SaveManager.VERSION >= 22, "the save is v22 or later (catches carry their day)")
	# Seasons (issue #154): the months are the seasons.
	_check(Seasons.of(1) == "winter" and Seasons.of(47) == "winter", "the game starts in winter (Adrian)")
	_check(Seasons.of(48) == "spring" and Seasons.of(48 + 85) == "summer" and Seasons.of(48 + 85 + 110) == "fall" and Seasons.of(48 + 365) == "spring", "Asa spring, Paulin summer, Moacir fall")
	_check(Seasons.label("winter") == "Winter" and Seasons.now({"play": {"day": 60}}) == "spring", "names and the save's season")
	for season in Seasons.ALL:
		_check(Seasons.icon(season) != null and Seasons.icon(season).get_width() == 9, "%s has a 9x9 icon" % season)
	# Every spot has its seasons' backgrounds.
	for spot in SpotCatalog.spots():
		var art := str(spot.art)
		for season in ["spring", "fall", "winter"]:
			_check(ResourceLoader.exists("%s_%s_far.png" % [art, season]) and FileAccess.file_exists("%s_%s_water.json" % [art, season]), "%s has a %s background" % [spot.id, season])
	var spots := AssetCatalog.items_in("spots")
	# A spot can borrow another's art (End Lake, issue #349): one item per picture.
	var arts := {}
	for spot in SpotCatalog.spots():
		arts[str(spot.art)] = true
	_check(spots.size() == arts.size() and spots.all(func(i): return i.kind == "spot"), "the seasons' layers belong to their spot in Debug › Assets (%d items)" % spots.size())
	_rolled_catches()
	if _failures == 0:
		print("All calendar tests passed.")
	quit(1 if _failures > 0 else 0)


## The catch log stays short (#636): the newest CatchLog.KEEP catches whole,
## older ones rolled into their days' totals. The calendar, the count and the
## journal's first day still see them all.
func _rolled_catches() -> void:
	var save := {"catches": [], "catch_days": {}, "catches_rolled": 0}
	var total := CatchLog.KEEP + CatchLog.SLACK + 1
	for i in total:
		var day := 1 + i / 10   # ten a day
		CatchLog.add(save, {"fish": "sanbi" if day == 1 else "magatum", "quality": 0, "size_cm": 40.0, "caught_at": "x",
			"day": day, "place": "Waterfall" if day == 1 else "Sanbi", "night": i % 10 == 0})
	_check((save.catches as Array).size() == CatchLog.KEEP, "the log keeps the newest %d catches (%d)" % [CatchLog.KEEP, (save.catches as Array).size()])
	_check(CatchLog.total(save) == total and int(save.catches_rolled) == total - CatchLog.KEEP, "and still counts all %d" % total)
	var days := DayLog.days(save)
	var counted := 0
	for d in days:
		counted += int(days[d].count)
	_check(counted == total, "the calendar still has every catch (%d)" % counted)
	_check(int(days[1].count) == 10 and int(days[1].fish.sanbi) == 10 and int(days[1].night) == 1, "an old day keeps its totals")
	_check(DayLog.rolled_on(save, 1) and DayLog.on(save, 1).is_empty() and DayLog.place_on(save, 1) == "Waterfall", "an old day: by kind, and where he fished")
	_check(not DayLog.rolled_on(save, 100) and DayLog.on(save, 100).size() == 10, "a recent day keeps every catch")
	_check(CatchLog.first_day(save, "sanbi") == 1 and CatchLog.first_day(save, "magatum") == 2, "the journal's first day counts rolled days")
	CatchLog.clear(save)
	_check(CatchLog.total(save) == 0 and DayLog.days(save).is_empty(), "a game over empties it all")
	_check(SaveManager.VERSION >= 55, "the save is v55 or later (catch_days, catches_rolled)")


func _check(ok: bool, label: String) -> void:
	if not ok:
		_failures += 1
		print("  FAIL ", label)
