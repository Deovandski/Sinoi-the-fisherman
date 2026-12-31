class_name Loans
extends RefCounted
## Borrowing (data/loans.json). Pure functions on the save's data.
##
## Forway embassies (issue #84; Deovandski, 2026-12-03): every named city and
## kingdom has one. One Forway loan at a time, at a low daily rate; while it's
## owed, 70% of everything Sinoi sells or hands in goes to Forway: he's
## basically a Forway worker until it's paid. Embassies also post bounties
## for Hash fish.
##
## Loan sharks (issue #85; Deovandski, 2026-12-03): one in every region, one
## loan per region, 4%+ a day (more the farther from Sanbi; 7%+ before issue #429), nothing taken
## automatically, due by a final day. Fake Skin, the nari gel, gives Sinoi someone else's face so the
## days late stop counting for a while, but every gel adds to his evasion.
## Once a loan is late, a danger level (low, medium, high) grows with the
## debt, the days late and the evasion, and each night a dice roll at that
## level's chance may send the sharks after his daughter Itanema. In 1015
## A.G. they only threaten (issue #274, option B; Deovandski, 2026-12-04:
## "Love the B"): a Winga mail with a drawing of the shark at her bedside,
## and he has 10 days to pay every shark loan. Paid, the threat is over. Not
## paid, it's game over, and the ending tells the World Lore's story: the
## debts kept growing, and closer to 1025 A.G. the sharks took her (the
## series has the rest; issue #152's taking moved there). While they
## threaten, a Forway embassy lends him what he's short.
##
##   Loans.borrow_forway(save, 100)
##   var kept := Loans.garnish(save, 40)     # Forway takes its share first
##   Loans.overnight(save)                   # interest (in Trip.sleep)

const PATH := "res://data/loans.json"

static var _data := {}


static func config() -> Dictionary:
	if _data.is_empty():
		var file := FileAccess.open(PATH, FileAccess.READ)
		var parsed: Variant = JSON.parse_string(file.get_as_text()) if file != null else null
		_data = parsed if typeof(parsed) == TYPE_DICTIONARY else {}
	return _data


static func new_loans() -> Dictionary:
	return {"forway": {}, "sharks": {}, "hidden_until": 0, "evasion": 0, "threatened": 0, "threat_letter": {}, "contacted": [], "pleas": {}, "asked": {}, "bought": {}, "deals": 0, "first_deal": 0, "united": ""}


static func loans(save: Dictionary) -> Dictionary:
	var play: Dictionary = save.get("play", {})
	if not play.has("loans"):
		play["loans"] = new_loans()
	# A shark loan from a region the game no longer has (the price regions
	# became the lore's in issue #268) can't be paid anywhere: an older save
	# keeps what still fits (no migrations before 1.0), so it's dropped.
	var known: Dictionary = _sharks().get("rate_by_region", {})
	for region in (play.loans.get("sharks", {}) as Dictionary).keys():
		if not known.has(region):
			play.loans.sharks.erase(region)
	return play.loans


# --- Forway ----------------------------------------------------------------------

## The towns with one are the World Lore's, the ones Winga mail flies between
## (issue #1148). A village has none (issue #710; Deovandski: "no Forway
## embassy, loan shark, tailor").
static func has_embassy(place: String) -> bool:
	return Winga.has_embassy(place)


static func forway_amounts() -> Array:
	return (config().get("forway", {}).get("amounts", [50, 100, 200]) as Array).map(func(a): return int(a))


## Forway's daily rate for Sinoi (3%, less with Bartering).
static func forway_rate(save: Dictionary) -> float:
	return Skills.loan_rate(save, float(config().get("forway", {}).get("rate", 0.03)))


## What he owes Forway, in whole pearls (0: nothing).
static func forway_owed(save: Dictionary) -> int:
	return ceili(float(loans(save).forway.get("owed", 0.0)))


static func can_borrow_forway(save: Dictionary) -> bool:
	return forway_owed(save) == 0 and not ForwayDebt.refuses_loans(save)


static func borrow_forway(save: Dictionary, amount: int) -> bool:
	if not can_borrow_forway(save) or not forway_amounts().has(amount):
		return false
	save.pearls = int(save.get("pearls", 0)) + amount
	var day := int(save.play.get("day", 1))
	loans(save).forway = {"owed": float(amount), "since_day": day, "borrowed": float(amount), "last_paid": day}
	return true


