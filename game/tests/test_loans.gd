extends SceneTree
## Loans: Forway embassies and their Hash bounties (issue #84), and the loan
## sharks, Nari Gel, the danger roll, and the sharks taking Itanema (issues
## #85, #152).

const SaveManagerScript := preload("res://scripts/autoload/save_manager.gd")

var _failures := 0


## Issue #399: Winga mail to a loan shark asking for more time.
func _winga_pleas() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	save.play.day = 5
	_check(Loans.contacted(save).is_empty() and Loans.plea_blocked(save, "sanbi", "Sanbi") != "", "no loan shark met yet: none to write to")
	Loans.borrow_shark(save, "sanbi", 100)
	_check(Loans.contacted(save) == ["sanbi"], "borrowing from one makes him communicable")
	_check(Loans.plea_blocked(save, "sanbi", "Sanbi") == "", "at an embassy he can ask for more time")
	_check(Loans.plea_blocked(save, "freeish", "Sanbi") != "", "not a shark he hasn't met")
	_check(Loans.plea_blocked(save, "sanbi", "Cruro") != "", "Winga mail goes only from a Forway embassy")
	_check(Loans.reply_days("Sanbi", "sanbi") == 1, "his own region's shark answers the next day")
	_check(Loans.reply_days("Sanbi", "gandew") > Loans.reply_days("Sanbi", "sanbi"), "a farther shark takes longer (%d days)" % Loans.reply_days("Sanbi", "gandew"))
	var first := Loans.yes_chance(save, "sanbi")
	var p := Loans.send_plea(save, "sanbi", "Sanbi")
	_check(not p.is_empty() and int(p.arrives) == 6 and Loans.plea_blocked(save, "sanbi", "Sanbi") != "", "the drawing is on its way: one at a time")
	_check(Loans.yes_chance(save, "sanbi") < first, "tolerant at the start, less each time (%.2f, then %.2f)" % [first, Loans.yes_chance(save, "sanbi")])
	_check(Loans.replies_due(save).is_empty(), "no answer the same day")
	save.play.day = 6
	_check(Loans.replies_due(save) == ["sanbi"], "the answer comes after the Winga's flight")
	var loans: Dictionary = Loans.loans(save)
	(loans.pleas.sanbi as Dictionary).ok = true
	var due := int(Loans.shark_loan(save, "sanbi").due_day)
	var owed := Loans.shark_owed(save, "sanbi")
	var yes := Loans.open_reply(save, "sanbi")
	_check(yes.ok and int(Loans.shark_loan(save, "sanbi").due_day) == due + 5 and absi(Loans.shark_owed(save, "sanbi") - roundi(owed * 1.1)) <= 1, "a yes: 5 more days, and the debt goes up 10%%")
	_check(Loans.replies_due(save).is_empty() and Loans.plea_blocked(save, "sanbi", "Sanbi") == "", "then he can ask again")
	Loans.send_plea(save, "sanbi", "Sanbi")
	save.play.day = 7
	(loans.pleas.sanbi as Dictionary).ok = true
	owed = Loans.shark_owed(save, "sanbi")
	Loans.open_reply(save, "sanbi")
	_check(absi(Loans.shark_owed(save, "sanbi") - roundi(owed * 1.2)) <= 1, "the second yes costs 20%%: the debt grows more each time (%d -> %d)" % [owed, Loans.shark_owed(save, "sanbi")])
	Loans.send_plea(save, "sanbi", "Sanbi")
	save.play.day = 8
	(loans.pleas.sanbi as Dictionary).ok = false
	due = int(Loans.shark_loan(save, "sanbi").due_day)
	owed = Loans.shark_owed(save, "sanbi")
	var no := Loans.open_reply(save, "sanbi")
	_check(not no.ok and int(Loans.shark_loan(save, "sanbi").due_day) == due and Loans.shark_owed(save, "sanbi") == owed, "a no changes nothing")
	# The answer is settled when the drawing goes: reloading can't change it.
	var a: Dictionary = SaveManagerScript.default_data()
	var b: Dictionary = SaveManagerScript.default_data()
	for s in [a, b]:
		s.play.day = 3
		Loans.borrow_shark(s, "freeish", 100)
	_check(Loans.send_plea(a, "freeish", "Sanbi").ok == Loans.send_plea(b, "freeish", "Sanbi").ok, "the same day, the same answer")


