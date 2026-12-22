extends SceneTree
## Inns (issue #126): free at home, paid inns elsewhere, buffs until he
## sleeps again (issue #132).

const SaveManagerScript := preload("res://scripts/autoload/save_manager.gd")

var _failures := 0


func _init() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	Trip.begin_game(save)
	var full := Skills.max_energy(save)
	# Home: free, full.
	save.location = "Sanbi"
	save.play.energy = 2
	_check(Inn.options(save) == [Inn.HOME], "in Sanbi Sinoi sleeps at home")
	var pearls := int(save.pearls)
	var keep := int(ItanemaCare.config().daily_pearls)   # every night pays Itanema's keep (#839)
	_check(Inn.stay(save, Inn.HOME) == "" and int(save.pearls) == pearls - keep and int(save.play.energy) == full and str(save.play.buff) == "", "home: free, full energy, no buff")
	_check(Inn.stay(save, "amethyst") == "nowhere", "no inns at home")
	# Away: the four inns and sleeping rough.
	save.location = "Forway"
	_check(Inn.options(save) == ["pearl", "amethyst", "aquamarine", "sapphire", Inn.ROUGH], "away: pearl to sapphire, and outside")
	_check(Inn.price("pearl") == 10 and Inn.price("amethyst") == 50 and Inn.price("aquamarine") == 500 and Inn.price("sapphire") == 5000, "prices follow the balls")
	save.location = "Hifuna"
	_check(Inn.options(save) == ["pearl", Inn.ROUGH], "Hifuna: only the pearl inn")
	_two_pearl_hostel(save.duplicate(true))
	save.location = "Forway"
	save.pearls = 5
	_check(Inn.stay(save, "pearl") == "poor" and int(save.pearls) == 5, "can't pay: nothing happens")
	save.play.energy = 1
	var day := int(save.play.day)
	_check(Inn.stay(save, Inn.ROUGH) == "" and int(save.play.day) == day + 1 and int(save.play.energy) == ceili(full * 0.3), "outside: free, a little energy (%d)" % int(save.play.energy))
	save.pearls = 100
	save.play.energy = 0
	Inn.stay(save, "pearl")
	_check(int(save.pearls) == 90 - keep and int(save.play.energy) == ceili(full * 0.6) and str(save.play.buff) == "", "pearl inn: 60% energy (#789), no buff")
	save.play.energy = full - 1
	Inn.stay(save, "pearl")
	_check(int(save.play.energy) == full - 1, "an inn never takes energy away")
	save.pearls = 6000
	Inn.stay(save, "amethyst")
	_check(int(save.play.energy) == full + 1 and Inn.buff_name(save) == "Well fed", "amethyst inn: full plus one bar, Well fed")
	# The sapphire inn's buff.
	Inn.stay(save, "sapphire")
	_check(int(save.play.energy) == full + 3 and Inn.xp_bonus(save) == 2 and Inn.sense_bonus(save) == 2 and is_equal_approx(Inn.market_bonus(save), 0.1), "sapphire inn: full plus three, +2 XP, +2 sense, +10% prices")
	var fish := FishCatalog.entry("karkoi")
	_check(Skills.xp_for(fish, save) == Skills.xp_for(fish) + 2, "the buff adds XP a fish")
	_check(Skills.sensed(save).size() == mini((Skills.level(save, "sense") + 2) * Skills.sense_per_point(), (Skills.config().skills.sense.order as Array).size()), "and fish sense (two points, issue #484)")
	_check(is_equal_approx(Skills.market_bonus(save), 1.0 + 0.1 + Skills.level(save, "barter") * 0.05), "and market prices")
	# It lasts until he sleeps again (issue #132), even with no energy left.
	while int(save.play.energy) > 0:
		Trip.spend_energy(save)
	_check(Inn.buff_name(save) == "Pampered" and Inn.xp_bonus(save) == 2, "out of energy: the buff stays, so the last fish and the market still get it")
	Inn.stay(save, "pearl")
	_check(Inn.buff_name(save) == "", "the next night (a bed without a buff) ends it")
	Inn.stay(save, "aquamarine")
	Inn.stay(save, Inn.ROUGH)
	_check(Inn.buff_name(save) == "", "sleeping outside ends it too")
	_test_bedtime()
	_test_names()
	_test_road_names()
	if _failures == 0:
		print("All inn tests passed.")
	quit(1 if _failures > 0 else 0)


