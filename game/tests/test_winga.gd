extends SceneTree
## Winga mail takes real time (issue #680): two road circles a day, to a
## loan shark's home and back, to Forway and back for stored balls, and
## Forway's notices flying to where Sinoi is. And the loan sharks taking over
## each other's debts, until they organize.

const SaveManagerScript := preload("res://scripts/autoload/save_manager.gd")

var _failures := 0


func _init() -> void:
	_test_flight()
	_test_lore_days()
	_test_storms()
	_test_departure()
	_test_outpost()
	_test_waiting()
	_test_pleas()
	_test_forway_letter()
	_test_warning_first()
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
	_check(Winga.days("Forway", "Sanbi") == 3, "a Winga flies it in 3 days (half the circles, Deovandski)")
	_check(Winga.round_trip("Forway", "Sanbi") == 6, "there and back: 6 days")
	_check(Winga.days("Sanbi", "Sanbi") == 0 and Winga.round_trip("Sanbi", "Sanbi") == 1, "in the same place: a day for the answer")
	_check(Winga.days("Forway", "Tolerideme") == 5, "9 circles round up to 5 days")


## The days are the lore's, the same in every game (issue #1148): between every
## two towns with an embassy, both ways alike. Wingas follow the roads and the
## coast, never the open ocean, so some go round (issue #1153). Every other
## place has its mail at the nearest one.
func _test_lore_days() -> void:
	_check(Winga.days("Sanbi", "Triangle") == 8 and Winga.days("Freeish", "Triangle") == 17, "Triangle's letters go round by the coast: 8 days from Sanbi, not 5, and 17 from Freeish, not 7")
	_check(Winga.days("Wingarest", "Tastyleaf") == 5 and Winga.days("Sanbi", "Tastyleaf") == 10, "Tastyleaf's fly from Wingarest through Cruro: 5 days, and 10 from Sanbi (issue #1155)")
	_check(Winga.days("Old Fuhrair", "Flatland") == 1 and Winga.days("Old Fuhrair", "Forway") == 4, "Wingas fly straight to Old Fuhrair")
	var towns: Array = Winga.config().embassies
	_check(towns.size() == 17, "the lore's 17 towns with an embassy")
	for a in towns:
		_check(Loans.has_embassy(a) and Winga.office(a) == a, "%s has a Forway embassy and keeps its own mail" % a)
		for b in towns:
			if a == b:
				continue
			var n := Winga.days(a, b)
			_check(n >= 1 and n == Winga.days(b, a), "%s to %s: %d days, both ways" % [a, b, n])
	for p in Travel.places():
		_check(towns.has(Winga.office(str(p.id))) or str(p.id) == "Hifuna", "%s has its mail at %s" % [p.id, Winga.office(str(p.id))])
		_check(not Travel.is_village(str(p.id)) or not Loans.has_embassy(str(p.id)), "%s: no embassy in a village" % p.id)
	_check(Winga.office("Cruro") == "Tastyleaf" and Winga.office("Aldemeri") == "Sanbi", "Cruro's mail waits in Tastyleaf, Aldemeri's in Sanbi")
	_check(Winga.days("Forway", "Cruro") == Winga.days("Forway", "Tastyleaf"), "a letter for Cruro lands in Tastyleaf")
	_check(Winga.office("Nowhere") == "" and Winga.days("Sanbi", "Nowhere") == Winga.UNKNOWN, "past the map's edge there's no embassy")


## One Way Camp in Hifuna gets letters with no embassy there (HusbandOutWorld
## #600): it has its days, and nothing for Sinoi, who doesn't go.
func _test_outpost() -> void:
	_check(Winga.config().outposts == ["Hifuna"] and not Loans.has_embassy("Hifuna"), "Hifuna: an outpost, no embassy")
	_check(Winga.office("Hifuna") == "Hifuna" and Winga.days("Hifuna", "Wingarest") == 2 and Winga.days("Forway", "Hifuna") == 8, "its letters fly to it, by Wingarest")
	_check(Travel.places().all(func(p): return str(p.id) == "Hifuna" or Winga.office(str(p.id)) != "Hifuna"), "no other place's mail waits there")
	_check(Travel.off_limits("Hifuna"), "and Sinoi still won't go")