## Issue #373: the market shows what's paid of the Forway loan, and in green
## what the fish on the counter would pay off; the deal pays exactly that.
func _market_debt_bar() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	save.pearls = 0
	Loans.borrow_forway(save, 200)
	var bag := Bags.backpack(save.play)
	for i in 2:
		var p := bag.add_to_hand("sanbi", 0, {"fish": "sanbi", "value": 30, "caught_at": "t%d" % i})
		bag.place(p, bag.first_fit(p))
	save.play.backpack = bag.to_dict()
	var c := MarketCounter.new(save, "Sanbi")
	_check(c.forway_share() == 0, "nothing on the counter: nothing would be paid off")
	for p in c.mine.fish():
		c.move_up(p, "fish")
	var would := c.forway_share()
	_check(would > 0 and would == roundi(c.fish_total() * Loans.garnish_share()) and c.kept() + would == c.fish_total(), "fish on the counter: Forway's 70%% would pay off %d" % would)
	var owed := Loans.forway_owed(save)
	var out := c.deal()
	_check(int(out.forway) == would and Loans.forway_paid(save) == would and Loans.forway_owed(save) == owed - would, "the deal pays off what the green part showed")
	var bar := DebtBar.new()
	bar.show_debt(Loans.forway_paid(save), Loans.forway_owed(save), 0)
	var s := bar.shares()
	_check(is_equal_approx(s.x, float(would) / float(would + Loans.forway_owed(save))) and s.x == s.y, "the bar: paid of paid plus owed, nothing green")
	bar.show_debt(10, 30, 50)
	_check(is_equal_approx(bar.shares().y, 1.0), "green never goes past the whole debt")
	bar.free()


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
	# Issue #373: the loan remembers what's been paid on it (sales and the embassy).
	_check(Loans.forway_paid(save) == 35 + int(sale.forway) + 10, "paid so far: Forway's cuts and the embassy (%d)" % Loans.forway_paid(save))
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
	_ready_made()
	# Each region has its own loan shark (issue #273), and his sprite exists.
	var sprites := {}
	for region in ["sanbi", "tolerideme", "freeish", "gandew"]:
		var path := Loans.shark_sprite(region)
		sprites[path] = true
		_check(ResourceLoader.exists(path + ".png") and FileAccess.file_exists(path + ".json"), "the %s shark's sprite is there (%s)" % [region, path])
	_check(sprites.size() == 4, "four regions, four different sharks")
	var owes: Dictionary = SaveManagerScript.default_data()
	Loans.borrow_shark(owes, "freeish", 250)
	Loans.borrow_shark(owes, "sanbi", 100)
	_check(Loans.biggest_shark(owes) == "freeish", "the danger card shows the shark he owes most")
	_market_debt_bar()
	_winga_pleas()
	_buy_time()
	_plea_while_threatened()
	_month_to_pay()
	_ready_made_steen()
	_ready_made_true_king()
	_same_night_dice()

	if _failures == 0:
		print("All loan tests passed.")
	quit(1 if _failures > 0 else 0)


## The same rolls in every game (Deo, 2026-12-12, #636: "redoing the past"):
## the sharks' dice for a night come from the day, so two games that owe the
## same on the same night get the same answer, and replaying the night with
## more or less debt changes only the chance the dice have to beat.
func _same_night_dice() -> void:
	_check(Loans.night_dice(30) == Loans.night_dice(30), "same night, same dice (%.3f)" % Loans.night_dice(30))
	var differ := false
	for d in range(31, 41):
		differ = differ or Loans.night_dice(d) != Loans.night_dice(30)
	_check(differ, "other nights, other dice")
	var base: Dictionary = SaveManagerScript.default_data()
	base.location = "Sanbi"
	base.pearls = 1000
	Loans.borrow_shark(base, "sanbi", 100)
	base.play.day = int(Loans.shark_loan(base, "sanbi").due_day) + 1
	for i in 7:
		Loans.buy_gel(base)
	var chance := Loans.roll_chance(base)
	_check(chance > 0.0 and chance < 1.0, "a night the dice decide (%.2f)" % chance)
	var same := true
	var threats := 0
	for n in 30:
		var a: Dictionary = base.duplicate(true)
		var b: Dictionary = base.duplicate(true)
		a.play.day = int(base.play.day) + n
		b.play.day = a.play.day
		var night := Loans.overnight(a)
		same = same and night == Loans.overnight(b, Loans.night_dice(int(b.play.day)))
		threats += 1 if night == "threat" else 0
	_check(same, "every night rolls the day's own dice, in any game")
	_check(threats > 0 and threats < 30, "and some nights they come, some they don't (%d of 30)" % threats)