## Pays Forway up to `amount` pearls (all he has if -1); returns what was paid.
static func pay_forway(save: Dictionary, amount := -1) -> int:
	var owed := forway_owed(save)
	var pay := mini(owed, int(save.get("pearls", 0)) if amount < 0 else mini(amount, int(save.get("pearls", 0))))
	if pay <= 0:
		return 0
	save.pearls = int(save.pearls) - pay
	_reduce_forway(save, pay)
	if loans(save).forway.is_empty():
		Achievements.count(save, "forway_repaid")
	return pay


static func _reduce_forway(save: Dictionary, pearls: int) -> void:
	var f: Dictionary = loans(save).forway
	f.paid = int(f.get("paid", 0)) + mini(pearls, ceili(float(f.get("owed", 0.0))))
	f.owed = maxf(float(f.get("owed", 0.0)) - pearls, 0.0)
	if pearls > 0:
		ForwayDebt.paid(save)   # the clock starts again (issue #327)
	if f.owed < 0.5:
		var was_default := ForwayDebt.in_default(save)
		var same_day := int(f.get("since_day", 0)) >= int(save.play.get("day", 1))
		loans(save).forway = {}
		ForwayDebt.paid_off(save, was_default, same_day)


## What he has paid Forway on this loan so far, at the embassy and through
## its share of his sales (issue #373; 0 with no loan).
static func forway_paid(save: Dictionary) -> int:
	return int(loans(save).forway.get("paid", 0))


## The share of money coming in that Forway takes while he owes it (0.7;
## 0.9 once it has called the debt in, issue #327).
static func garnish_share(save := {}) -> float:
	if not save.is_empty() and ForwayDebt.in_default(save):
		return float(ForwayDebt.rules().get("garnish", 0.9))
	return float(config().get("forway", {}).get("garnish", 0.7))


## Money coming in (a sale, a bounty): Forway takes its share while he owes
## it. Returns {"kept": pearls for Sinoi, "forway": pearls to Forway}; the
## debt goes down by Forway's share. Doesn't touch the purse.
static func garnish(save: Dictionary, earned: int) -> Dictionary:
	var owed := forway_owed(save)
	if owed <= 0 or earned <= 0:
		return {"kept": earned, "forway": 0}
	var share := mini(owed, roundi(earned * garnish_share(save)))
	_reduce_forway(save, share)
	return {"kept": earned - share, "forway": share}


# --- Loan sharks ------------------------------------------------------------------

static func _sharks() -> Dictionary:
	return config().get("sharks", {})


## A loan shark works every region with a market, but not in a village
## (issue #710).
static func has_shark(place: String) -> bool:
	return Market.has_market(place) and Market.region(place) != "" and not Travel.is_village(place)


static func shark_amounts() -> Array:
	return (_sharks().get("amounts", [100, 250, 500]) as Array).map(func(a): return int(a))


## The shark's daily rate in a region (4%+ since issue #429, less with Bartering, never under the floor).
static func shark_rate(save: Dictionary, region: String) -> float:
	var base := float(_sharks().get("rate_by_region", {}).get(region, 0.07))
	return maxf(Skills.loan_rate(save, base), float(_sharks().get("rate_floor", 0.05)))


## The sprite of the loan shark who lends in a region (issue #273): each
## region has its own, the same every visit ("res://…/loan_shark_2").
static func shark_sprite(region: String) -> String:
	var name := str(_sharks().get("sprite_by_region", {}).get(region, "loan_shark"))
	return "res://assets/placeholder/characters/" + name


## The region whose shark Sinoi owes most ("" if none): the danger card shows him.
static func biggest_shark(save: Dictionary) -> String:
	var best := ""
	var most := 0
	for region in _sharks().get("rate_by_region", {}):
		var owed := shark_owed(save, str(region))
		if owed > most:
			most = owed
			best = str(region)
	return best


## The loan in a region ({} if none): {"owed", "due_day", "late"}.
static func shark_loan(save: Dictionary, region: String) -> Dictionary:
	return loans(save).sharks.get(_key(save, region), {})


