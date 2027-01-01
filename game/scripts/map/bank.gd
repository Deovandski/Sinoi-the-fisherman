class_name Bank
extends RefCounted
## Storing balls with Forway (issue #270; World Lore, Embassies & Guilds ›
## Banking Services: "Forway pays interest for storing money with it instead
## of carrying it around. The benefit is having less balls for bandits to
## steal."). Pure functions on the save; the numbers are loans.json › bank.
## - At any Forway embassy Sinoi stores balls: at once, and they grow half a
##   percent a month, a little each night (issue #893). Road events only take
##   what he carries.
## - Taking balls out waits two nights while the embassy writes to Forway,
##   then he collects them at the embassy he asked at.
## - The stranger's loan (the road event stranger_loan): a share of what he
##   carries, on a blood contract. One in three comes back three times over
##   a few days later, collected at any embassy; the rest never return.
##
##   Bank.deposit(save, 50)
##   Bank.withdraw(save, 20, "Sanbi")     # ready once a Winga has been to Forway and back
##   Bank.overnight(save)                 # interest, contracts (Trip.dawn)
##
## In the save, play.bank: {"stored": pearls (a float, interest included),
## "out": [{"amount", "place", "ready"}], "lent": [{"amount", "due",
## "pays", "quest" (its quest's id, #723)}], "back": [pearls], "broken": [pearls]}.


static func config() -> Dictionary:
	return Loans.config().get("bank", {})


## The month's rate (World Lore: half a percent a month, HusbandOutWorld #302, issue #893).
static func rate() -> float:
	return float(config().get("rate_month", 0.005))


## The night's share of it on game day `day`: the month's rate over that Vraki
## month's days (85 or 110), so a whole month of nights adds the month's rate.
static func daily_rate(day: int) -> float:
	var month: Dictionary = VrakiDate.months()[int(VrakiDate.of(day).month_index)]
	return rate() / float(maxi(int(month.get("days", 30)), 1))


## The month's rate in words: 0.005 -> "0.5%".
static func rate_text() -> String:
	var p := rate() * 100.0
	return ("%d%%" % roundi(p)) if is_equal_approx(p, roundf(p)) else ("%s%%" % String.num(p, 1))


## Nights before balls asked for at `place` can be collected: the embassy's
## Winga to Forway and back (issue #680; Deovandski: "Forway is always back to
## Forway for 'crosscheck'"), a day at Forway itself. With the save, as
## asked for right now: a day more once the day's Wingas have left. With no
## place, the old fixed wait.
static func wait_days(place := "", save := {}) -> int:
	if place == "":
		return int(config().get("wait_days", 2))
	return Winga.round_trip(place, "Forway") + (Winga.wait(save, place, "Forway") if not save.is_empty() else 0)


static func amounts() -> Array:
	return config().get("amounts", [10, 50, 100])


static func state(save: Dictionary) -> Dictionary:
	var play: Dictionary = save.get("play", {})
	if not play.has("bank") or typeof(play.bank) != TYPE_DICTIONARY:
		play["bank"] = {}
	var b: Dictionary = play.bank
	for key in ["out", "lent", "back", "broken"]:
		if not b.has(key):
			b[key] = []
	if not b.has("stored"):
		b["stored"] = 0.0
	return b


## Whole pearls stored (interest is counted in fractions, shown whole).
static func stored(save: Dictionary) -> int:
	return floori(float(state(save).stored))


## Stores up to `amount` of what he carries (all of it with -1); returns
## what was stored.
static func deposit(save: Dictionary, amount := -1) -> int:
	var carried := int(save.get("pearls", 0))
	var n := carried if amount < 0 else mini(amount, carried)
	if n <= 0:
		return 0
	save.pearls = carried - n
	var b := state(save)
	b.stored = float(b.stored) + n
	Achievements.count(save, "bank_deposits")   # Savings (issue #513)
	return n


## Whether asking for his balls at `place` sends a letter: anywhere but in
## Forway, where they are. It costs him a pearl (#1173).
static func flies(place: String) -> bool:
	return Winga.days(place, "Forway") > 0


static func can_ask(save: Dictionary, place: String) -> bool:
	return not flies(place) or Winga.can_pay(save)