## Issue #429: a shark loan runs a month, and feels like no problem.
func _month_to_pay() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	var day := int(save.play.get("day", 1))
	Loans.borrow_shark(save, "sanbi", 100)
	_check(int(Loans.shark_loan(save, "sanbi").due_day) == day + 30, "a shark loan is due in 30 days")


## Issue #429: pay 20% for a month more, then 40%, 60%, 80%; it moves the
## threat on too; a new loan starts at 20% again.
func _buy_time() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	save.pearls = 1000
	Loans.borrow_shark(save, "sanbi", 500)
	var due := int(Loans.shark_loan(save, "sanbi").due_day)
	_check(is_equal_approx(Loans.buy_time_share(save, "sanbi"), 0.2) and Loans.buy_time_price(save, "sanbi") == 100, "the first month costs 20%% (%d)" % Loans.buy_time_price(save, "sanbi"))
	_check(Loans.buy_time(save, "sanbi") == 100 and Loans.shark_owed(save, "sanbi") == 400 and int(Loans.shark_loan(save, "sanbi").due_day) == due + 30, "paid 100: owes 400, and a month more")
	_check(is_equal_approx(Loans.buy_time_share(save, "sanbi"), 0.4) and Loans.buy_time_price(save, "sanbi") == 160, "the next month costs 40%%")
	Loans.buy_time(save, "sanbi")
	Loans.buy_time(save, "sanbi")
	Loans.buy_time(save, "sanbi")
	_check(is_equal_approx(Loans.buy_time_share(save, "sanbi"), 0.8), "then 60%%, then 80%%, and 80%% from then on")
	var poor: Dictionary = SaveManagerScript.default_data()
	Loans.borrow_shark(poor, "sanbi", 500)
	poor.pearls = 10
	_check(not Loans.can_buy_time(poor, "sanbi") and Loans.buy_time(poor, "sanbi") == 0, "no month without the pearls for it")
	# While Itanema is threatened, the threat's last day moves on a month too.
	var t: Dictionary = SaveManagerScript.default_data()
	t.pearls = 1000
	Loans.borrow_shark(t, "sanbi", 500)
	Loans.loans(t).threatened = int(t.play.get("day", 1))
	var last := Loans.threat_due(t)
	Loans.buy_time(t, "sanbi")
	_check(Loans.threatened(t) and Loans.threat_due(t) == last + 30, "a bought month moves the threat on a month")
	# Paid off, the next loan starts at 20% again.
	Loans.pay_shark(save, "sanbi")
	Loans.borrow_shark(save, "sanbi", 100)
	_check(Loans.times_bought(save, "sanbi") == 0 and is_equal_approx(Loans.buy_time_share(save, "sanbi"), 0.2), "a new loan starts at 20%% again")


## Issue #429: he can beg for more time while Itanema is threatened too, and a
## yes moves the threat on as well.
func _plea_while_threatened() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	save.location = "Sanbi"
	Loans.borrow_shark(save, "sanbi", 100)
	Loans.loans(save).threatened = int(save.play.get("day", 1))
	var last := Loans.threat_due(save)
	_check(Loans.plea_blocked(save, "sanbi", "Sanbi") == "", "he can ask for more time while they threaten Itanema")
	Loans.send_plea(save, "sanbi", "Sanbi")
	(Loans.loans(save).pleas.sanbi as Dictionary).ok = true
	var out := Loans.open_reply(save, "sanbi")
	_check(bool(out.ok) and Loans.threat_due(save) == last + int(out.days), "a yes moves the threat on too (%d -> %d)" % [last, Loans.threat_due(save)])