## Where a region's loan is kept: the region itself, or, once the sharks have
## organized (issue #680), the one debt they all collect.
static func _key(save: Dictionary, region: String) -> String:
	var united := united_region(save)
	return united if united != "" else region


## The region holding the one debt every shark collects since they organized,
## or "" (issue #680).
static func united_region(save: Dictionary) -> String:
	var u := str(loans(save).get("united", ""))
	return u if u != "" and loans(save).sharks.has(u) else ""


static func united(save: Dictionary) -> bool:
	return united_region(save) != ""


static func shark_owed(save: Dictionary, region: String) -> int:
	return ceili(float(shark_loan(save, region).get("owed", 0.0)))


## Everything he owes the sharks, all regions.
static func shark_total(save: Dictionary) -> int:
	var total := 0
	for region in loans(save).sharks:
		total += shark_owed(save, str(region))
	return total


static func can_borrow_shark(save: Dictionary, region: String) -> bool:
	return region != "" and shark_owed(save, region) == 0 and not threatened(save) and not united(save)


static func borrow_shark(save: Dictionary, region: String, amount: int) -> bool:
	if not can_borrow_shark(save, region) or not shark_amounts().has(amount):
		return false
	save.pearls = int(save.get("pearls", 0)) + amount
	var day := int(save.play.get("day", 1))
	loans(save).sharks[region] = {"owed": float(amount), "due_day": day + int(_sharks().get("days", 10)), "late": 0}
	# He's met this shark now: he can send him Winga mail (issue #399).
	var met: Array = loans(save).get("contacted", [])
	if not met.has(region):
		met.append(region)
	loans(save).contacted = met
	return true


## Pays the shark in a region up to `amount` (all he has if -1); returns what was paid.
static func pay_shark(save: Dictionary, region: String, amount := -1) -> int:
	region = _key(save, region)   # organized, any shark collects the one debt
	var owed := shark_owed(save, region)
	var purse := int(save.get("pearls", 0))
	var pay := mini(owed, purse if amount < 0 else mini(amount, purse))
	if pay <= 0:
		return 0
	save.pearls = purse - pay
	var loan: Dictionary = loans(save).sharks[region]
	loan.owed = maxf(float(loan.owed) - pay, 0.0)
	if loan.owed < 0.5:
		loans(save).sharks.erase(region)
		(loans(save).get("bought", {}) as Dictionary).erase(region)   # a new loan starts at 20% again (issue #429)
		if loans(save).sharks.is_empty():
			loans(save).united = ""   # the one debt is paid: they're back to their own
			loans(save).evasion = 0
			# Every shark paid: the threat is over (issue #274).
			loans(save).threatened = 0
			loans(save).threat_letter = {}
		Achievements.count(save, "shark_repaid")
	return pay


static func is_late(save: Dictionary, region: String) -> bool:
	var loan := shark_loan(save, region)
	return not loan.is_empty() and int(save.play.get("day", 1)) > int(loan.get("due_day", 0))


## Days until a region's loan is due (negative: days late).
static func days_left(save: Dictionary, region: String) -> int:
	return int(shark_loan(save, region).get("due_day", 0)) - int(save.play.get("day", 1))


# --- Winga mail to a loan shark (issue #399) -----------------------------------------

## A region's name as shown: its main place's name ("Freeish").
static func region_name(region: String) -> String:
	var place := Travel.place(region.capitalize())
	return TranslationServer.translate(str(place.get("name", region.capitalize())))


## The regions, in the order the status screen lists them.
static func shark_regions() -> Array:
	return (_sharks().get("rate_by_region", {}) as Dictionary).keys()


static func _plea() -> Dictionary:
	return config().get("plea", {})


## The loan sharks he has met (borrowed from): the ones he can write to.
## An older save's open loans count too.
static func contacted(save: Dictionary) -> Array:
	var out: Array = (loans(save).get("contacted", []) as Array).duplicate()
	for region in loans(save).sharks:
		if not out.has(str(region)):
			out.append(str(region))
	return out


## The plea on its way to (or back from) a region's shark, or {}:
## {"sent": day, "arrives": day, "ok": bool}.
static func plea(save: Dictionary, region: String) -> Dictionary:
	return (loans(save).get("pleas", {}) as Dictionary).get(region, {})


