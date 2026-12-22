extends SceneTree
## Faction standing (issue #969): Forway, the Blue Wozens and the Cruros, in
## hearts; earned by road choices; a patrol that waves him through, a
## smaller Wozen donation, a better Cruro trade on the road; the Cruros'
## standing is the Cruro hearts of #959; Forway loans paid in time or called in.
##   godot --headless --path game -s res://tests/test_factions.gd

const SaveManagerScript := preload("res://scripts/autoload/save_manager.gd")
var _failures := 0


func _initialize() -> void:
	await process_frame
	_test_earning()
	_test_patrol()
	_test_wozens()
	_test_cruros()
	_test_forway_loans()
	print("FACTIONS: %s (%d failures)" % ["OK" if _failures == 0 else "FAILED", _failures])
	quit(1 if _failures > 0 else 0)


func _save() -> Dictionary:
	var save: Dictionary = SaveManagerScript.new().default_data()
	save.play = Trip.new_play()
	return save


func _choice(event_id: String, k: int) -> Dictionary:
	return RoadEvents.event(event_id).choices[k]


func _test_earning() -> void:
	var save := _save()
	for who in Factions.who():
		_check(Factions.hearts(save, who) == 0, "no standing with %s to start" % who)
	var per := int(Factions.rules().per_heart)
	for n in per:
		Factions.chose(save, _choice("blue_wozens", 0))   # Pay them
	_check(Factions.hearts(save, "wozens") == 1, "paying the Wozens %d times: a heart" % per)
	Factions.chose(save, _choice("blue_wozens", 1), true)   # ran and got away
	_check(Factions.points(save, "wozens") == per - 1, "running from them costs a point")
	Factions.chose(save, _choice("blue_wozens", 1), false)
	_check(Factions.points(save, "wozens") == per - 1, "a failed run costs nothing more")
	for n in 100:
		Factions.chose(save, _choice("forway_patrol", 1))   # Give them a fish
	_check(Factions.hearts(save, "forway") == Factions.max_hearts("forway"), "never past the last heart")


func _test_patrol() -> void:
	var save := _save()
	var e := RoadEvents.event("forway_patrol")
	_check(Factions.dress(save, e, e.choices).size() == (e.choices as Array).size(), "a stranger: the usual choices")
	save.play.standing = {"forway": int(Factions.rules().per_heart) * int(Factions.rules().forway_wave)}
	var dressed := Factions.dress(save, e, e.choices)
	_check(dressed.size() == (e.choices as Array).size() + 1 and (dressed[0].do as Dictionary).is_empty(), "trusted: a patrol waves him through, first")
	_check((e.choices as Array).size() == 2, "the data itself is untouched")


func _test_wozens() -> void:
	var save := _save()
	var e := RoadEvents.event("blue_wozens")
	var base := float(Factions.dress(save, e, e.choices)[0].do.pearls_pct)
	save.play.standing = {"wozens": int(Factions.rules().per_heart) * 2}
	var two := float(Factions.dress(save, e, e.choices)[0].do.pearls_pct)
	_check(two < base, "two hearts: a smaller donation (%.3f < %.3f)" % [two, base])
	save.play.standing = {"wozens": 999}
	var most := float(Factions.dress(save, e, e.choices)[0].do.pearls_pct)
	_check(most >= base * float(Factions.rules().toll_floor) - 0.0001, "never under the floor")
	_check(float(e.choices[0].do.pearls_pct) == base, "the data itself is untouched")


func _test_cruros() -> void:
	var save := _save()
	var e := RoadEvents.event("cruro_hunters")
	var base := int(Factions.dress(save, e, e.choices)[0].do.pearls)
	Factions.chose(save, _choice("cruro_hunters", 0))
	_check(Barter.points(save, "Cruro") > 0, "a road trade counts with the Cruro hearts")
	save.play.cruro_hearts = {"Cruro": 400}
	_check(Factions.hearts(save, "cruros") == 4, "the Cruros' standing is their hearts")
	_check(int(Factions.dress(save, e, e.choices)[0].do.pearls) == base + 4 * int(Factions.rules().cruro_trade), "they pay more for a fish")


# Forway's loans count (Deovandski, on #982): paid off in time, a heart's
# worth; called in, two hearts' worth gone; paid after a default, nothing.
func _test_forway_loans() -> void:
	var save := _save()
	var amount: int = Loans.forway_amounts()[0]
	_check(Loans.borrow_forway(save, amount), "borrowed from Forway")
	save.pearls = amount * 2
	Loans.pay_forway(save)
	_check(Loans.forway_owed(save) == 0 and Factions.points(save, "forway") == 0, "borrowed and paid back the same day: nothing earned")
	_check(Loans.borrow_forway(save, amount), "borrowed again")
	save.play.day = int(save.play.get("day", 1)) + 1
	save.pearls = amount * 2
	Loans.pay_forway(save)
	_check(Loans.forway_owed(save) == 0, "paid it all back the next day")
	var repaid := int(Factions.rules().forway_repaid)
	_check(Factions.points(save, "forway") == repaid, "a loan paid off in time earns standing")
	_check(Loans.borrow_forway(save, amount), "borrowed again")
	ForwayDebt.call_in(save)
	_check(Factions.points(save, "forway") == maxi(repaid + int(Factions.rules().forway_default), 0), "Forway calling the debt in costs it")
	save.pearls = 100000
	Loans.pay_forway(save)
	_check(Loans.forway_owed(save) == 0, "paid off after the default")
	_check(Factions.points(save, "forway") == maxi(repaid + int(Factions.rules().forway_default), 0), "paid after a default: nothing back")


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: ", what)