## Asks for `amount` (all of it with -1) at `place`'s embassy: it leaves
## what's stored now and is ready there in wait_days(place, save) nights, or a
## night more for each storm that holds the Wingas up (issue #1173). Returns what
## was asked for.
static func withdraw(save: Dictionary, amount: int, place: String) -> int:
	var b := state(save)
	var n := stored(save) if amount < 0 else mini(amount, stored(save))
	if n <= 0 or not can_ask(save, place):
		return 0
	if flies(place):
		Winga.pay(save)
	b.stored = maxf(float(b.stored) - n, 0.0)
	var today := int(save.play.get("day", 1))
	(b.out as Array).append({"amount": n, "place": place, "ready": Winga.answer_lands(place, "Forway", today + Winga.wait(save, place, "Forway"))})
	return n


## Whether `place`'s embassy hands out `ask`: it was asked for there, or where
## it was has no embassy any more (Cruro, #1130), and then any embassy does.
static func _held_at(ask: Dictionary, place: String) -> bool:
	return str(ask.place) == place or not Loans.has_embassy(str(ask.place))


## Balls on their way to `place` (asked for there): [{"amount", "ready"}].
static func waiting_at(save: Dictionary, place: String) -> Array:
	return (state(save).out as Array).filter(func(o): return _held_at(o, place))


## Balls asked for at other embassies.
static func waiting_elsewhere(save: Dictionary, place: String) -> Array:
	return (state(save).out as Array).filter(func(o): return not _held_at(o, place))


## What's ready to collect at `place` today.
static func ready_at(save: Dictionary, place: String) -> int:
	var today := int(save.play.get("day", 1))
	var n := 0
	for o in waiting_at(save, place):
		if int(o.ready) <= today:
			n += int(o.amount)
	return n


## Collects what's ready at `place` into his purse; returns how much.
static func collect(save: Dictionary, place: String) -> int:
	var b := state(save)
	var today := int(save.play.get("day", 1))
	var n := 0
	var left := []
	for o in b.out:
		if _held_at(o, place) and int(o.ready) <= today:
			n += int(o.amount)
		else:
			left.append(o)
	b.out = left
	save.pearls = int(save.get("pearls", 0)) + n
	return n


# --- The stranger's loan --------------------------------------------------------------

static func stranger() -> Dictionary:
	return config().get("stranger", {})


## Lends a stranger a share of what he carries on a blood contract (the road
## event): whether it comes back is rolled now, and told only when it's due.
## Returns {"amount", "due"} ({"amount": 0} if he carries too little).
static func lend(save: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var s := stranger()
	var carried := int(save.get("pearls", 0))
	var share: Array = s.get("share", [0.1, 0.25])
	var n := mini(carried, maxi(roundi(carried * rng.randf_range(float(share[0]), float(share[1]))), int(s.get("min", 5))))
	if carried < int(s.get("min", 5)) or n <= 0:
		return {"amount": 0}
	save.pearls = carried - n
	var days: Array = s.get("days", [3, 6])
	var due := int(save.play.get("day", 1)) + rng.randi_range(int(days[0]), int(days[1]))
	# It becomes a quest to track (#723); the quest tells how it ends.
	var quest := Quests.add_contract(save, n, due)
	(state(save).lent as Array).append({"amount": n, "due": due, "pays": rng.randf() < float(s.get("pays", 0.3333)), "quest": quest})
	return {"amount": n, "due": due}


## What the strangers who kept their contracts owe him, at any embassy.
static func repaid(save: Dictionary) -> int:
	var n := 0
	for v in state(save).back:
		n += int(v)
	return n


static func collect_repaid(save: Dictionary) -> int:
	var n := repaid(save)
	state(save).back = []
	if n > 0:
		Quests.contracts_collected(save)
	save.pearls = int(save.get("pearls", 0)) + n
	return n


## The loans that never came back since he last looked (the embassy says
## so once, then forgets them).
static func take_broken(save: Dictionary) -> Array:
	var b := state(save)
	var out: Array = (b.broken as Array).duplicate()
	b.broken = []
	return out


# --- Overnight ----------------------------------------------------------------------

## Each new day (Trip.dawn): interest on what's stored, and the blood
## contracts that fall due: kept ones wait at any embassy, times over.
static func overnight(save: Dictionary) -> void:
	var b := state(save)
	var today := int(save.play.get("day", 1))
	b.stored = float(b.stored) * (1.0 + daily_rate(today))
	var left := []
	for l in b.lent:
		if int(l.due) > today:
			left.append(l)
		elif bool(l.pays):
			(b.back as Array).append(int(l.amount) * int(stranger().get("times", 3)))
			Quests.contract_due(save, int(l.get("quest", 0)), true, int(l.amount) * int(stranger().get("times", 3)))
		else:
			(b.broken as Array).append(int(l.amount))
			Quests.contract_due(save, int(l.get("quest", 0)), false, 0)
	b.lent = left