## The day's Wingas leave at Sunnulow; what's sent later leaves the next day
## (Deovandski, 2026-12-26, issue #1153). Where nothing flies, nothing waits.
func _test_departure() -> void:
	_check(Winga.leaves() == "Sunnulow" and TimeKeeper.hunks().any(func(h): return str(h.name) == Winga.leaves()), "Wingas leave at Sunnulow, a time of the Time Keeper's")
	for t in [[360.0, 0], [890.0, 0], [900.0, 0], [985.0, 0], [995.0, 1], [1200.0, 1], [60.0, 1], [350.0, 1]]:
		var save := _save()
		save.play.clock = float(t[0])
		var late := int(t[1])
		var at := TimeKeeper.name_at(float(t[0]))
		_check(Winga.wait(save, "Forway", "Sanbi") == late, "sent at %s (minute %d): waits %d day" % [at, int(t[0]), late])
		_check(Winga.wait(save, "Sanbi", "Sanbi") == 0, "at %s in the same town nothing flies" % at)
		save.pearls = 500
		Bank.deposit(save, 200)
		Bank.withdraw(save, 50, "Sanbi")
		Bank.withdraw(save, 50, "Forway")
		_check(int(Bank.state(save).out[0].ready) == Winga.answer_lands("Sanbi", "Forway", 10 + late) and int(Bank.state(save).out[1].ready) == 11, "at %s, balls asked for at Sanbi leave on day %d; at Forway they're ready in 1" % [at, 10 + late])
		_owe(save, "sanbi", 100.0)
		_check(int(Loans.send_plea(save, "sanbi", "Forway").get("arrives", 0)) == Winga.answer_lands("Forway", "Sanbi", 10 + late), "at %s, a plea leaves on day %d" % [at, 10 + late])
		_check(Loans.reply_days("Forway", "sanbi", save) == 6 + late, "and the screen says %d days" % (6 + late))
		var g := str((ItanemaCare.gifts_at("Forway")[0] as Dictionary).id)
		_check(ItanemaCare.send(save, g, "Forway") == Winga.lands("Forway", "Sanbi", 10 + late), "at %s, a gift leaves on day %d" % [at, 10 + late])
	_check(Winga.late_text().contains("Sunnulow"), "and the screens say why")


## Each storm or snowfall on the way costs a letter a day (issue #1173; the
## lore's Q21 and Q22), the same letter in every game.
func _test_storms() -> void:
	var lore: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/travel_rules.json")).winga_mail
	var names := {}
	for p in Travel.places():
		names[str(Weather.spot(str(p.id)).id)] = str(p.id)
	for e in lore.storm_examples:
		var a := str(names[e[0]])
		var b := str(names[e[1]])
		var day := int(e[2]) - VrakiDate.day_number(0)   # the lore counts from year 0
		var took := Winga.lands(a, b, day) - day
		_check(took == int(e[3]), "%s to %s leaving on the lore's day %d: %d days, and here %d" % [a, b, int(e[2]), int(e[3]), took])
	var most := 0
	for day in range(1, 366):
		var lost := Winga.held("Sanbi", "Tastyleaf", day)
		most = maxi(most, lost)
		if lost < 0 or lost > Winga.days("Sanbi", "Tastyleaf"):
			_check(false, "day %d: %d days lost, more than the flight" % [day, lost])
	_check(most > 0, "some letters to Tastyleaf are held up in a year (%d days at most)" % most)
	_check(Winga.held("Sanbi", "Sanbi", 5) == 0 and Winga.answer_lands("Sanbi", "Sanbi", 5) == 6, "in the same town nothing flies: the next day, storm or not")
	var there := Winga.lands("Sanbi", "Forway", 30)
	_check(Winga.answer_lands("Sanbi", "Forway", 30) == Winga.lands("Forway", "Sanbi", there), "an answer meets the storms of its own days")
	# What Sinoi sends takes them too.
	var stormy := 1
	while Winga.answer_lands("Sanbi", "Forway", stormy) == stormy + 6:
		stormy += 1
	var save := _save()
	save.play.day = stormy
	save.pearls = 50
	Bank.deposit(save, 20)
	Bank.withdraw(save, 5, "Sanbi")
	_check(Bank.wait_days("Sanbi", save) == 6 and int(Bank.state(save).out[0].ready) == Winga.answer_lands("Sanbi", "Forway", stormy), "the desk says 6 days, and a storm makes it longer (day %d)" % stormy)


