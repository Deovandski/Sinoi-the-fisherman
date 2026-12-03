extends SceneTree
## Loans: Forway embassies and their Hash bounties (issue #84).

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

	if _failures == 0:
		print("All loan tests passed.")
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		print("  FAIL ", label)
