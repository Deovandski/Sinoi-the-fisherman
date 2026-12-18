extends SceneTree
## Sinoi's Steen habit (issue #435): a bundle each morning by himself,
## stages for the days without, a plateau from day 7, back to normal when he
## chews again, and a price that grows with the road from Sanbi.

const SaveManagerScript := preload("res://scripts/autoload/save_manager.gd")

var _failures := 0


func _init() -> void:
	_test_new_game()
	_test_mornings()
	_test_stages()
	_test_effects()
	_test_prices()
	_test_market_counter()
	_test_chew_at_once()
	_test_lines()
	await process_frame   # the stage needs the tree
	_test_shake()
	if _failures == 0:
		print("STEEN OK")
	quit(1 if _failures > 0 else 0)


func _test_new_game() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	_check(Steen.sticks(save) == int(Steen.config().start_sticks), "a new game starts with %d bundles" % Steen.sticks(save))
	_check(Steen.without(save) == 0 and Steen.stage_id(save) == "calm", "he chewed this morning")
	# An older save without the habit gets one (no migrations before 1.0).
	var old: Dictionary = SaveManagerScript.default_data()
	old.play.erase("steen")
	_check(Steen.sticks(old) == int(Steen.config().start_sticks), "a save without it gets a new habit")


func _test_mornings() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	save.play.steen = {"sticks": 2, "without": 0}
	_check(Steen.morning(save) and Steen.sticks(save) == 1, "he chews one by himself")
	_check(Steen.morning(save) and Steen.sticks(save) == 0, "and the last one")
	_check(not Steen.morning(save) and Steen.without(save) == 1, "then a day without")
	Trip.sleep(save)
	_check(Steen.without(save) == 2, "sleeping is a morning: two days without")
	_check(Steen.add(save, 3) and Steen.without(save) == 0 and Steen.sticks(save) == 2, "chewing again brings him back at once: he chews one the moment he has it (issue #488)")
	Trip.sleep(save)
	_check(Steen.without(save) == 0 and Steen.sticks(save) == 1, "and the next morning's as usual")


func _test_stages() -> void:
	var want := {0: "calm", 1: "missing", 2: "itchy", 3: "itchy", 4: "craving", 6: "craving", 7: "withdrawn", 30: "withdrawn", 400: "withdrawn"}
	for days in want:
		_check(str(Steen.stage_for(days).id) == want[days], "%d days without: %s" % [days, want[days]])
	_check(Steen.stage_for(30) == Steen.stage_for(7), "it stops growing on day 7 (a plateau)")


func _test_effects() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	save.play.steen = {"sticks": 0, "without": 0}
	_check(Steen.difficulty(save) == 0.0 and Steen.energy_cut(save) == 0 and Steen.market_cut(save) == 0.0, "calm: nothing")
	var market := Skills.market_bonus(save)
	save.play.steen.without = 1
	_check(not Steen.is_suffering(save) and Steen.moment(save) == "steen_out", "the first day: only grumbling")
	save.play.steen.without = 2
	_check(Steen.difficulty(save) > 0.0 and Steen.energy_cut(save) == 0, "itchy: harder fights")
	save.play.steen.without = 5
	_check(Steen.difficulty(save) > Steen.stage_for(2).difficulty and Steen.energy_cut(save) > 0, "craving: harder still, and bad sleep")
	_check(Steen.rested(save, 6) == 6 - Steen.energy_cut(save) and Steen.rested(save, 1) == 1, "bad sleep never leaves him with no energy")
	save.play.steen.without = 9
	_check(Skills.market_bonus(save) < market, "withdrawn: markets pay less")
	# A night at an inn while craving.
	save.location = "Forway"
	save.pearls = 100
	save.play.steen = {"sticks": 0, "without": 4}
	var before := int(save.play.get("energy", 0))
	Inn.stay(save, "amethyst")
	var night := Inn.wake_energy("amethyst", Skills.max_energy(save), before)
	_check(int(save.play.energy) == night - Steen.energy_cut(save), "an inn's night, less the bad sleep (%d of %d)" % [int(save.play.energy), night])


func _test_prices() -> void:
	_check(Steen.price("Sanbi") == 3, "3 pearls a bundle in Sanbi (Deovandski)")
	_check(Steen.price("Triangle") == 3 and Steen.price("Forway") == 3, "the same in the rest of the Sanbi region")
	_check(Steen.price("Tolerideme") > 3, "more in Tolerideme (%d)" % Steen.price("Tolerideme"))
	_check(Steen.price("Freeish") == 3 and Steen.price("Deltacross") == 3, "3 in the Freeish region too (World Lore P8, #893)")
	_check(Steen.price("Flatland") > Steen.price("Tolerideme"), "more still in the Gandew region, where it's carried (Flatland %d)" % Steen.price("Flatland"))
	for p in Travel.places():
		var id := str(p.id)
		if Market.has_market(id) and not Travel.off_limits(id):
			_check(Steen.freight_circles(id) >= 0, "%s: a road from Sanbi's region" % id)


