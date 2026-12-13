extends SceneTree
## Forway calls in the debt (issue #327): a warning at 2x what he borrowed or
## 15 days unpaid, a default at 3x or 30 days; at the default his hearts go,
## his belongings are seized at half value and his purse and stored balls at
## full value, the interest stops and Forway takes 90% of every sale; paid
## off, his badge is clear but Forway never lends to him again. It never ends
## the game.
##   godot --headless --path game -s res://tests/test_forway_debt.gd

const SaveManagerScript := preload("res://scripts/autoload/save_manager.gd")

var _failures := 0


func _init() -> void:
	_test_warning_by_days()
	_test_warning_by_ratio()
	_test_payment_resets()
	_test_default_by_days()
	_test_seizure()
	_test_after_default()
	_test_paid_off()
	_test_covered_at_once()
	_test_older_save()
	if _failures == 0:
		print("FORWAY DEBT OK")
	quit(1 if _failures > 0 else 0)


func _save(pearls := 0) -> Dictionary:
	var save: Dictionary = SaveManagerScript.default_data()
	save.pearls = pearls
	save.play.day = 10
	save.location = "Forway"   # Forway's letters land the same night here (issue #680)
	return save


## Borrows `amount` and spends it, so the purse holds `left`.
func _borrowed(amount := 200, left := 0) -> Dictionary:
	var save := _save(0)
	Loans.borrow_forway(save, amount)
	save.pearls = left
	return save


func _nights(save: Dictionary, n: int) -> void:
	for i in n:
		save.play.day = int(save.play.day) + 1
		Loans.overnight(save, 0.99)


func _test_warning_by_days() -> void:
	var save := _borrowed()
	var r := ForwayDebt.rules()
	_check(ForwayDebt.state(save) == "" and ForwayDebt.days_left(save) == int(r.default_days), "a new loan: no trouble, 30 days to pay something")
	_nights(save, int(r.warn_days) - 1)
	_check(ForwayDebt.state(save) == "", "14 days unpaid: no notice yet")
	_nights(save, 1)
	_check(ForwayDebt.state(save) == ForwayDebt.WARNED and ForwayDebt.notice(save) == "warning", "15 days unpaid: Forway's notice")
	ForwayDebt.clear_notice(save)
	_nights(save, 1)
	_check(ForwayDebt.notice(save) == "", "the notice comes once")
	_check(ForwayDebt.limit(save) == 600, "it calls in at 3x what he borrowed")


func _test_warning_by_ratio() -> void:
	var save := _borrowed()
	Loans.loans(save).forway.owed = 400.0
	_nights(save, 1)
	_check(ForwayDebt.state(save) == ForwayDebt.WARNED, "owing 2x what he borrowed: Forway's notice, whatever the days")
	var big := _borrowed()
	Loans.loans(big).forway.owed = 600.0
	_nights(big, 1)
	_check(ForwayDebt.in_default(big), "owing 3x: Forway calls it in, whatever the days")


func _test_payment_resets() -> void:
	var save := _borrowed(200, 5)
	_nights(save, 20)
	_check(ForwayDebt.state(save) == ForwayDebt.WARNED, "warned after 20 days unpaid")
	Loans.pay_forway(save, 1)
	_check(ForwayDebt.state(save) == "" and ForwayDebt.days_unpaid(save) == 0, "a single pearl paid: the warning lifts and the clock starts again")
	var sold := _borrowed()
	_nights(sold, 20)
	var split := Loans.garnish(sold, 100)
	_check(int(split.forway) == 70 and ForwayDebt.state(sold) == "", "a sale's share counts as a payment")


func _test_default_by_days() -> void:
	var save := _borrowed()
	var r := ForwayDebt.rules()
	_nights(save, int(r.default_days) - 1)
	_check(not ForwayDebt.in_default(save), "29 days unpaid: not yet")
	_nights(save, 1)
	_check(ForwayDebt.in_default(save) and ForwayDebt.notice(save) == "default", "30 days unpaid: Forway calls it in")


func _gear_ids() -> Array:
	var starter := str(Gear.starter().get("id", ""))
	var ids := []
	for e in Gear.all():
		var id := str(e.get("id", ""))
		if id != starter and int(e.get("pearls", 0)) > 0 and Gear.kind_of(id) in ["rod", "reel"]:
			ids.append(id)
	return ids