## Letters wait at an embassy until he's in a town with one (issue #1148).
func _test_waiting() -> void:
	# A shark's answer.
	var save := _save()
	save.location = "Sanbi"
	_owe(save, "sanbi", 100.0)
	Loans.send_plea(save, "sanbi", "Sanbi")
	(Loans.loans(save).pleas.sanbi as Dictionary).ok = true
	save.location = "Cruro"
	save.play.day = 11
	_check(Loans.replies_due(save).is_empty() and Loans.answers_landed(save) == ["sanbi"], "the answer has landed, and nobody brings it to Cruro")
	_check(LettersToSinoi.waiting(save) >= 1 and LettersToSinoi.office(save) == "Tastyleaf" and LettersToSinoi.text(save).contains("Tastyleaf"), "it waits; the nearest embassy is Tastyleaf's")
	save.location = "Sanbi"
	_check(Loans.replies_due(save) == ["sanbi"] and LettersToSinoi.waiting(save) == 0, "in a town with an embassy he reads it")
	# A yes he hasn't read: the shark keeps his word, for the days he gave.
	save.location = "Cruro"
	Loans.loans(save).sharks.sanbi.due_day = 9
	Loans.loans(save).threatened = 1
	save.play.day = 40
	(Loans.loans(save).pleas.sanbi as Dictionary).arrives = 40
	_check(Loans.overnight(save, 0.0) == "" and int(Loans.loans(save).sharks.sanbi.get("late", 0)) == 0, "an unread yes: nobody takes Itanema, and he isn't late")
	(Loans.loans(save).pleas.sanbi as Dictionary).ok = false
	_check(Loans.overnight(save, 0.0) == "lost", "an unread no protects nothing")
	(Loans.loans(save).pleas.sanbi as Dictionary).ok = true
	save.play.day = 41 + int(Loans.config().plea.extend)
	_check(Loans.overnight(save, 0.0) == "lost", "and a yes only holds for the days it gave")
	# Forway's warning.
	var debt := _save()
	Loans.borrow_forway(debt, 200)
	debt.location = "Cruro"
	Loans.loans(debt).forway.owed = 400.0
	_check(ForwayDebt.check(debt) == "" and int(ForwayDebt.letter(debt).arrives) == Winga.lands("Forway", "Tastyleaf", 10), "Forway's warning flies to Tastyleaf")
	debt.play.day = int(ForwayDebt.letter(debt).arrives)
	Loans.loans(debt).forway.owed = 400.0
	_check(ForwayDebt.check(debt) == "" and ForwayDebt.notice(debt) == "" and ForwayDebt.landed(debt), "landed, it waits there")
	debt.location = "Tastyleaf"
	_check(LettersToSinoi.pick_up(debt) and ForwayDebt.notice(debt) == "warning" and ForwayDebt.letter(debt).is_empty(), "in Tastyleaf he picks it up")
	# The guards come with a letter too, by an official when he stays away (#1176).
	debt.location = "Cruro"
	Loans.loans(debt).forway.owed = 700.0
	ForwayDebt.check(debt)
	var lands := int(ForwayDebt.letter(debt).arrives)
	debt.play.day = lands
	_check(ForwayDebt.check(debt) == "" and ForwayDebt.landed(debt), "in Cruro it waits")
	debt.play.day = lands + LettersToSinoi.by_hand_days(debt) - 1
	_check(ForwayDebt.check(debt) == "", "until an official has walked there")
	debt.play.day = lands + LettersToSinoi.by_hand_days(debt)
	_check(ForwayDebt.check(debt) == "default" and bool(Loans.loans(debt).forway_by_hand), "who finds him in Cruro too")
	# A payment between the two: the guards' letter no longer holds.
	var late := _save()
	Loans.borrow_forway(late, 200)
	late.location = "Cruro"
	Loans.loans(late).forway.warned_day = 5
	Loans.loans(late).forway.owed = 700.0
	ForwayDebt.check(late)
	_check(str(ForwayDebt.letter(late).kind) == "default", "the guards are sent")
	Loans.loans(late).forway.owed = 420.0
	ForwayDebt.paid(late)
	late.play.day = 60
	Loans.loans(late).forway.last_paid = 59
	ForwayDebt.check(late)
	_check(not ForwayDebt.in_default(late) and str(ForwayDebt.letter(late).get("kind", "")) == "warning", "paid down in time: only a new warning")