## How many times he has asked a region's shark for more time.
static func times_asked(save: Dictionary, region: String) -> int:
	return int((loans(save).get("asked", {}) as Dictionary).get(region, 0))


## Why he can't ask a region's shark for more time from `place` now, in
## words; "" when he can.
static func plea_blocked(save: Dictionary, region: String, place: String) -> String:
	if not contacted(save).has(region):
		return TranslationServer.translate("He hasn't met this loan shark.")
	if shark_owed(save, region) <= 0:
		return TranslationServer.translate("He owes this one nothing.")
	if not plea(save, region).is_empty():
		return TranslationServer.translate("His Winga mail is on its way.")
	if not has_embassy(place):
		return TranslationServer.translate("Winga mail goes from a Forway embassy.")
	if not Winga.can_pay(save):
		return Winga.no_pearl_text()   # 1 pearl a letter (#1173)
	return ""


## A loan shark's home (issue #680): his region's capital, where his Winga
## mail goes.
static func shark_home(region: String) -> String:
	return str(_sharks().get("home_by_region", {}).get(region, region.capitalize()))


## How many days a plea takes from `place` to a region's shark and back: a
## Winga to his home and back (issue #680; Deovandski: "it would take half as
## many circles/days for a winga to travel the distance"). With the save, as
## sent right now: a day more once the day's Wingas have left.
static func reply_days(place: String, region: String, save := {}) -> int:
	var home := shark_home(region)
	return Winga.round_trip(place, home) + (Winga.wait(save, place, home) if not save.is_empty() else 0)


## The chance a region's shark says yes this time: tolerant at the start,
## less each time ('yes' in loans.json, by how many times he has asked).
static func yes_chance(save: Dictionary, region: String) -> float:
	if united(save):
		return 0.0   # organized, they all say no (issue #680)
	var odds: Array = _plea().get("yes", [0.9, 0.65, 0.4, 0.15])
	return float(odds[mini(times_asked(save, region), odds.size() - 1)])


## Sends a drawing to a region's shark asking for more time (issue #399).
## The answer is settled now, from the day and how often he has asked, so
## reloading changes nothing; it arrives after reply_days(), later when storms
## hold the Winga up (issue #1173). Returns the
## plea, or {} if he can't.
static func send_plea(save: Dictionary, region: String, place: String) -> Dictionary:
	if plea_blocked(save, region, place) != "":
		return {}
	Winga.pay(save)
	var day := int(save.play.get("day", 1))
	var rng := RandomNumberGenerator.new()
	rng.seed = ("plea|%d|%s|%d" % [day, region, times_asked(save, region)]).hash()
	var p := {"sent": day, "arrives": Winga.answer_lands(place, shark_home(region), day + Winga.wait(save, place, shark_home(region))), "ok": rng.randf() < yes_chance(save, region)}
	var pleas: Dictionary = loans(save).get("pleas", {})
	pleas[region] = p
	loans(save).pleas = pleas
	var asked: Dictionary = loans(save).get("asked", {})
	asked[region] = times_asked(save, region) + 1
	loans(save).asked = asked
	return p


## The regions whose answer Sinoi reads now: it has landed, and he's in a town
## with an embassy (elsewhere it waits: LettersToSinoi, issue #1148).
static func replies_due(save: Dictionary) -> Array:
	return answers_landed(save) if LettersToSinoi.can_get(save) else []


## The regions whose answer has landed (today or before), read or not.
static func answers_landed(save: Dictionary) -> Array:
	var day := int(save.play.get("day", 1))
	var out := []
	for region in loans(save).get("pleas", {}):
		if int(loans(save).pleas[region].get("arrives", 0)) <= day:
			out.append(str(region))
	return out


## A shark said yes and Sinoi hasn't read it yet: he keeps his word for the
## days he gave, so an answer waiting at an embassy never costs Itanema (#1148).
static func promised(save: Dictionary, region: String) -> bool:
	var p := plea(save, region)
	if p.is_empty() or not bool(p.get("ok", false)):
		return false
	var since := int(save.play.get("day", 1)) - int(p.get("arrives", 0))
	return since >= 0 and since <= int(_plea().get("extend", 5))


