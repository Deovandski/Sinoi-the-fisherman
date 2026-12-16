extends SceneTree
## Storing balls with Forway (issue #270): stored at once, 0.5% a day, out in
## two days at the embassy it was asked at; road events only take what he
## carries; the stranger's blood contract comes back three times over or
## never.
##   godot --headless --path game -s res://tests/test_bank.gd

const SaveManagerScript := preload("res://scripts/autoload/save_manager.gd")

var _failures := 0


func _init() -> void:
	_test_store()
	_test_interest()
	_test_take_out()
	_test_road_takes_only_carried()
	_test_stranger()
	if _failures == 0:
		print("BANK OK")
	quit(1 if _failures > 0 else 0)


func _save(pearls := 100) -> Dictionary:
	var save: Dictionary = SaveManagerScript.default_data()
	save.pearls = pearls
	return save


func _test_store() -> void:
	var save := _save(100)
	_check(Bank.stored(save) == 0, "a new game has nothing stored")
	_check(Bank.deposit(save, 30) == 30 and int(save.pearls) == 70 and Bank.stored(save) == 30, "storing 30 takes it from the purse at once")
	_check(Bank.deposit(save, 500) == 70 and int(save.pearls) == 0 and Bank.stored(save) == 100, "storing more than he has stores what he has")
	_check(Bank.deposit(save, 10) == 0, "nothing to store with an empty purse")
	var old := _save(20)
	old.play.erase("bank")
	_check(Bank.deposit(old, -1) == 20 and Bank.stored(old) == 20, "an older save without a bank gets one (store all)")


func _test_interest() -> void:
	var save := _save(0)
	Bank.deposit(save, 0)
	save.pearls = 200
	Bank.deposit(save, 200)
	_check(is_equal_approx(Bank.rate(), 0.005) and Bank.rate_text() == "0.5%", "0.5% a day (Deo)")
	for d in 10:
		Trip.dawn(save)
	_check(Bank.stored(save) == floori(200.0 * pow(1.005, 10)), "ten days later: %d (200 x 1.005^10)" % Bank.stored(save))


func _test_take_out() -> void:
	var save := _save(100)
	Bank.deposit(save, 100)
	var day := int(save.play.day)
	_check(Bank.withdraw(save, 40, "Sanbi") == 40 and Bank.stored(save) == 60, "asking for 40 takes it out of what's stored")
	_check(int(save.pearls) == 0 and Bank.ready_at(save, "Sanbi") == 0, "but it isn't in his purse yet")
	# A Winga to Forway and back (issue #680): 6 circles each way at 2 a day.
	var wait := Bank.wait_days("Sanbi")
	_check(wait == Winga.round_trip("Sanbi", "Forway") and wait == 6 and int((Bank.waiting_at(save, "Sanbi")[0] as Dictionary).ready) == day + wait, "at Sanbi it's ready once a Winga has been to Forway and back (6 days)")
	_check(Bank.wait_days("Forway") == 1, "at Forway itself, a day (Forway crosschecks)")
	for i in wait - 1:
		Trip.dawn(save)
	_check(Bank.ready_at(save, "Sanbi") == 0, "not a night before")
	Trip.dawn(save)
	_check(Bank.ready_at(save, "Sanbi") == 40 and Bank.ready_at(save, "Forway") == 0, "then at Sanbi only")
	_check(Bank.waiting_elsewhere(save, "Forway").size() == 1, "Forway's embassy says it waits at Sanbi")
	_check(Bank.collect(save, "Forway") == 0, "it can't be collected at Forway")
	_check(Bank.collect(save, "Sanbi") == 40 and int(save.pearls) == 40 and Bank.state(save).out.is_empty(), "collected at Sanbi")
	_check(Bank.withdraw(save, -1, "Sanbi") == floori(60.0 * pow(1.005, wait)), "take out all")
	_check(Bank.stored(save) == 0, "nothing left stored")


func _test_road_takes_only_carried() -> void:
	var save := _save(100)
	Bank.deposit(save, 80)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	RoadEvents.apply(save, {"pearls_pct": 0.5, "min": 10}, rng)
	_check(int(save.pearls) == 10 and Bank.stored(save) == 80, "bandits take half of what he carries, nothing stored")
	RoadEvents.apply(save, {"pearls": -50}, rng)
	_check(int(save.pearls) == 0 and Bank.stored(save) == 80, "or all he carries, never more")


func _test_stranger() -> void:
	_check(not RoadEvents.event("stranger_loan").is_empty(), "the stranger's offer is a road event")
	var rng := RandomNumberGenerator.new()
	var kept := 0
	var broken := 0
	for seed in 60:
		rng.seed = seed
		var save := _save(100)
		var lines := RoadEvents.apply(save, {"lend": 1}, rng)
		var lent := int(lines[0].amount)
		_check(str(lines[0].what) == "lent" and lent >= 10 and lent <= 25 and int(save.pearls) == 100 - lent, "lends 10-25%% of what he carries (%d)" % lent)
		var due := int(lines[0].due)
		while int(save.play.day) < due:
			_check(Bank.repaid(save) == 0, "nothing comes back before it's due")
			Trip.dawn(save)
		if Bank.repaid(save) > 0:
			kept += 1
			_check(Bank.repaid(save) == lent * 3, "kept: three times over")
			var before := int(save.pearls)   # less the nights' keep for Itanema (#839)
			_check(Bank.collect_repaid(save) == lent * 3 and int(save.pearls) == before + lent * 3, "collected at an embassy")
		else:
			broken += 1
			_check(Bank.take_broken(save) == [lent] and Bank.take_broken(save).is_empty(), "never returned: told once")
	_check(kept > 10 and kept < 30, "about 1 in 3 come back (%d of 60)" % kept)
	var poor := _save(3)
	var lines := RoadEvents.apply(poor, {"lend": 1}, rng)
	_check(str(lines[0].what) == "nothing" and int(poor.pearls) == 3, "too little on him: nothing lent")


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: " + what)
