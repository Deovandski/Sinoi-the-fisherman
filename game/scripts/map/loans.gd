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
	return {"forway": {}, "sharks": {}}


static func loans(save: Dictionary) -> Dictionary:
	var play: Dictionary = save.get("play", {})
	if not play.has("loans"):
		play["loans"] = new_loans()
	return play.loans


# --- Forway ----------------------------------------------------------------------

static func has_embassy(place: String) -> bool:
	return not Travel.place(place).is_empty() and not (config().get("forway", {}).get("no_embassy", []) as Array).has(place)


static func forway_amounts() -> Array:
	return (config().get("forway", {}).get("amounts", [50, 100, 200]) as Array).map(func(a): return int(a))


## Forway's daily rate for Sinoi (3%, less with Bartering).
static func forway_rate(save: Dictionary) -> float:
	return Skills.loan_rate(save, float(config().get("forway", {}).get("rate", 0.03)))


## What he owes Forway, in whole pearls (0: nothing).
static func forway_owed(save: Dictionary) -> int:
	return ceili(float(loans(save).forway.get("owed", 0.0)))


static func can_borrow_forway(save: Dictionary) -> bool:
	return forway_owed(save) == 0


static func borrow_forway(save: Dictionary, amount: int) -> bool:
	if not can_borrow_forway(save) or not forway_amounts().has(amount):
		return false
	save.pearls = int(save.get("pearls", 0)) + amount
	loans(save).forway = {"owed": float(amount), "since_day": int(save.play.get("day", 1))}
	return true


## Pays Forway up to `amount` pearls (all he has if -1); returns what was paid.
static func pay_forway(save: Dictionary, amount := -1) -> int:
	var owed := forway_owed(save)
	var pay := mini(owed, int(save.get("pearls", 0)) if amount < 0 else mini(amount, int(save.get("pearls", 0))))
	if pay <= 0:
		return 0
	save.pearls = int(save.pearls) - pay
	_reduce_forway(save, pay)
	return pay


static func _reduce_forway(save: Dictionary, pearls: int) -> void:
	var f: Dictionary = loans(save).forway
	f.owed = maxf(float(f.get("owed", 0.0)) - pearls, 0.0)
	if f.owed < 0.5:
		loans(save).forway = {}


## Money coming in (a sale, a bounty): Forway takes its share while he owes
## it. Returns {"kept": pearls for Sinoi, "forway": pearls to Forway}; the
## debt goes down by Forway's share. Doesn't touch the purse.
static func garnish(save: Dictionary, earned: int) -> Dictionary:
	var owed := forway_owed(save)
	if owed <= 0 or earned <= 0:
		return {"kept": earned, "forway": 0}
	var share := mini(owed, roundi(earned * float(config().get("forway", {}).get("garnish", 0.7))))
	_reduce_forway(save, share)
	return {"kept": earned - share, "forway": share}


# --- Overnight -------------------------------------------------------------------

## Each night: interest on what's owed. Returns "" (or, with the loan
## sharks, what they did: issue #85).
static func overnight(save: Dictionary) -> String:
	var f: Dictionary = loans(save).forway
	if not f.is_empty():
		f.owed = float(f.owed) * (1.0 + forway_rate(save))
	return ""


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
	for piece in bag.pieces:
		if str(piece.get("data", {}).get("fish", piece.item)) == str(bounty.fish):
			bag.remove(piece)
			var result := garnish(save, int(bounty.reward))
			save.pearls = int(save.get("pearls", 0)) + int(result.kept)
			var done: Array = loans(save).get("bounties_done", [])
			done.append(str(bounty.key))
			loans(save)["bounties_done"] = done
			return result
	return {}