## Opens a region's answer: a yes moves the loan's due date on 'extend'
## days (from today if it's already late) and adds 'surcharge' times how
## often he has asked to the debt; a no changes nothing. Returns
## {"ok", "days", "added", "owed"}; {} if there's no answer.
static func open_reply(save: Dictionary, region: String) -> Dictionary:
	var p := plea(save, region)
	if p.is_empty():
		return {}
	(loans(save).pleas as Dictionary).erase(region)
	var out := {"ok": bool(p.get("ok", false)), "days": 0, "added": 0, "owed": shark_owed(save, region)}
	var loan := shark_loan(save, region)
	if not out.ok or loan.is_empty():
		return out
	var day := int(save.play.get("day", 1))
	var days := int(_plea().get("extend", 5))
	loan.due_day = maxi(int(loan.get("due_day", day)), day) + days
	loan.late = 0
	if threatened(save):   # a yes while Itanema is threatened moves the threat on too (issue #429)
		loans(save).threatened = int(loans(save).threatened) + days
	var before := float(loan.owed)
	loan.owed = before * (1.0 + float(_plea().get("surcharge", 0.1)) * maxi(times_asked(save, region), 1))
	out.days = days
	out.added = ceili(float(loan.owed)) - ceili(before)
	out.owed = shark_owed(save, region)
	return out


# --- Buying time (issue #429) --------------------------------------------------------------------

## Deovandski, 2026-12-07: "allow the option for Sinoi to do a 20% payment to
## get them to give more time. They will give a month... And then it would be
## 40%". loans.json sharks.buy_time: the share of what he owes for the 1st,
## 2nd... time (the last repeats) and the days it buys.
static func _buy_time() -> Dictionary:
	return _sharks().get("buy_time", {})


## How many months he has bought from a region's shark on this loan.
static func times_bought(save: Dictionary, region: String) -> int:
	return int((loans(save).get("bought", {}) as Dictionary).get(region, 0))


## The share of the debt the next month costs (0.2, then 0.4...).
static func buy_time_share(save: Dictionary, region: String) -> float:
	var shares: Array = _buy_time().get("share", [0.2])
	return float(shares[mini(times_bought(save, region), shares.size() - 1)])


static func buy_time_days() -> int:
	return int(_buy_time().get("days", 30))


## What the next month costs, in pearls (0 with no loan).
static func buy_time_price(save: Dictionary, region: String) -> int:
	return ceili(shark_owed(save, region) * buy_time_share(save, region))


static func can_buy_time(save: Dictionary, region: String) -> bool:
	var price := buy_time_price(save, region)
	return price > 0 and int(save.get("pearls", 0)) >= price


## Pays the share and moves the loan's last day on a month (and the threat's,
## if they're threatening Itanema). Returns the pearls paid (0: couldn't).
static func buy_time(save: Dictionary, region: String) -> int:
	if not can_buy_time(save, region):
		return 0
	region = _key(save, region)
	var price := buy_time_price(save, region)
	var loan: Dictionary = loans(save).sharks[region]
	save.pearls = int(save.get("pearls", 0)) - price
	loan.owed = maxf(float(loan.owed) - price, 0.0)
	var day := int(save.play.get("day", 1))
	loan.due_day = maxi(int(loan.get("due_day", day)), day) + buy_time_days()
	loan.late = 0
	var bought: Dictionary = loans(save).get("bought", {})
	bought[region] = times_bought(save, region) + 1
	loans(save).bought = bought
	if threatened(save):
		loans(save).threatened = int(loans(save).threatened) + buy_time_days()
	return price


# --- Deals between sharks (issue #680) ---------------------------------------------

## Deovandski, 2026-12-12: "Offer the option on a loan shark to 'deal with'
## another loan shark and get the debt paid of with the og loan shark at a
## discount a new loan be set... But keep a tracker hidden in the background,
## after about 2/3 times of this, the loan sharks will start to organize and
## talk with each other, and then suddenly the debt will be universal".
static func _deal() -> Dictionary:
	return _sharks().get("deal", {})


## What `other`'s shark takes to call it square: his debt times the discount.
static func deal_price(save: Dictionary, other: String) -> int:
	return ceili(shark_owed(save, other) * float(_deal().get("discount", 0.8)))