func _test_seizure() -> void:
	var save := _borrowed(200, 50)
	Loans.loans(save).forway.owed = 100000.0   # far more than he has
	save.play.hearts = {"sanbi": 3, "freeish": 1}
	var rich := 1000000
	save.pearls = rich
	var rod := ""
	for id in _gear_ids():
		if Gear.kind_of(str(id)) == "rod":
			rod = str(id)
			break
	_check(rod != "" and Gear.buy(save, rod) == "", "he bought a better rod")
	var bag: Dictionary = Bags.all()[1]
	_check(Bags.buy(save, str(bag.id)), "and a bigger bag")
	Egua.give(save, "child")
	save.play.trinkets = {"winga_feather": 2}
	Bank.deposit(save, 300)
	save.pearls = 50
	var rod_price := int(Gear.entry(rod).get("pearls", 0))
	var expect_worth := int(rod_price * 0.5) + int(int(bag.get("pearls", 0)) * 0.5) + Egua.sell_price(save) + int(Roundies.trinket("winga_feather").pearls * 0.5) * 2
	var taken := ForwayDebt.call_in(save)
	_check(bool(taken.hearts) and (save.play.hearts as Dictionary).is_empty(), "his hearts with every market are gone")
	_check(int(taken.gear) == 1, "his better rod is seized")
	var has_starter := false
	for p in Bags.backpack(save.play).pieces:
		_check(str(p.item) != rod, "the seized rod is out of his backpack")
		if str(p.item) == str(Gear.starter().id):
			has_starter = true
	_check(has_starter, "he keeps a rod to fish with")
	_check(not Egua.owns(save) and str(taken.egua) == "child", "his Egua is taken")
	_check(str(Bags.current(save.play).id) == str(Bags.all()[0].id) and str(taken.bag) == str(bag.name), "he's back to the first bag")
	_check((save.play.trinkets as Dictionary).is_empty() and int(taken.trinkets) == 2, "his trinkets are taken")
	_check(int(taken.worth) == expect_worth, "belongings count at half value (%d, expected %d)" % [int(taken.worth), expect_worth])
	_check(int(save.pearls) == 0 and int(taken.purse) == 50, "his purse pays at full value")
	_check(Bank.stored(save) == 0 and int(taken.stored) == 300, "and so does what he stored with Forway")
	var expect_owed := ceili(100000.0 - 50 - 300 - expect_worth)
	_check(absi(Loans.forway_owed(save) - expect_owed) <= 1, "what they took comes off the debt")
	_check(ForwayDebt.seized(save) == taken, "the notice reads what was taken")


func _test_after_default() -> void:
	var save := _borrowed()
	Loans.loans(save).forway.owed = 600.0
	_nights(save, 1)
	var owed := Loans.forway_owed(save)
	_nights(save, 5)
	_check(Loans.forway_owed(save) == owed, "the interest stops at the default")
	_check(is_equal_approx(Loans.garnish_share(save), 0.9), "Forway takes 90% of every sale")
	var split := Loans.garnish(save, 100)
	_check(int(split.forway) == 90 and int(split.kept) == 10, "a 100 pearl sale: 90 to Forway")
	_check(not Loans.can_borrow_forway(save), "no new loan while he owes it")
	Loans.loans(save).threatened = int(save.play.day)
	Loans.loans(save).sharks["sanbi"] = {"owed": 500.0, "due_day": 1, "late": 5}
	_check(not Loans.can_borrow_to_pay(save), "and none to pay the sharks")
	_check(not bool(save.play.get("game_over", false)), "the default never ends the game")


func _test_paid_off() -> void:
	var save := _borrowed()
	Loans.loans(save).forway.owed = 600.0
	_nights(save, 1)
	ForwayDebt.clear_notice(save)
	save.pearls = 100000
	Loans.pay_forway(save)
	_check(Loans.forway_owed(save) == 0 and ForwayDebt.notice(save) == "paid", "paid off: \"Contract fulfilled\"")
	_check(ForwayDebt.state(save) == ForwayDebt.BANNED and not ForwayDebt.in_default(save), "his badge is clear")
	_check(not Loans.can_borrow_forway(save), "but Forway never lends to him again")
	_check(is_equal_approx(Loans.garnish_share(save), 0.7), "and sales are his again")
	var good := _borrowed()
	good.pearls = 5000
	Loans.pay_forway(good)
	_check(ForwayDebt.state(good) == "" and ForwayDebt.notice(good) == "" and Loans.can_borrow_forway(good), "a loan paid off in time: no harm done")


func _test_covered_at_once() -> void:
	var save := _borrowed(200, 0)
	Loans.loans(save).forway.owed = 600.0
	Bank.deposit(save, 0)
	save.pearls = 5000
	_nights(save, 1)
	_check(Loans.forway_owed(save) == 0 and int(save.pearls) > 0, "his purse covered it: the debt is gone")
	_check(ForwayDebt.notice(save) == "default" and int(ForwayDebt.seized(save).purse) > 0, "the notice still says what was taken")
	_check(not Loans.can_borrow_forway(save), "and Forway won't lend to him again")


func _test_older_save() -> void:
	var save := _save(0)
	Loans.loans(save).forway = {"owed": 1000.0, "since_day": 1}
	_check(is_equal_approx(ForwayDebt.borrowed(save), 1000.0) and ForwayDebt.last_paid(save) == 1, "an older loan counts what it owed and the day it began")


func _check(condition: bool, label: String) -> void:
	if condition:
		print("  ok   ", label)
	else:
		_failures += 1
		print("  FAIL ", label)