## Bedtime (issue #171): every place he can sleep has its own panel, with
## the stick spat out, getting into bed, then snoring.
## The World Lore's Two Pearl Hostel really costs two pearls (HusbandOutWorld #533).
func _two_pearl_hostel(save: Dictionary) -> void:
	save.location = "Deltacross"
	save.pearls = 1
	_check(Inn.price("pearl", "Deltacross") == 2 and Inn.price("amethyst", "Deltacross") == 50 and Inn.stay(save, "pearl") == "poor", "Deltacross's Two Pearl Hostel is 2 pearls; its other inns keep their price")
	save.pearls = 2
	_check(Inn.can_afford(save, "pearl") and Inn.stay(save, "pearl") != "poor" and int(save.pearls) == 0, "and two pearls pay for a bed there")


func _test_bedtime() -> void:
	var ids: Array = [Inn.HOME, Inn.ROUGH]
	for t in Inn.config().tiers:
		ids.append(str(t.id))
	for id in ids:
		_check(FileAccess.file_exists(Bedtime.ART + id + ".json"), "bedtime: %s has its own panel" % id)
		var sheet := Bedtime.sheet_for(id)
		_check(sheet != null and sheet.size == Vector2(176, 96), "bedtime: %s is 176 x 96" % id)
		if sheet == null:
			continue
		for part in Bedtime.PARTS:
			_check(sheet.has_tag(part) and sheet.length(part) > 0.0, "bedtime: %s has '%s'" % [id, part])
		var at := Bedtime.starts(sheet)
		_check(at[0] == 0.0 and at[1] > at[0] and at[2] > at[1], "bedtime: %s plays spit, climb, snore in order" % id)
		_check(sheet.slice("mouth", sheet.tags.snore.x) != Vector2(-1, -1), "bedtime: %s marks his mouth for the Zzz" % id)
		_check(Bedtime.caption(id) != "", "bedtime: %s has a caption" % id)
	_check(Bedtime.sheet_for("nowhere") == Bedtime.sheet_for(Inn.HOME), "bedtime: an unknown place falls back to home")


## Inn names (issue #261): the World Lore's, for every tier a town has
## (issue #360: Places to Sleep), and only those tiers.
func _test_names() -> void:
	_check(Inn.name_at("Waterfall", "pearl") == "Longing for Sun Hotel" and Inn.name_at("Forway", "pearl") == "Broken Knuckle", "the lore's inns keep their names")
	_check(Inn.name_at("Forway", "sapphire") == "The Black Bathtub" and Inn.name_at("Cruro", "pearl") == "Half-Cruro Guest Hut", "the new names from the World Lore")
	var all := true
	for p in Travel.places():
		if str(p.id) == Inn.home():
			continue
		for t in Inn.tiers_at(str(p.id)):
			var n := Inn.lore_name(str(p.id), str(t.id))
			if n == "" or n == Inn.TODO:
				all = false
				print("  no name: %s %s" % [p.id, t.id])
	_check(all, "every town's every inn has its lore name")
	var tiers := func(place: String) -> Array: return Inn.tiers_at(place).map(func(t): return str(t.id))
	_check(tiers.call("Waterfall") == ["pearl", "amethyst", "aquamarine"], "Waterfall has no sapphire inn")
	_check(tiers.call("Cruro") == ["pearl", "amethyst"] and tiers.call("Fuhrair") == ["pearl"] and tiers.call("Endlessboil") == ["pearl"], "the tribes and the empty lands keep their one or two cheap places")
	_check(tiers.call("Gandew") == ["pearl", "amethyst", "aquamarine", "sapphire"], "Gandew has all four")


## The road inns the World Lore names (issue #360): always there, at their
## circle, whichever way he walks, and named in tonight's choice.
func _test_road_names() -> void:
	var named := 0
	for r in RoadNights.all():
		if str(r.name) != "":
			named += 1
	_check(named == (Inn.road().get("names", []) as Array).size(), "every named road inn stands on its road (%d)" % named)
	_check(RoadNights.name_on("Forway", "Sanbi", 4) == "North Light Inn" and RoadNights.inn_on("Forway", "Sanbi", 4) != "", "North Light Inn on the Forway road")
	_check(RoadNights.name_on("Sanbi", "Forway", 1) == "North Light Inn", "the same inn walking the other way")
	_check(RoadNights.name_on("Freeish", "Deltacross", 3) == "Dry Wagon Inn" and RoadNights.inn_on("Freeish", "Deltacross", 3) != "", "Dry Wagon Inn stands even off a main road's every-circle rule")
	var trip := Travel.find("Forway", "Sanbi")
	var found := false
	for i in 6:
		for o in RoadNights.options(trip, i):
			if str(o.get("name", "")) == "Long Bridge Rest":
				found = true
	_check(found, "tonight's choice names Long Bridge Rest")


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		print("  FAIL ", label)
