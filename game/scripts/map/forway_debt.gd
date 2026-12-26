class_name ForwayDebt
extends RefCounted
## Forway calls in the debt (issue #327; Deovandski, 2026-12-06: "Sinoi
## would get punished if his debt got to a point where he couldn't pay off,
## like if he just keeps traveling and completely lose out all the money...
## The punishment here I think would include losing out their hearts from the
## markets, losing all his expensive belonging, not being able to use any
## Forway embassies, and still getting a lot of his pay when selling fishes
## deducted. And if the player actually pays that off, he would get access to
## the embassy again but not be able to get any more loans."). His answers of
## 2026-12-10 set the rest; the numbers are loans.json › forway › call_in.
##
## A Forway loan (Loans) goes through:
## - **warned:** the debt reached 2x what he borrowed, or 15 days passed with
##   no payment (whichever first). A Forway notice comes; any payment (a sale's
##   share counts) resets it.
## - **default:** 3x, or 30 days. Forway guards come: his hearts with every
##   market are gone, his belongings above the starter set are seized at half
##   value (gear, camps, his Egua, a bigger bag, trinkets, treasure), and his purse and
##   what he stored with Forway pay the debt at full value. The interest stops;
##   Forway takes 90% of every sale; embassies only take payments.
## - **paid off:** his badge is clear and embassies serve him again, but
##   Forway never lends to him again.
## Default never ends the game: the sharks do that, and Forway won't lend to
## pay them now (World Lore: Forway first, then the sharks).
##
##   ForwayDebt.check(save)        # each night, after the interest (Loans.overnight)
##   ForwayDebt.notice(save)       # "warning" | "default" | "paid" | "" for the map

const WARNED := "warned"
const DEFAULT := "default"
const BANNED := "banned"


static func rules() -> Dictionary:
	return Loans.config().get("forway", {}).get("call_in", {})


static func _forway(save: Dictionary) -> Dictionary:
	return Loans.loans(save).forway


## "" (no trouble), "warned", "default", or "banned" (paid off after a
## default: no more loans, ever).
static func state(save: Dictionary) -> String:
	var f := _forway(save)
	if int(f.get("default_day", 0)) > 0:
		return DEFAULT
	if int(f.get("warned_day", 0)) > 0:
		return WARNED
	if bool(Loans.loans(save).get("forway_banned", false)):
		return BANNED
	return ""


static func in_default(save: Dictionary) -> bool:
	return state(save) == DEFAULT


## Forway won't lend to him: while he owes it after a default, or ever after.
static func refuses_loans(save: Dictionary) -> bool:
	return in_default(save) or bool(Loans.loans(save).get("forway_banned", false))


## What he borrowed (an older save without it counts what he owed the first
## time it's checked).
static func borrowed(save: Dictionary) -> float:
	var f := _forway(save)
	if not f.has("borrowed"):
		f["borrowed"] = maxf(float(f.get("owed", 0.0)), 1.0)
	return float(f.borrowed)


## The last day he paid anything (at an embassy or through a sale's share).
static func last_paid(save: Dictionary) -> int:
	var f := _forway(save)
	return int(f.get("last_paid", f.get("since_day", save.get("play", {}).get("day", 1))))


static func days_unpaid(save: Dictionary) -> int:
	return int(save.get("play", {}).get("day", 1)) - last_paid(save)


## Days left to pay something before Forway calls in the debt (0 on the last).
static func days_left(save: Dictionary) -> int:
	return int(rules().get("default_days", 30)) - days_unpaid(save)


## The debt Forway calls it in at: default_times what he borrowed.
static func limit(save: Dictionary) -> int:
	return ceili(borrowed(save) * float(rules().get("default_times", 3.0)))


## The Forway notice waiting to be shown on the map ("" for none).
static func notice(save: Dictionary) -> String:
	return str(Loans.loans(save).get("forway_notice", ""))


static func clear_notice(save: Dictionary) -> void:
	Loans.loans(save).erase("forway_notice")