func _test_pleas() -> void:
	_check(Loans.shark_home("sanbi") == "Sanbi" and Loans.shark_home("gandew") == "Gandew", "a shark lives in his region's capital")
	_check(Loans.reply_days("Forway", "sanbi") == 6, "a plea from Forway to Sanbi's shark: 6 days, not 1 (Deovandski)")
	_check(Loans.reply_days("Sanbi", "sanbi") == 1, "from Sanbi itself: the next day")
	_check(Loans.reply_days("Sweetlake", "tolerideme") > 25, "from across the map it's slow, and that's fine (Deovandski)")


func _test_forway_letter() -> void:
	var save := _save()
	save.location = "Sanbi"
	Loans.borrow_forway(save, 200)
	save.pearls = 0
	Loans.loans(save).forway.owed = 400.0   # 2x: Forway sends its warning
	save.play.day = 11
	_check(ForwayDebt.check(save) == "" and ForwayDebt.letter(save).get("kind", "") == "warning", "Forway's warning is on its way to Sanbi")
	_check(int(ForwayDebt.letter(save).arrives) == Winga.lands("Forway", "Sanbi", 11), "it lands when the Winga gets there")
	var lands := int(ForwayDebt.letter(save).arrives)
	save.play.day = lands - 1
	_check(ForwayDebt.check(save) == "", "not before")
	save.play.day = lands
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


## However long Forway's warning flies, it lands before the guards leave, and
## one payment settles it (issue #1153). Every flight is shorter now than the
## 15 days between a warning and a default, so here one is held up.
func _test_warning_first() -> void:
	var save := _save()
	Loans.borrow_forway(save, 200)
	save.pearls = 5
	save.location = "Tastyleaf"
	var far := 0
	for t in Winga.config().embassies:
		far = maxi(far, Winga.days("Forway", str(t)))
	_check(far < int(ForwayDebt.rules().default_days) - int(ForwayDebt.rules().warn_days), "from Forway a warning lands before the default everywhere (%d days at most)" % far)
	var held := 20
	var warned := 0
	var called := 0
	for i in 70:
		save.play.day = int(save.play.day) + 1
		var fresh := ForwayDebt.letter(save).is_empty()
		var told := ForwayDebt.check(save)
		if fresh and str(ForwayDebt.letter(save).get("kind", "")) == "warning":
			ForwayDebt.letter(save).arrives = int(save.play.day) + held
		match told:
			"warning":
				warned = int(save.play.day)
			"default":
				called = int(save.play.day)
				break
	_check(warned == 10 + 15 + held, "the warning lands on its day, though 30 days have passed (day %d)" % warned)
	_check(called == Winga.lands("Forway", "Tastyleaf", warned), "the guards leave only then (day %d)" % called)
	var paid := _save()
	Loans.borrow_forway(paid, 200)
	paid.pearls = 5
	paid.location = "Tastyleaf"
	for i in 15 + held:
		paid.play.day = int(paid.play.day) + 1
		ForwayDebt.check(paid)
		if i == 14:
			ForwayDebt.letter(paid).arrives = int(paid.play.day) + held
	_check(ForwayDebt.notice(paid) == "warning", "he reads it")
	Loans.pay_forway(paid, 1)
	paid.play.day = int(paid.play.day) + 1
	_check(ForwayDebt.check(paid) == "" and ForwayDebt.letter(paid).is_empty(), "a payment calls the guards back")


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
