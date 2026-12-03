extends SceneTree
## Loans: Forway embassies and their Hash bounties (issue #84), and the loan
## sharks, Nari Gel, the danger roll and grief (issue #85).

const SaveManagerScript := preload("res://scripts/autoload/save_manager.gd")

var _failures := 0


func _init() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	_check(Loans.has_embassy("Sanbi") and Loans.has_embassy("Sundeath") and not Loans.has_embassy("Hifuna"), "every named place has an embassy, except Hifuna")
	_check(not Loans.borrow_forway(save, 75), "only the listed amounts")
	_check(Loans.borrow_forway(save, 100) and int(save.pearls) == 125 and Loans.forway_owed(save) == 100, "borrow 100 from Forway")
	_check(not Loans.can_borrow_forway(save) and not Loans.borrow_forway(save, 50), "one Forway loan at a time")
	Trip.sleep(save)
	_check(Loans.forway_owed(save) == 103, "3%% a night (%d)" % Loans.forway_owed(save))
	Trip.sleep(save)
	_check(Loans.forway_owed(save) == 107, "it compounds (%d)" % Loans.forway_owed(save))
	# 70% of a sale goes to Forway.
	var split := Loans.garnish(save, 50)
	_check(int(split.forway) == 35 and int(split.kept) == 15 and Loans.forway_owed(save) == 72, "a sale of 50: Forway takes 35, Sinoi keeps 15")
	_check(is_equal_approx(Loans.garnish_share(), float(Loans.config().forway.garnish)), "Forway's share (shown at the embassy) comes from loans.json")
	var bag := Backpack.new(Vector2i(9, 9))
	var piece := bag.add_to_hand("magatum", 0, {"fish": "magatum", "value": 20})
	bag.place(piece, Vector2i(0, 0))
	var before := int(save.pearls)
	var sale := Market.sell(save, bag, [piece], "Sanbi")
	_check(int(sale.forway) > 0 and int(sale.kept) + int(sale.forway) == int(sale.earned) and int(save.pearls) == before + int(sale.kept), "the market hands Forway its share")
	_check(Loans.pay_forway(save, 10) == 10, "pay some back at the embassy")
	save.pearls = 500
	var owed := Loans.forway_owed(save)
	_check(Loans.pay_forway(save) == owed and Loans.forway_owed(save) == 0 and Loans.can_borrow_forway(save), "pay it all and borrow again")
	_check(int(Loans.garnish(save, 40).kept) == 40, "nothing owed: he keeps everything")
	# Bartering lowers the rate.
	var skilled: Dictionary = SaveManagerScript.default_data()
	Skills.progress(skilled).points = 2
	Skills.spend(skilled, "barter")
	Skills.spend(skilled, "barter")
	_check(is_equal_approx(Loans.forway_rate(skilled), 0.01), "two Bartering points: Forway charges 1%")

	# Bounties.
	var board := Loans.bounties(save, "Sanbi")
	_check(board.size() == 2 and FishCatalog.entry(str(board[0].fish)).has("hash_of") and int(board[0].reward) > 0, "two Hash bounties a day at an embassy")
	_check(Loans.bounties(save, "Sanbi") == board, "the same all day")
	_check(Loans.bounties(save, "Hifuna").is_empty(), "no embassy, no bounties")
	save.play.day = int(save.play.day) + 1
	var other := Loans.bounties(save, "Sanbi")
	var fish := str(other[0].fish)
	var bag2 := Backpack.new(Vector2i(9, 9))
	var hp := bag2.add_to_hand(fish, 0, {"fish": fish, "value": 30})
	bag2.place(hp, Vector2i(0, 0))
	var purse := int(save.pearls)
	var got := Loans.claim_bounty(save, bag2, other[0])
	_check(not got.is_empty() and int(save.pearls) == purse + int(other[0].reward) and bag2.pieces.is_empty(), "hand in a Hash fish for its bounty")
	_check(Loans.bounties(save, "Sanbi")[0].done and Loans.claim_bounty(save, bag2, Loans.bounties(save, "Sanbi")[0]).is_empty(), "each bounty only once")

	_sharks()
	if _failures == 0:
		print("All loan tests passed.")
	quit(1 if _failures > 0 else 0)