## Each night (Loans.overnight, after the interest): a warning or a default.
## Forway decides it in Forway and sends a Winga to where Sinoi is (issue
## #680; Deovandski: "Formalize everything communication wise to take into
## account Winga mail. Except Forway is always back to Forway for
## 'crosscheck'"): it lands days later, and only if it still holds then (paid
## in the meantime, the letter is dropped). Returns "warning", "default" or "".
static func check(save: Dictionary) -> String:
	var f := _forway(save)
	if f.is_empty() or in_default(save):
		return ""
	var kind := _kind(save)
	if kind == "":
		f.erase("letter")   # Forway's crosscheck: nothing to send any more
		return ""
	var day := int(save.play.get("day", 1))
	var letter: Dictionary = f.get("letter", {})
	# Far from Forway (Tastyleaf, 16 days) the debt can be called in while the
	# warning still flies: it lands first, and only then do the guards leave,
	# so he always has the way there to pay something (issue #1153).
	var warned := false
	if kind == "default" and str(letter.get("kind", "")) == "warning":
		if day < int(letter.arrives):
			return ""
		warned = _hand_over(save)
	if letter.is_empty() or str(letter.get("kind", "")) != kind:   # written at night, so it makes the new day's Wingas
		letter = {"kind": kind, "arrives": day + Winga.days("Forway", str(save.get("location", "Forway")))}
		f.letter = letter
	if day < int(letter.arrives):
		return "warning" if warned else ""   # the Winga is on its way
	if kind == "default":   # the guards go wherever he is; only paper waits (issue #1148)
		f.erase("letter")
		call_in(save)
		return "default"
	return "warning" if pick_up(save) else ""


## What Forway has to tell him about the loan: "warning", "default" or "".
static func _kind(save: Dictionary) -> String:
	var f := _forway(save)
	var r := rules()
	var ratio := float(f.get("owed", 0.0)) / borrowed(save)
	var idle := days_unpaid(save)
	if ratio >= float(r.get("default_times", 3.0)) or idle >= int(r.get("default_days", 30)):
		return "default"
	if int(f.get("warned_day", 0)) == 0 and (ratio >= float(r.get("warn_times", 2.0)) or idle >= int(r.get("warn_days", 15))):
		return "warning"
	return ""


## Forway's warning has landed and still holds.
static func warning_landed(save: Dictionary) -> bool:
	var l := letter(save)
	return str(l.get("kind", "")) == "warning" and int(save.play.get("day", 1)) >= int(l.get("arrives", 0)) and not in_default(save) and _kind(save) == "warning"


## Hands him Forway's warning, if one has landed and he's in a town with an
## embassy; elsewhere it waits there (issue #1148).
static func pick_up(save: Dictionary) -> bool:
	return warning_landed(save) and _hand_over(save)


static func _hand_over(save: Dictionary) -> bool:
	if not LettersToSinoi.can_get(save):
		return false
	var f := _forway(save)
	f.erase("letter")
	f.warned_day = int(save.play.get("day", 1))
	Loans.loans(save)["forway_notice"] = "warning"
	return true


## A letter from Forway on its way to Sinoi ({} for none): {"kind", "arrives"}.
static func letter(save: Dictionary) -> Dictionary:
	return _forway(save).get("letter", {})


## A payment of any kind: the clock starts again and the warning lifts.
static func paid(save: Dictionary) -> void:
	var f := _forway(save)
	if f.is_empty():
		return
	f.last_paid = int(save.get("play", {}).get("day", 1))
	f.erase("warned_day")


## The loan is paid off. After a default his badge is clear, but Forway
## never lends to him again.
static func paid_off(save: Dictionary, was_default: bool, same_day := false) -> void:
	if not same_day:   # borrowed and paid back the same day costs nothing, so it earns nothing
		Factions.loan_repaid(save, was_default)   # standing with Forway (issue #969)
	if was_default:
		Loans.loans(save)["forway_banned"] = true
		Loans.loans(save)["forway_notice"] = "paid"