func _sharks() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	save.location = "Sanbi"
	_check(Loans.has_shark("Sanbi") and Loans.has_shark("Sundeath") and Market.region("Sundeath") == "gandew" and Market.regions("Forway").size() == 4 and Market.region("Forway") == "sanbi", "a shark in every region with a market; Forway, in all four of the lore's regions, has Sanbi's (issue #268)")
	_check(not Loans.has_shark("Cruro"), "no loan shark in Cruro: Cruros barter, there's no market (Deovandski, 2026-12-04)")
	_check(is_equal_approx(Loans.shark_rate(save, "sanbi"), 0.04) and Loans.shark_rate(save, "gandew") > Loans.shark_rate(save, "sanbi"), "4%% a day at Sanbi since #429, more far from Sanbi")
	_check(Loans.borrow_shark(save, "sanbi", 100) and int(save.pearls) == 125, "borrow 100 from the Sanbi region's shark")
	_check(not Loans.borrow_shark(save, "sanbi", 100), "one loan per region")
	_check(Loans.borrow_shark(save, "gandew", 250) and Loans.shark_total(save) == 350, "and another in Gandew's region")
	_check(int(Loans.garnish(save, 40).kept) == 40, "sharks take nothing from sales")
	_check(Loans.danger(save) == "" and Loans.roll_chance(save) == 0.0, "no danger before the deadline")
	Trip.sleep(save)
	_check(Loans.shark_owed(save, "sanbi") == 104, "daily interest (%d)" % Loans.shark_owed(save, "sanbi"))
	# Past the deadline: the danger starts to count.
	save.play.day = int(Loans.shark_loan(save, "sanbi").due_day)
	_check(Loans.overnight(save, 1.0) == "" , "a roll of 1.0 never hits")
	save.play.day = int(save.play.day) + 1
	_check(Loans.is_late(save, "sanbi") and Loans.danger(save) != "", "late: danger %s (%.1f)" % [Loans.danger(save), Loans.danger_score(save)])
	var before := Loans.danger_score(save)
	for i in 4:
		Loans.overnight(save, 1.0)
	_check(Loans.danger_score(save) > before, "days late raise the danger")
	# Nari Gel: hides him (no roll unless it's high), but adds evasion.
	save.pearls = 1000
	var score := Loans.danger_score(save)
	_check(Loans.buy_gel(save) and Loans.hidden(save) and int(save.pearls) == 1000 - Loans.gel_price(), "buy a Fake Skin gel")
	_check(Loans.gel_price() >= 25 and Loans.gel_price() <= 350, "Fake Skin costs what the World Lore says: 25 to 350+ pearls (%d)" % Loans.gel_price())
	_check(Loans.danger_score(save) > score, "every gel adds to the evasion")
	var late := int(Loans.shark_loan(save, "sanbi").late)
	Loans.overnight(save, 1.0)
	_check(int(Loans.shark_loan(save, "sanbi").late) == late, "hidden: the days late stop counting")
	if Loans.danger(save) != "high":
		_check(Loans.roll_chance(save) == 0.0, "hidden: no roll below high")
	# Pile up evasion until it's high: the gel stops working.
	for i in 6:
		Loans.buy_gel(save)
	_check(Loans.danger(save) == "high" and Loans.roll_chance(save) > 0.0, "high danger: they find him anyway")
	_test_threat_letter(save.duplicate(true))
	# A bad roll: in 1015 A.G. the sharks only threaten Itanema (issue #274, option B).
	_check(Loans.overnight(save, 0.0) == "threat" and Loans.threatened(save), "a bad roll: the sharks threaten Itanema")
	var taken_day := int(save.play.day)
	_check(Loans.threat_due(save) == taken_day + 10 and Loans.threat_days_left(save) == 10, "ten days to pay")
	_check(Loans.danger(save) == "" and Loans.roll_chance(save) == 0.0, "no more rolls while they threaten")
	_check(not Loans.can_borrow_shark(save, "tolerideme") and not Loans.can_buy_gel(save), "no shark loans, no Fake Skin")
	var full := Skills.max_energy(save)
	save.play.day = int(save.play.day) + 3
	_check(Skills.max_energy(save) == full, "no grief: energy stays")
	save.play.day = taken_day
	# Forway lends what he's short of paying them, only with no Forway loan.
	save.pearls = 0
	var short := Loans.threat_short(save)
	_check(short == Loans.shark_total(save) and Loans.can_borrow_to_pay(save), "Forway offers what he's short (%d)" % short)
	var held := save.duplicate(true)
	_check(Loans.borrow_to_pay(save) == short and int(save.pearls) == short and Loans.forway_owed(save) == short and not Loans.can_borrow_to_pay(save), "the Forway loan: pearls in hand, owed to Forway, once")
	for region in Loans.loans(save).sharks.keys():
		Loans.pay_shark(save, str(region))
	_check(not Loans.threatened(save) and Loans.shark_total(save) == 0, "every shark paid: the threat is over")
	# The other way: the days run out.
	var outcome := ""
	for i in 20:
		outcome = Trip.sleep(held)
		if outcome != "":
			break
	_check(outcome == "lost" and bool(held.play.game_over) and int(held.play.day) == taken_day + 11, "ten days unpaid: game over (day %d)" % int(held.play.day))
	var one := held.duplicate(true)
	Loans.loans(one).forway = {"owed": 50.0, "since_day": 1}
	_check(not Loans.can_borrow_to_pay(one), "no such loan with a Forway loan already owed")
	# The threat's Winga mail, and the ending (the taking, then game over), share one scene.
	_check(Trip.scene_after_sleep("threat").ends_with("itanema.tscn") and Trip.scene_after_sleep("lost").ends_with("itanema.tscn") and Trip.scene_after_sleep("").ends_with("play_map.tscn"), "where each night leads")
	_check(not Loans.new_loans().has("itanema_taken") and Loans.new_loans().has("threatened"), "the save keeps a threat, not a taking")
	# A loan from a region the game no longer has (issue #268) is dropped.
	var old: Dictionary = SaveManagerScript.default_data()
	Loans.loans(old).sharks["sanbi_coast"] = {"owed": 120.0, "due_day": 5, "late": 0}
	_check(Loans.shark_total(old) == 0 and not Loans.loans(old).sharks.has("sanbi_coast"), "an older save's loan from a region that's gone is dropped")
	# Paying off.
	var paid: Dictionary = SaveManagerScript.default_data()
	Loans.borrow_shark(paid, "tolerideme", 100)
	Loans.buy_gel(paid)
	paid.pearls = 500
	_check(Loans.pay_shark(paid, "tolerideme") == 100 and Loans.shark_total(paid) == 0 and int(Loans.loans(paid).evasion) == 0, "pay it all: the slate is clean")