## Can `region`'s shark (Sinoi owes him nothing) take over `other`'s debt?
static func can_deal(save: Dictionary, region: String, other: String) -> bool:
	return region != "" and other != region and not united(save) and not threatened(save) \
		and not loans(save).sharks.has(region) and loans(save).sharks.has(other) and shark_owed(save, other) > 0


## The regions whose debt `region`'s shark would take over.
static func deals_offered(save: Dictionary, region: String) -> Array:
	var out := []
	for other in shark_regions():
		if can_deal(save, region, str(other)):
			out.append(str(other))
	return out


## `region`'s shark pays `other`'s at a discount, and Sinoi owes him that,
## due in the usual days from today. Counts toward the sharks organizing.
## Returns what he owes now (0: no deal).
static func make_deal(save: Dictionary, region: String, other: String) -> int:
	if not can_deal(save, region, other):
		return 0
	var amount := deal_price(save, other)
	var l := loans(save)
	var day := int(save.play.get("day", 1))
	l.sharks.erase(other)
	(l.get("bought", {}) as Dictionary).erase(other)
	l.sharks[region] = {"owed": float(amount), "due_day": day + int(_sharks().get("days", 30)), "late": 0}
	var met: Array = l.get("contacted", [])
	if not met.has(region):
		met.append(region)
	l.contacted = met
	l.deals = int(l.get("deals", 0)) + 1
	if int(l.get("first_deal", 0)) == 0:
		l.first_deal = day
	if int(l.deals) >= organize_at(save):
		_organize(save)
	return amount


## How many deals it takes before the sharks talk (2 or 3, hidden): picked by
## the day of the first deal, so it's the same for the same choices.
static func organize_at(save: Dictionary) -> int:
	var opts: Array = _deal().get("organize_after", [2, 3])
	if opts.is_empty():
		return 999
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("sharks-organize|%d" % int(loans(save).get("first_deal", 0)))
	return int(opts[rng.randi() % opts.size()])


## The sharks talk: every shark debt is one now, held by the region he owes
## most, due on the earliest day, and any shark collects it.
static func _organize(save: Dictionary) -> void:
	var l := loans(save)
	if l.sharks.is_empty():
		return
	var key := biggest_shark(save)
	var total := 0.0
	var due := 1 << 30
	var late := 0
	for region in l.sharks:
		var loan: Dictionary = l.sharks[region]
		total += float(loan.owed)
		due = mini(due, int(loan.get("due_day", due)))
		late = maxi(late, int(loan.get("late", 0)))
	l.sharks = {key: {"owed": total, "due_day": due, "late": late}}
	l.bought = {}
	l.united = key
	l.united_notice = true


## The map tells him once that the sharks organized.
static func united_notice(save: Dictionary) -> bool:
	return bool(loans(save).get("united_notice", false))


static func clear_united_notice(save: Dictionary) -> void:
	loans(save).erase("united_notice")


# --- Fake Skin (the nari gel; issue #268) --------------------------------------------------------------------

static func gel_price() -> int:
	return int(config().get("nari_gel", {}).get("price", 30))


static func gel_days() -> int:
	return int(config().get("nari_gel", {}).get("days", 3))


## Is Sinoi wearing a Fake Skin disguise tonight?
static func hidden(save: Dictionary) -> bool:
	return int(loans(save).get("hidden_until", 0)) >= int(save.play.get("day", 1))


## A gel is worth buying only while he owes a shark.
static func can_buy_gel(save: Dictionary) -> bool:
	return shark_total(save) > 0 and not threatened(save) and int(save.get("pearls", 0)) >= gel_price()


## Buys a Fake Skin gel: hidden for the next few days (on top of any left), one
## more evasion.
static func buy_gel(save: Dictionary) -> bool:
	if not can_buy_gel(save):
		return false
	save.pearls = int(save.pearls) - gel_price()
	var l := loans(save)
	var from := maxi(int(l.get("hidden_until", 0)), int(save.play.get("day", 1)) - 1)
	l.hidden_until = from + gel_days()
	l.evasion = int(l.get("evasion", 0)) + 1
	return true


# --- Danger ----------------------------------------------------------------------

static func _danger() -> Dictionary:
	return config().get("danger", {})