## Forway calls in the debt: the guards come. Returns what was taken
## (also kept in the loan's "seized" for the notice): {"purse", "stored",
## "gear", "egua", "bag", "trinkets", "worth", "hearts"}.
static func call_in(save: Dictionary) -> Dictionary:
	var play: Dictionary = save.play
	var f := _forway(save)
	f.default_day = int(play.get("day", 1))
	f.erase("warned_day")
	Factions.loan_called_in(save)   # standing with Forway (issue #969)
	var half := float(rules().get("seize_share", 0.5))
	var taken := {"purse": 0, "stored": 0, "gear": 0, "egua": "", "bag": "", "trinkets": 0, "worth": 0, "hearts": false}
	# His hearts with every market: Forway flags his badge and tells the guilds.
	taken.hearts = not (play.get("hearts", {}) as Dictionary).is_empty()
	play.hearts = {}
	play.offer = {}
	# Belongings above the starter set, at half value.
	var worth := 0
	var bag := Bags.backpack(play)
	var starter := str(Gear.starter().get("id", "rod_light_pearl"))
	for p in bag.pieces.duplicate():
		var id := str(p.item)
		if Gear.is_gear(id) and id != starter:
			worth += int(int(Gear.entry(id).get("pearls", 0)) * half)
			taken.gear = int(taken.gear) + 1
			bag.remove(p)
		elif Junk.is_treasure(id):   # rings, pearls and gold from the water (issue #349)
			worth += int(int(p.get("data", {}).get("value", 0)) * half)
			taken.gear = int(taken.gear) + 1
			bag.remove(p)
	if not bag.pieces.any(func(p): return Gear.kind_of(str(p.item)) == "rod"):
		Gear.fit_in(bag, starter)   # he keeps a rod to fish with
	play.backpack = bag.to_dict()
	if Egua.owns(save):
		worth += Egua.sell_price(save)   # what a market pays: half the lore's price
		taken.egua = str(Egua.kind(save))
		play.egua = {}
	var first: Dictionary = Bags.all()[0]
	if str(Bags.current(play).get("id", "")) != str(first.get("id", "")):
		worth += int(int(Bags.current(play).get("pearls", 0)) * half)
		taken.bag = str(Bags.current(play).get("name", ""))
		play.bag = str(first.get("id", ""))
	# A smaller backpack (the first bag, no saddlebags): what doesn't fit is lost.
	bag = Bags.backpack(play)
	for p in bag.hand():
		bag.remove(p)
	play.backpack = bag.to_dict()
	var mine: Dictionary = play.get("trinkets", {})
	for id in mine:
		worth += int(int(Roundies.trinket(str(id)).get("pearls", 0)) * half) * int(mine[id])
		taken.trinkets = int(taken.trinkets) + int(mine[id])
	play.trinkets = {}
	taken.worth = worth
	# His purse and what he stored with Forway pay at full value (issue #270).
	var owed := ceili(float(f.get("owed", 0.0)))
	var from_purse := mini(int(save.get("pearls", 0)), owed)
	save.pearls = int(save.get("pearls", 0)) - from_purse
	taken.purse = from_purse
	owed -= from_purse
	var b := Bank.state(save)
	var stored := Bank.stored(save)
	for o in b.out:
		stored += int(o.amount)
	var from_bank := mini(stored, owed)
	taken.stored = from_bank
	if from_bank > 0:
		var left := from_bank
		var from_out := 0
		for o in b.out:
			from_out += int(o.amount)
		b.out = []
		var rest := maxi(from_out - left, 0)   # waiting balls first; any left over go back in store
		left = maxi(left - from_out, 0)
		b.stored = maxf(float(b.stored) - left, 0.0) + rest
	f.owed = maxf(float(f.get("owed", 0.0)) - from_purse - from_bank - worth, 0.0)
	f.seized = taken
	Loans.loans(save)["forway_notice"] = "default"
	if float(f.owed) < 0.5:   # everything he had covered it
		Loans.loans(save).forway = {}
		paid_off(save, true)
		Loans.loans(save)["forway_notice"] = "default"
		Loans.loans(save)["forway_seized"] = taken
	return taken


## What was seized at the default (for the notice).
static func seized(save: Dictionary) -> Dictionary:
	var f := _forway(save)
	if f.has("seized"):
		return f.seized
	return Loans.loans(save).get("forway_seized", {})