func _sharks() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	save.location = "Sanbi"
	_check(Loans.has_shark("Sanbi") and Loans.has_shark("Sundeath") and Market.region("Sundeath") == "west", "a shark in every region with a market")
	_check(Loans.shark_rate(save, "sanbi_coast") >= 0.07 and Loans.shark_rate(save, "west") > Loans.shark_rate(save, "sanbi_coast"), "7%% or more, more far from Sanbi")
	_check(Loans.borrow_shark(save, "sanbi_coast", 100) and int(save.pearls) == 125, "borrow 100 from the Sanbi coast shark")
	_check(not Loans.borrow_shark(save, "sanbi_coast", 100), "one loan per region")
	_check(Loans.borrow_shark(save, "west", 250) and Loans.shark_total(save) == 350, "and another in the west")
	_check(int(Loans.garnish(save, 40).kept) == 40, "sharks take nothing from sales")
	_check(Loans.danger(save) == "" and Loans.roll_chance(save) == 0.0, "no danger before the deadline")
	Trip.sleep(save)
	_check(Loans.shark_owed(save, "sanbi_coast") == 107, "daily interest (%d)" % Loans.shark_owed(save, "sanbi_coast"))
	# Past the deadline: the danger starts to count.
	save.play.day = int(Loans.shark_loan(save, "sanbi_coast").due_day)
	_check(Loans.overnight(save, 1.0) == "" , "a roll of 1.0 never hits")
	save.play.day = int(save.play.day) + 1
	_check(Loans.is_late(save, "sanbi_coast") and Loans.danger(save) != "", "late: danger %s (%.1f)" % [Loans.danger(save), Loans.danger_score(save)])
	var before := Loans.danger_score(save)
	for i in 4:
		Loans.overnight(save, 1.0)
	_check(Loans.danger_score(save) > before, "days late raise the danger")
	# Nari Gel: hides him (no roll unless it's high), but adds evasion.
	save.pearls = 1000
	var score := Loans.danger_score(save)
	_check(Loans.buy_gel(save) and Loans.hidden(save) and int(save.pearls) == 1000 - Loans.gel_price(), "buy a Nari Gel")
	_check(Loans.danger_score(save) > score, "every gel adds to the evasion")
	var late := int(Loans.shark_loan(save, "sanbi_coast").late)
	Loans.overnight(save, 1.0)
	_check(int(Loans.shark_loan(save, "sanbi_coast").late) == late, "hidden: the days late stop counting")
	if Loans.danger(save) != "high":
		_check(Loans.roll_chance(save) == 0.0, "hidden: no roll below high")
	# Pile up evasion until it's high: the gel stops working.
	for i in 6:
		Loans.buy_gel(save)
	_check(Loans.danger(save) == "high" and Loans.roll_chance(save) > 0.0, "high danger: they find him anyway")
	# A bad roll.
	_check(Loans.overnight(save, 0.0) == "itanema" and Loans.itanema_dead(save), "a bad roll: the sharks kill Itanema")
	_check(Loans.danger(save) == "" and not Loans.can_borrow_shark(save, "islands"), "no more danger, no more shark loans")
	var full := Skills.max_energy(save)
	save.play.day = int(save.play.day) + 1
	_check(Skills.max_energy(save) == full - 2, "grief takes 2 bars a day (%d -> %d)" % [full, Skills.max_energy(save)])
	var outcome := ""
	for i in 20:
		outcome = Trip.sleep(save)
		if outcome != "":
			break
	_check(outcome == "grief" and bool(save.play.game_over) and Skills.max_energy(save) == 0, "until he has no energy left: game over")
	_check(Trip.scene_after_sleep("itanema").ends_with("itanema.tscn") and Trip.scene_after_sleep("grief").ends_with("game_over.tscn") and Trip.scene_after_sleep("").ends_with("play_map.tscn"), "where each night leads")
	# Paying off.
	var paid: Dictionary = SaveManagerScript.default_data()
	Loans.borrow_shark(paid, "islands", 100)
	Loans.buy_gel(paid)
	paid.pearls = 500
	_check(Loans.pay_shark(paid, "islands") == 100 and Loans.shark_total(paid) == 0 and int(Loans.loans(paid).evasion) == 0, "pay it all: the slate is clean")


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		print("  FAIL ", label)
