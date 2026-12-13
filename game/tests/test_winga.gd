extends SceneTree
## Winga mail takes real time (issue #680): two road circles a day, to a
## loan shark's home and back, to Forway and back for stored balls, and
## Forway's notices flying to where Sinoi is. And the loan sharks taking over
## each other's debts, until they organize.

const SaveManagerScript := preload("res://scripts/autoload/save_manager.gd")

var _failures := 0


func _init() -> void:
	_test_flight()
	_test_pleas()
	_test_forway_letter()
	_test_deals()
	_test_organize()
	if _failures == 0:
		print("WINGA OK")
	quit(1 if _failures > 0 else 0)


func _save() -> Dictionary:
	var save: Dictionary = SaveManagerScript.default_data()
	save.play.day = 10
	save.location = "Forway"
	return save


func _test_flight() -> void:
	_check(Winga.circles("Forway", "Sanbi") == 6, "Forway to Sanbi is 6 road circles")
	_check(Winga.days("Forway", "Sanbi") == 3, "a Winga flies it in 3 days (half the circles, Deovandski)")
	_check(Winga.round_trip("Forway", "Sanbi") == 6, "there and back: 6 days")
	_check(Winga.days("Sanbi", "Sanbi") == 0 and Winga.round_trip("Sanbi", "Sanbi") == 1, "in the same place: a day for the answer")
	_check(Winga.days("Flatland", "Waterfall") == ceili(Winga.circles("Flatland", "Waterfall") / 2.0), "odd circles round up to a whole day")
	_check(Winga.circles("Forway", "Gandew") > 0, "a Winga flies where Sinoi won't go (Gandew)")


func _test_pleas() -> void:
	_check(Loans.shark_home("sanbi") == "Sanbi" and Loans.shark_home("gandew") == "Gandew", "a shark lives in his region's capital")
	_check(Loans.reply_days("Forway", "sanbi") == 6, "a plea from Forway to Sanbi's shark: 6 days, not 1 (Deovandski)")
	_check(Loans.reply_days("Sanbi", "sanbi") == 1, "from Sanbi itself: the next day")
	_check(Loans.reply_days("SweetLake", "tolerideme") > 30, "from across the map it's slow, and that's fine (Deovandski)")


func _test_forway_letter() -> void:
	var save := _save()
	save.location = "Sanbi"
	Loans.borrow_forway(save, 200)
	save.pearls = 0
	Loans.loans(save).forway.owed = 400.0   # 2x: Forway sends its warning
	save.play.day = 11
	_check(ForwayDebt.check(save) == "" and ForwayDebt.letter(save).get("kind", "") == "warning", "Forway's warning is on its way to Sanbi")
	_check(int(ForwayDebt.letter(save).arrives) == 11 + Winga.days("Forway", "Sanbi"), "it lands when the Winga gets there")
	save.play.day = 13
	_check(ForwayDebt.check(save) == "", "not before")
	save.play.day = 14
	_check(ForwayDebt.check(save) == "warning" and ForwayDebt.notice(save) == "warning", "then the notice comes")
	var paid := _save()
	paid.location = "Sanbi"
	Loans.borrow_forway(paid, 200)
	paid.pearls = 300
	Loans.loans(paid).forway.owed = 400.0
	ForwayDebt.check(paid)
	Loans.pay_forway(paid, 300)
	ForwayDebt.check(paid)
	_check(ForwayDebt.letter(paid).is_empty(), "paid before it landed: Forway's crosscheck drops the letter")
	var here := _save()
	Loans.borrow_forway(here, 200)
	Loans.loans(here).forway.owed = 400.0
	_check(ForwayDebt.check(here) == "warning", "at Forway it comes the same night")


func _owe(save: Dictionary, region: String, amount: float) -> void:
	Loans.loans(save).sharks[region] = {"owed": amount, "due_day": int(save.play.day) + 5, "late": 0}


func _test_deals() -> void:
	var save := _save()
	_owe(save, "freeish", 500.0)
	_check(Loans.deals_offered(save, "sanbi") == ["freeish"], "Sanbi's shark offers to take over Freeish's debt")
	_check(Loans.deal_price(save, "freeish") == 400, "Freeish takes 20% less")
	_check(Loans.make_deal(save, "sanbi", "freeish") == 400, "the deal")
	_check(not Loans.loans(save).sharks.has("freeish") and Loans.shark_owed(save, "sanbi") == 400, "Freeish is square; he owes Sanbi's shark 400")
	_check(Loans.days_left(save, "sanbi") == int(Loans.config().sharks.days), "due in the usual days from today")
	_check(Loans.deals_offered(save, "sanbi").is_empty(), "a shark he owes makes no deal")
	_check(not Loans.can_deal(save, "tolerideme", "tolerideme"), "no deal with himself")


func _test_organize() -> void:
	var save := _save()
	_owe(save, "freeish", 500.0)
	_owe(save, "gandew", 300.0)
	var need := 0
	var deals := 0
	# Deal until they organize: the hidden count is 2 or 3.
	for pair in [["sanbi", "freeish"], ["tolerideme", "gandew"], ["freeish", "sanbi"], ["gandew", "tolerideme"]]:
		if Loans.united(save):
			break
		if Loans.make_deal(save, str(pair[0]), str(pair[1])) > 0:
			deals += 1
		if need == 0:
			need = Loans.organize_at(save)
	_check(need == 2 or need == 3, "they organize after 2 or 3 deals (Deovandski: \"about 2/3\")")
	_check(Loans.united(save) and deals == need, "after that many deals, they talk")
	_check(Loans.loans(save).sharks.size() == 1 and Loans.united_notice(save), "every shark debt is one now, and the map will say so")
	var total := Loans.shark_total(save)
	for region in Loans.shark_regions():
		_check(Loans.shark_owed(save, str(region)) == total, "%s's shark collects the whole of it" % region)
	_check(not Loans.can_borrow_shark(save, "sanbi") and Loans.deals_offered(save, "sanbi").is_empty(), "no more loans or deals")
	_check(Loans.yes_chance(save, "freeish") == 0.0, "every plea gets a no")
	save.play.day = 100
	var plain := _save()
	plain.play.day = 100
	_owe(plain, "sanbi", float(total))
	Loans.loans(plain).sharks.sanbi.due_day = int(Loans.shark_loan(save, "sanbi").due_day)
	_check(Loans.danger_score(save) > Loans.danger_score(plain), "and they're all after him: the danger counts more")
	save.pearls = total + 5
	_check(Loans.pay_shark(save, "gandew") == total and not Loans.united(save) and Loans.shark_total(save) == 0, "paid at any shark, the one debt is gone")


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: " + what)