## Debug's ready-made saves (issue #322): each is what it says, a few nights from its moment.
func _ready_made() -> void:
	var base: Dictionary = SaveManagerScript.default_data()
	base.settings.language = "de"
	for s in DebugSaves.list():
		var save := DebugSaves.build(str(s.id), base)
		_check(not save.is_empty() and save.settings.language == "de" and save.play.intro_seen, "%s: built, keeping the settings" % s.id)
		var m: Node = SaveManagerScript.new()
		var ok: bool = m.apply_json(JSON.stringify(save)).ok
		m.free()
		_check(ok, "%s: a valid save" % s.id)
	_check(DebugSaves.build("nope", base).is_empty(), "an unknown one is nothing")
	var good := DebugSaves.build("good_ending", base)
	for i in 3:
		_check(not GoodEnding.due(good), "good ending: not yet after %d nights" % i)
		Trip.sleep(good)
	_check(GoodEnding.due(good), "good ending: due after three nights")
	var over := DebugSaves.build("game_over", base)
	var outcomes := []
	for i in 3:
		outcomes.append(Trip.sleep(over))
	_check(outcomes == ["", "", "lost"] and over.play.game_over, "game over: the third night they take her (%s)" % [outcomes])
	_check(Loans.danger(DebugSaves.build("threat", base)) == "high", "before the threat: the danger is high")
	_check(Loans.days_left(DebugSaves.build("shark_due", base), "sanbi") == 3, "a shark loan due in three days")
	var fest := DebugSaves.build("festival", base)
	_check(not Roundies.festival_on(int(fest.play.day)) and Roundies.festival_on(int(fest.play.day) + 3) and fest.location == Roundies.festival_place(), "the festival three days away, there")
	_check(int(DebugSaves.build("rich", base).pearls) == 1000000, "tons of money")
	var debt := DebugSaves.build("debt", base)
	_check(Loans.forway_owed(debt) == 50000 and Loans.shark_total(debt) == 2000 and int(debt.pearls) == 0, "tons of debt")
	# Issue #476: debt to both, both behind.
	var both := DebugSaves.build("debt_both", base)
	_check(ForwayDebt.state(both) == ForwayDebt.WARNED and Loans.shark_owed(both, "sanbi") > 0 and Loans.is_late(both, "sanbi"), "behind on Forway and a shark")
	# Issue #327: one night from Forway calling the debt in.
	var call_in := DebugSaves.build("forway_call_in", base)
	_check(ForwayDebt.state(call_in) == ForwayDebt.WARNED and ForwayDebt.days_left(call_in) == 1, "a night before Forway calls in the debt")
	Trip.sleep(call_in)
	_check(ForwayDebt.in_default(call_in), "the next night Forway calls it in")


