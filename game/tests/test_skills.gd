extends SceneTree
## Sinoi's XP, levels and skills (issue #82).

const SaveManagerScript := preload("res://scripts/autoload/save_manager.gd")

var _failures := 0


func _init() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	var p := Skills.progress(save)
	_check(int(p.level) == 1 and int(p.xp) == 0 and int(p.points) == 0, "a new game: level 1, no XP, no points")
	var steps := []
	for level in range(1, 11):
		steps.append(Skills.xp_to_next(level))
	_check(steps == [5, 10, 15, 20, 25, 30, 35, 35, 35, 35], "levels take 5, 10, 15 ... 35, then 35 each: %s" % [steps])
	_check(Skills.xp_for(FishCatalog.entry("karkoi")) == 1 and Skills.xp_for(FishCatalog.entry("hash_karkoi")) == 2, "a fish is 1 XP, a Hash fish 2")

	_check(Skills.add_xp(save, 4) == 0 and Skills.add_xp(save, 1) == 1, "the fifth fish reaches level 2")
	_check(int(p.level) == 2 and int(p.points) == 1 and int(p.xp) == 0, "level 2 brings a skill point")
	_check(Skills.add_xp(save, 30) == 2 and int(p.level) == 4 and int(p.xp) == 5, "XP carries over across several levels")

	# Skills.
	_check(Skills.max_energy(save) == 8, "8 energy bars to start (issue #467)")
	_check(Skills.spend(save, "energy") and Skills.max_energy(save) == 9, "an Energy point adds a bar")
	_check(Skills.spend(save, "barter") and is_equal_approx(Skills.market_bonus(save), 1.05), "a Bartering point: markets pay 5% more")
	_check(is_equal_approx(Skills.loan_rate(save, 0.07), 0.06) and is_equal_approx(Skills.loan_rate(save, 0.01), 0.01), "and loans cost 1% less, never under 1%")
	_check(Skills.forecast_days(save) == 0 and Skills.forecast(save, "Sanbi").is_empty(), "no Fish sense: no weather ahead")
	# How often Hash fish bite at a place (issue #254) needs any Fish sense.
	_check(Skills.hash_sense(save, "Sanbi") == -1, "no Fish sense, no Hash sense")
	_check(Skills.spend(save, "sense") and Skills.sensed(save) == ["karkoi", "bagnazu", "magatum", "sanbi", "dock_sanbi"], "a Fish sense point: a sense for the first five fish (issue #484)")
	_check(Skills.forecast_days(save) == 1, "a Fish sense point: the weather one day ahead (issue #147)")
	var ahead := Skills.forecast(save, "Sanbi")
	var today := int(save.play.get("day", 1))
	_check(ahead.size() == 1 and int(ahead[0].day) == today + 1 and str(ahead[0].kind) == Weather.at(today + 1, "Sanbi"), "the forecast is tomorrow's real weather there")
	_check(not Skills.spend(save, "sense") and int(p.points) == 0, "no points, no spending")
	p.points = 99
	for i in 30:
		Skills.spend(save, "sense")
	_check(Skills.level(save, "sense") == Skills.max_level("sense") and Skills.sensed(save).size() == FishCatalog.entries().size(), "Fish sense stops at its cap: every fish known (%d)" % Skills.sensed(save).size())
	_check(Skills.forecast_days(save) == 10 and Skills.forecast(save, "Triangle").size() == 10, "and the weather ten days ahead")

	# Where and when.
	var lake := Skills.sense_at(save, "Flatland", "lake")
	var ids: Array = lake.night.map(func(f): return str(f.id))
	_check(ids.has("fihi") and ids.has("hash_fihi") and ids.has("karkoi") and not ids.has("magatum"), "at Lukewarm Lake by night: the Fihi and its Hash, the Karkoi (back since the lore widened its waters, #893), no sea fish")
	_check(not lake.day.map(func(f): return str(f.id)).has("hash_fihi"), "no Hash fish by day")
	_check(Skills.sense_at(save, "Gandew").day.is_empty(), "nothing to sense where there's no water")
	_check(Skills.describe(FishCatalog.entry("fihi")).contains("Lukewarm Lake") and Skills.describe(FishCatalog.entry("sabala")).contains("Sanbi") and Skills.describe(FishCatalog.entry("magatum")).contains("by day"), "the Journal's line says where and when")

	# The Sinoi screen's words take their numbers from skills.json.
	var cfg: Dictionary = Skills.config().get("skills", {})
	_check(Skills.energy_per_point() == int(cfg.energy.per_point) and is_equal_approx(Skills.barter_market(), float(cfg.barter.market)) and is_equal_approx(Skills.barter_loan(), float(cfg.barter.loan)), "per-point numbers come from skills.json")
	var screen: Control = load("res://scenes/sinoi.tscn").instantiate()
	screen.set("_save", save)
	screen.set("_head", VBoxContainer.new())
	screen.set("_list", ListPair.new())   # upright: everything in one list
	screen.call("_build")
	var words := []
	for label in (screen.get("_list") as Node).find_children("*", "Label", true, false):
		words.append(label.text)
	var all := " | ".join(words)
	_check(all.contains("A fish is %d XP, a Hash fish %d." % [Skills.xp_for({}), Skills.xp_for({"hash_of": ""})]), "the XP line uses skills.json: %s" % all)
	_check(all.contains("a point: +%d%%, -%d%%" % [roundi(Skills.barter_market() * 100.0), roundi(Skills.barter_loan() * 100.0)]), "the Bartering line uses skills.json")
	screen.get("_head").free()
	screen.get("_list").free()
	screen.free()

	# Hash sense (issue #254): the band of the place's waters, the commonest.
	_check(Skills.hash_sense(save, "Fuhrair") == 2 and Skills.hash_sense(save, "Tastyleaf") == 2 and Skills.hash_sense(save, "Sanbi") == 4 and Skills.hash_sense(save, "Sweetlake") == 5, "Hash sense: the water's band (%d %d %d %d)" % [Skills.hash_sense(save, "Fuhrair"), Skills.hash_sense(save, "Tastyleaf"), Skills.hash_sense(save, "Sanbi"), Skills.hash_sense(save, "Sweetlake")])
	_check(Waters.band("Waterfall", "river") == 0, "Hash sense: none in Fost Run")
	_check(Skills.hash_sense(save, "Waterfall") == Waters.band("Waterfall", "lake"), "Waterfall's Upper Docks bring the Tolerideme Sea's (#848)")
	_check(Skills.hash_sense(save, "Aldemeri") == -1, "Hash sense: nothing where nobody fishes")
	var said := {}
	for b in range(0, 6):
		said[Skills.hash_text(b)] = true
	_check(said.size() == 6, "Hash sense: a sentence for each band")

	# Energy after sleep follows the skill.
	save.play.energy = 0
	Trip.sleep(save)
	_check(int(save.play.energy) == Skills.max_energy(save), "sleep refills to the skilled maximum")
	_check(Market.price({"fish": "karkoi", "value": 20}, "Sanbi", 1, 1.5) > Market.price({"fish": "karkoi", "value": 20}, "Sanbi", 1), "bartering raises market prices")

	if _failures == 0:
		print("All skill tests passed.")
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		print("  FAIL ", label)