## The danger score: 0 until a shark loan is late, then the overdue debt,
## the days late and the evasion, added up.
static func danger_score(save: Dictionary) -> float:
	var d := _danger()
	var overdue := 0
	var late := 0
	for region in loans(save).sharks:
		if is_late(save, str(region)):
			overdue += shark_owed(save, str(region))
			late = maxi(late, int(loans(save).sharks[region].get("late", 0)))
	if overdue == 0:
		return 0.0
	var score := overdue / float(d.get("per_pearls_owed", 50)) + late * float(d.get("per_day_late", 2)) + int(loans(save).get("evasion", 0)) * float(d.get("per_evasion", 4))
	# Organized, they're all after him (issue #680).
	return score * (float(_deal().get("united_danger", 1.5)) if united(save) else 1.0)


## "" (no late loan), "low", "medium" or "high".
static func danger(save: Dictionary) -> String:
	if threatened(save):
		return ""
	var score := danger_score(save)
	if score <= 0.0:
		return ""
	if score >= float(_danger().get("high", 20)):
		return "high"
	if score >= float(_danger().get("medium", 8)):
		return "medium"
	return "low"


## How full the danger bar is, 0..1 (full at twice the high mark).
static func danger_fill(save: Dictionary) -> float:
	return clampf(danger_score(save) / (2.0 * float(_danger().get("high", 20))), 0.0, 1.0)


## Tonight's chance the sharks go for Itanema. While Sinoi is hidden they
## can't find him, unless the danger is high: a gel doesn't work forever.
static func roll_chance(save: Dictionary) -> float:
	var level := danger(save)
	if level == "" or (hidden(save) and level != "high"):
		return 0.0
	return float(_danger().get("roll", {}).get(level, 0.0))


# --- The sharks' threat (issue #274, option B; was issue #152's taking) ------------

## Have the loan sharks threatened Itanema (and not been paid yet)?
static func threatened(save: Dictionary) -> bool:
	return int(loans(save).get("threatened", 0)) > 0


## How many days Sinoi has to pay every shark loan once they threaten (10).
static func threat_days() -> int:
	return int(config().get("threat", {}).get("days", 10))


## The last day he can pay (0 with no threat).
static func threat_due(save: Dictionary) -> int:
	if not threatened(save):
		return 0
	return int(loans(save).threatened) + threat_days()


## Days left to pay (0 on the last day).
static func threat_days_left(save: Dictionary) -> int:
	return threat_due(save) - int(save.get("play", {}).get("day", 1))


## What he's short of paying every shark today (0: he can pay it all).
static func threat_short(save: Dictionary) -> int:
	return maxi(shark_total(save) - int(save.get("pearls", 0)), 0)


## While they threaten, a Forway embassy lends him what he's short, if he
## has no Forway loan yet (Deovandski, issue #152).
static func can_borrow_to_pay(save: Dictionary) -> bool:
	return threatened(save) and can_borrow_forway(save) and threat_short(save) > 0


static func borrow_to_pay(save: Dictionary) -> int:
	if not can_borrow_to_pay(save):
		return 0
	var amount := threat_short(save)
	save.pearls = int(save.get("pearls", 0)) + amount
	var day := int(save.play.get("day", 1))
	loans(save).forway = {"owed": float(amount), "since_day": day, "borrowed": float(amount), "last_paid": day, "to_pay_sharks": true}
	return amount


# --- Overnight -------------------------------------------------------------------

## Each night (Trip.sleep, after the day has moved on): interest on what's
## owed, the days late, and the sharks' roll. Returns "" for a quiet night,
## "threat" if he got the sharks' threat against Itanema tonight, or "lost" if the days to
## pay ran out (game over). `roll` is the dice (0..1); tests pass their own.
static func overnight(save: Dictionary, roll := -1.0) -> String:
	var l := loans(save)
	var f: Dictionary = l.forway
	# The interest stops once Forway calls the debt in (issue #327).
	if not f.is_empty() and not ForwayDebt.in_default(save):
		f.owed = float(f.owed) * (1.0 + forway_rate(save))
	# Behind on it: a warning, then Forway calls it in (issue #327).
	ForwayDebt.check(save)
	for region in l.sharks:
		var loan: Dictionary = l.sharks[region]
		loan.owed = float(loan.owed) * (1.0 + shark_rate(save, str(region)))
		if is_late(save, str(region)) and not hidden(save) and not promised(save, str(region)):
			loan.late = int(loan.get("late", 0)) + 1
	if l.sharks.keys().any(func(region): return promised(save, str(region))):
		return ""
	if threatened(save):
		return "lost" if threat_days_left(save) < 0 else ""
	if threat_waits(save):   # sent, and he hasn't got it yet: no more rolls, no days counted
		return "threat" if pick_up_threat(save) else ""
	var chance := roll_chance(save)
	if chance > 0.0:
		var dice := roll if roll >= 0.0 else night_dice(int(save.play.get("day", 1)))
		if dice < chance:
			l.threat_letter = {"arrives": int(save.play.get("day", 1))}
			return "threat" if pick_up_threat(save) else ""
	return ""