## The ready-made Steen save (issue #435): one night from withdrawal.
## The ready-made True King save (issue #690): three Sanbi from the King.
func _ready_made_true_king() -> void:
	var save := DebugSaves.build("true_king", SaveManagerScript.default_data())
	_check(TrueKing.missing(save).is_empty() and TrueKing.sanbi_caught(save) == 97 and not TrueKing.ready(save), "True King save: every species, 97 Sanbi, not yet")
	for i in 3:
		Journal.record(save.journal, {"fish": "sanbi", "quality": 0, "size_cm": 50.0, "caught_at": "x"})
	_check(TrueKing.due(save, {"place": "Sanbi", "kind": "ocean"}), "True King save: three more Sanbi and the Sanbi ocean's next bite is the King")


func _ready_made_steen() -> void:
	var save := DebugSaves.build("no_steen", SaveManagerScript.default_data())
	_check(Steen.sticks(save) == 0 and Steen.stage_id(save) == "craving", "no Steen: craving, none left")
	Trip.sleep(save)
	_check(Steen.stage_id(save) == "withdrawn", "one night later: withdrawn")


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		print("  FAIL ", label)


## The sharks' threat is a letter he has to receive (#1176): nothing counts
## before he has it, and a Forway official brings it in the end.
func _test_threat_letter(save: Dictionary) -> void:
	save.location = "Minala"
	var sent := int(save.play.day)
	_check(Loans.overnight(save, 0.0) == "" and Loans.threat_waits(save) and not Loans.threatened(save), "with no embassy the threat waits")
	_check(LettersToSinoi.waiting(save) >= 1, "the map says a letter waits")
	var walks := int(Travel.find(LettersToSinoi.office(save), "Minala").circles)
	var patience := int(Loans.config().letters.by_hand_after)
	_check(LettersToSinoi.by_hand_days(save) == patience + walks and walks > 0, "an official needs %d days and the road there" % patience)
	# He picks it up in a town with an embassy.
	var town := save.duplicate(true)
	town.play.day = sent + 2
	town.location = "Sanbi"
	_check(LettersToSinoi.pick_up(town) and Loans.threatened(town) and Loans.threat_due(town) == sent + 2 + 10 and not bool(Loans.loans(town).threat_by_hand), "in Sanbi he gets it, and ten days count from then")
	_check(not LettersToSinoi.pick_up(town), "once")
	# On the road to a town with an embassy he hasn't got it yet.
	var road := save.duplicate(true)
	road.location = "Sanbi"
	road.play.journey = {"from": "Minala", "to": "Sanbi", "day": sent}
	_check(not LettersToSinoi.can_get(road) and Loans.overnight(road, 0.0) == "", "nor on the road")
	# He stays away: the official comes.
	var away := save.duplicate(true)
	var got := 0
	for i in range(1, 60):
		away.play.day = sent + i
		if Loans.overnight(away, 0.0) == "threat":
			got = i
			break
	_check(got == patience + walks and bool(Loans.loans(away).threat_by_hand) and Loans.threat_due(away) == sent + got + 10, "hiding away: by hand after %d days (%d)" % [patience + walks, got])
	# Paid before he read it: nothing to fear.
	save.pearls = 1000000
	for region in Loans.loans(save).sharks.keys():
		Loans.pay_shark(save, str(region))
	_check(not Loans.threat_waits(save), "every shark paid: the letter means nothing")
	# A plea needs a pearl.
	var poor: Dictionary = SaveManagerScript.default_data()
	Loans.borrow_shark(poor, "sanbi", 100)
	poor.pearls = 0
	_check(Loans.plea_blocked(poor, "sanbi", "Sanbi").contains("charity") and Loans.send_plea(poor, "sanbi", "Sanbi").is_empty(), "no pearl, no letter")
	poor.pearls = 1
	_check(not Loans.send_plea(poor, "sanbi", "Sanbi").is_empty() and int(poor.pearls) == 0, "one pearl a letter")
