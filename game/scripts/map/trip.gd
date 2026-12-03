class_name Trip
extends RefCounted
## The rules of a fishing trip (issue #59; docs/white-paper/10-main-loop.md).
## Pure functions on the save's data, so the screens stay thin and the tests
## need no running game.
##
## A trip costs a fee; Sinoi has energy bars, and each fish hooked uses one,
## caught or lost; when they're gone the trip is over. Sleeping refills them
## and starts a new day. Which fish bite comes from fish.json: its 'waters'
## and 'times'. Night is harder and pays more (data/trips.json).
##
##   var r := Trip.start(save, "Sanbi", {"kind": "shore", "spot": "sanbi_docks"}, false)
##   var fish := Trip.pick("shore", false, rng)
##   Trip.spend_energy(save)

const PATH := "res://data/trips.json"

static var _data := {}


static func config() -> Dictionary:
	if _data.is_empty():
		var file := FileAccess.open(PATH, FileAccess.READ)
		var parsed: Variant = JSON.parse_string(file.get_as_text()) if file != null else null
		_data = parsed if typeof(parsed) == TYPE_DICTIONARY else {}
	return _data


static func fee() -> int:
	return int(config().get("fee", 5))


static func max_energy() -> int:
	return int(config().get("energy", 10))


static func start_pearls() -> int:
	return int(config().get("start_pearls", 30))


static func backpack_size() -> Vector2i:
	var s: Array = config().get("backpack", [9, 9])
	return Vector2i(int(s[0]), int(s[1]))


static func night_difficulty() -> float:
	return float(config().get("night", {}).get("difficulty", 0.15))


static func night_pearls() -> float:
	return float(config().get("night", {}).get("pearls", 1.2))


## A new game's play section.
static func new_play() -> Dictionary:
	return {"intro_seen": false, "day": 1, "energy": max_energy(), "trip": {}, "backpack": {}, "loan": {}, "game_over": false, "progress": Skills.new_progress()}


# --- Loans and the loan sharks (issue #49) ------------------------------------------

static func loan_terms() -> Dictionary:
	var l: Dictionary = config().get("loan", {})
	return {"amount": int(l.get("amount", 25)), "repay": int(l.get("repay", 35)), "days": int(l.get("days", 5))}


static func loan(save: Dictionary) -> Dictionary:
	return save.get("play", {}).get("loan", {})


## Sinoi can borrow when he can't pay a trip and owes nothing yet.
static func can_borrow(save: Dictionary) -> bool:
	return loan(save).is_empty() and int(save.get("pearls", 0)) < fee()


static func borrow(save: Dictionary) -> bool:
	if not can_borrow(save):
		return false
	var terms := loan_terms()
	save.pearls = int(save.pearls) + terms.amount
	save.play.loan = {"owed": terms.repay, "due_day": int(save.play.get("day", 1)) + terms.days}
	return true


## Pays the loan back now, if he has the pearls.
static func repay(save: Dictionary) -> bool:
	var l := loan(save)
	if l.is_empty() or int(save.get("pearls", 0)) < int(l.owed):
		return false
	save.pearls = int(save.pearls) - int(l.owed)
	save.play.loan = {}
	return true


## Starting again from zero after the loan sharks: the purse, the day, the
## backpack, the catches and the journal all go (settings and the test
## screens' results stay). The intro plays again.
static func start_over(save: Dictionary) -> void:
	save.catches = []
	save.journal = {}
	begin_game(save)


## Where to go after sleeping: the game over screen if the sharks came.
static func scene_after_sleep(result: String) -> String:
	return "res://scenes/game_over.tscn" if result == "sharks" else "res://scenes/play_map.tscn"


## Play starts a new game (the first Play, before the intro): the purse is
## set to the starting pearls, whatever the Debug test screens added to the
## save, and the play section starts fresh (issue #72).
static func begin_game(save: Dictionary) -> void:
	save.pearls = start_pearls()
	save.play = new_play()
	save.location = Travel.start()


## Fish that bite in `kind` water at that time of day, at `place` (fish
## with a 'places' list bite only there, like the Fihi at Lukewarm Lake).
static func pool(kind: String, night: bool, place := "") -> Array:
	var out := []
	for f in FishCatalog.entries():
		var times: Array = f.get("times", ["day", "night"])
		var places: Array = f.get("places", [])
		if (f.get("waters", []) as Array).has(kind) and times.has("night" if night else "day") \
				and (places.is_empty() or places.has(place)):
			out.append(f)
	return out


## The fish on the line: from the pool, each as likely as its 'bite' (1 if
## it doesn't say; the Fihi bites half as often).
static func pick(kind: String, night: bool, rng: RandomNumberGenerator, place := "") -> Dictionary:
	var fish := pool(kind, night, place)
	if fish.is_empty():
		fish = FishCatalog.entries()
	var total := 0.0
	for f in fish:
		total += float(f.get("bite", 1.0))
	var roll := rng.randf() * total
	for f in fish:
		roll -= float(f.get("bite", 1.0))
		if roll < 0.0:
			return f
	return fish[-1]


## Sets out: pays the fee and records the trip. Returns {"ok", "reason"}:
## "tired" (no energy: sleep first) or "pearls" (can't pay the fee).
static func start(save: Dictionary, place: String, fishing: Dictionary, night: bool) -> Dictionary:
	var play: Dictionary = save.play
	if int(play.get("energy", 0)) <= 0:
		return {"ok": false, "reason": "tired"}
	if int(save.get("pearls", 0)) < fee():
		return {"ok": false, "reason": "pearls"}
	save.pearls = int(save.pearls) - fee()
	play.trip = {"place": place, "kind": str(fishing.get("kind", "shore")), "spot": str(fishing.get("spot", "")), "night": night}
	return {"ok": true, "reason": ""}


static func active(save: Dictionary) -> bool:
	return not (save.get("play", {}).get("trip", {}) as Dictionary).is_empty()


## One fish hooked: one bar gone. Returns the bars left.
static func spend_energy(save: Dictionary) -> int:
	var play: Dictionary = save.play
	play.energy = maxi(int(play.get("energy", 0)) - 1, 0)
	return int(play.energy)


static func end(save: Dictionary) -> void:
	save.play.trip = {}


## Sleep: energy back to full, and a new day. Returns "" normally, "repaid"
## when a loan fell due and was paid, "sharks" when it couldn't be.
static func sleep(save: Dictionary) -> String:
	var play: Dictionary = save.play
	play.energy = Skills.max_energy(save)
	play.day = int(play.get("day", 1)) + 1
	play.trip = {}
	# A loan past its day: paid from his purse if he can, else the sharks.
	var l := loan(save)
	if not l.is_empty() and int(play.day) > int(l.get("due_day", 0)):
		if repay(save):
			return "repaid"
		play.game_over = true
		return "sharks"
	return ""


## What a catch is worth (before the market's price, issue #60): its rolled
## pearls, more at night.
static func catch_value(reward: Dictionary, night: bool) -> int:
	var value := float(reward.get("pearls", 0))
	return roundi(value * (night_pearls() if night else 1.0))