## The sharks have written, and the letter waits for him (#1176; Deovandski:
## "Make it official that sinoi has to receive the letter").
static func threat_waits(save: Dictionary) -> bool:
	return not (loans(save).get("threat_letter", {}) as Dictionary).is_empty()


## Hands him the sharks' threat, at an embassy or by a Forway official
## (LettersToSinoi.served). His days to pay count from now. Returns whether
## he got it.
static func pick_up_threat(save: Dictionary) -> bool:
	var how := LettersToSinoi.served(save, loans(save).get("threat_letter", {}))
	if how == "":
		return false
	loans(save).threat_letter = {}
	loans(save).threatened = int(save.play.get("day", 1))
	loans(save).threat_by_hand = how == "hand"
	return true


## The sharks' dice for the night of `day` (0..1), the same in every game:
## the world's rolls come from the day, never a game's own luck (Deo,
## 2026-12-12, #636: "redoing the past"). What changes from game to game is
## how much he owes, and so the chance the dice have to beat.
static func night_dice(day: int) -> float:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("sharks-night|%d" % day)
	return rng.randf()


# --- Bounties --------------------------------------------------------------------

## Today's Hash bounties at an embassy: [{"fish": id, "reward": pearls}].
## The same all day (seeded by the day and the place); none handed in twice.
static func bounties(save: Dictionary, place: String) -> Array:
	if not has_embassy(place):
		return []
	var day := int(save.get("play", {}).get("day", 1))
	var b: Dictionary = config().get("bounties", {})
	var hashes := FishCatalog.entries().filter(func(f): return f.has("hash_of"))
	if hashes.is_empty():
		return []
	var rng := RandomNumberGenerator.new()
	rng.seed = ("bounty|%d|%s" % [day, place]).hash()
	var out := []
	var done: Array = loans(save).get("bounties_done", [])
	for i in mini(int(b.get("per_day", 2)), hashes.size()):
		var fish: Dictionary = hashes[rng.randi_range(0, hashes.size() - 1)]
		var top := float((fish.get("pearls", [10, 20]) as Array)[1])
		var spread := float(b.get("spread", 0.2))
		var reward := roundi(top * float(b.get("reward", 2.5)) * rng.randf_range(1.0 - spread, 1.0 + spread))
		var key := "%d|%s|%d" % [day, place, i]
		out.append({"fish": str(fish.id), "reward": reward, "key": key, "done": done.has(key)})
	return out


## Hands a Hash fish in for a bounty: the fish leaves the backpack, the
## reward (less Forway's share, if he owes Forway) goes in the purse.
## Returns the garnish result, or {} if it couldn't.
static func claim_bounty(save: Dictionary, bag: Backpack, bounty: Dictionary) -> Dictionary:
	if bool(bounty.get("done", false)):
		return {}
	for piece in bag.fish():
		# A bounty wants a grown Hash fish: a young one doesn't count (issue #45).
		if str(piece.get("data", {}).get("fish", piece.item)) == str(bounty.fish) and not bool(piece.get("data", {}).get("young", false)):
			bag.remove(piece)
			var result := garnish(save, int(bounty.reward))
			save.pearls = int(save.get("pearls", 0)) + int(result.kept)
			var done: Array = loans(save).get("bounties_done", [])
			done.append(str(bounty.key))
			loans(save)["bounties_done"] = done
			Achievements.count(save, "bounties")
			Achievements.purse(save)
			return result
	return {}