func _test_market_counter() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	save.location = "Freeish"
	save.pearls = 100
	var sticks := Steen.sticks(save)
	var counter := MarketCounter.new(save, "Freeish")
	counter.pick_steen(7)
	_check(counter.cost() == 7 * Steen.price("Freeish") and counter.pending(), "a week of Steen on the counter")
	counter.pick_steen(-2)
	_check(counter.steen == 5, "taking some back")
	var out := counter.deal()
	_check(not out.is_empty() and Steen.sticks(save) == sticks + 5 and int(save.pearls) == 100 - 5 * Steen.price("Freeish"), "bought: 5 more bundles")
	_check(counter.steen == 0, "the counter is cleared")
	save.pearls = 1
	counter.pick_steen(1)
	_check(not counter.can_afford(), "no money, no Steen")


## Bought while itchy, he chews one at once (issue #488); calm, he keeps it.
func _test_chew_at_once() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	save.location = "Freeish"
	save.pearls = 100
	save.play.steen = {"sticks": 0, "without": 3}
	_check(Steen.stage_id(save) == "itchy", "three days without: itchy")
	var counter := MarketCounter.new(save, "Freeish")
	counter.pick_steen(2)
	var out := counter.deal()
	_check(bool(out.get("chewed", false)) and Steen.sticks(save) == 1 and Steen.without(save) == 0 and Steen.stage_id(save) == "calm", "buying Steen while itchy: he chews one at once and calms down")
	_check(Steen.difficulty(save) == 0.0 and Steen.market_cut(save) == 0.0, "and the itch's effects are gone")
	counter.pick_steen(1)
	out = counter.deal()
	_check(not bool(out.get("chewed", false)) and Steen.sticks(save) == 2, "calm, he keeps the next one for the morning")
	_check(not Steen.add(save, 0) and not Steen.chew_now(save), "nothing to chew when he's calm")


func _test_lines() -> void:
	var file := FileAccess.open("res://data/sinoi_lines.json", FileAccess.READ)
	var lines: Dictionary = JSON.parse_string(file.get_as_text()).lines
	for m in ["steen_out", "steen_itchy", "steen_bad"]:
		_check((lines.get(m, []) as Array).size() > 0, "he has mumbles for %s" % m)


func _check(ok: bool, what: String) -> void:
	if ok:
		print("  ok   ", what)
	else:
		_failures += 1
		print("  FAIL ", what)


## Shaky hands while he craves (issue #435): the stages' shake, and the box's
## picture jumping in bursts while the game still reads the real box.
func _test_shake() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	save.play.steen = {"sticks": 0, "without": 2}
	_check(Steen.shake(save) == 0, "itchy: steady hands")
	save.play.steen.without = 5
	_check(Steen.shake(save) == 1, "craving: a 1 px shake")
	save.play.steen.without = 9
	_check(Steen.shake(save) == 2, "withdrawn: a 2 px shake")
	var stage := FightStage.new()
	stage.size = Vector2(180, 274)
	root.add_child(stage)
	stage.play(FightCatalog.create("slide_guide", stage.pad_side(), {"seed": 1}, 0.5))
	stage.shake = 2
	var moved := false
	var widest := 0.0
	for i in 600:   # ten seconds: at least one burst
		stage._tremor(1.0 / 60.0)
		var off := stage.tremor_offset()
		moved = moved or off != Vector2.ZERO
		widest = maxf(widest, maxf(absf(off.x), absf(off.y)))
		if off != Vector2.ZERO:
			_check(stage.box_view().position == stage.box_rect().position + off, "only the picture moves; the box stays put")
			break
	_check(moved and widest <= 2.0, "the picture jumps within 2 px (%.0f)" % widest)
	stage.shake = 0
	stage._tremor(1.0 / 60.0)
	_check(stage.tremor_offset() == Vector2.ZERO, "steady again once he chews")
	AccessSettings.calm = true
	stage.shake = 2
	var calm_moved := false
	for i in 600:
		stage._tremor(1.0 / 60.0)
		calm_moved = calm_moved or stage.tremor_offset() != Vector2.ZERO
	_check(not calm_moved, "Reduce flashing and motion keeps it still")
	AccessSettings.calm = false
	stage.queue_free()
