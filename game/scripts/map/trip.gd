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


static func night_difficulty() -> float:
	return float(config().get("night", {}).get("difficulty", 0.15))


static func night_pearls() -> float:
	return float(config().get("night", {}).get("pearls", 1.2))


## A new game's play section. The backpack starts with the starter rod in it (issue #45).
static func new_play() -> Dictionary:
	return {"intro_seen": false, "day": 1, "energy": max_energy(), "trip": {}, "backpack": Gear.starting_backpack(Bags.size_of(Bags.all()[0])), "bag": "", "loans": Loans.new_loans(), "game_over": false, "made_it": 0, "progress": Skills.new_progress(), "buff": "", "trinkets": {}, "roundie": {}, "news_seen": [], "barter_done": [], "journey": {}, "egua": {}, "hearts": {}, "offer": {}, "offer_rolled": "", "tab_colors": []}


## Starting again from zero after the game is over: the purse, the day, the
## backpack, the catches and the journal all go (settings and the test
## screens' results stay). The intro plays again.
static func start_over(save: Dictionary) -> void:
	save.catches = []
	save.journal = {}
	begin_game(save)


## Where to go after sleeping: the sharks' Winga mail if they threatened
## Itanema in the night, or, if the days to pay ran out, the ending (they take
## her, as the World Lore tells it) and then game over (issues #152, #274).
static func scene_after_sleep(result: String) -> String:
	match result:
		"threat", "lost":
			return "res://scenes/itanema.tscn"
	return "res://scenes/play_map.tscn"


## Play starts a new game (the first Play, before the intro): the purse is
## set to the starting pearls, whatever the Debug test screens added to the
## save, and the play section starts fresh (issue #72).
static func begin_game(save: Dictionary) -> void:
	save.pearls = start_pearls()
	save.play = new_play()
	save.location = Travel.start()
	Achievements.add_to_set(save, "places", Travel.start())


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
## it doesn't say; the Fihi bites half as often), times the weather's
## (issue #145: 0 means it doesn't show up today) and the season's (issue
## #160).
## `rarity` (tackle, issue #45) makes fish that bite less often bite more:
## each one's chance is multiplied by 1 + rarity x (1 - bite). `allowed`, when
## valid, keeps only the fish it returns true for (unless that leaves none).
static func pick(kind: String, night: bool, rng: RandomNumberGenerator, place := "", weather := "", season := "", rarity := 0.0, allowed := Callable()) -> Dictionary:
	var fish := pool(kind, night, place)
	if weather != "" or season != "":
		fish = fish.filter(func(f): return (weather == "" or Weather.bite(weather, f) > 0.0) and Seasons.bite(season, f) > 0.0)
	if fish.is_empty():
		fish = pool(kind, night, place)
	if fish.is_empty():
		fish = FishCatalog.entries()
	if allowed.is_valid():
		var kept := fish.filter(allowed)
		if not kept.is_empty():
			fish = kept
	var weights := []
	var total := 0.0
	for f in fish:
		var bite := float(f.get("bite", 1.0))
		var w := bite * (Weather.bite(weather, f) if weather != "" else 1.0) * Seasons.bite(season, f)
		w *= 1.0 + rarity * maxf(1.0 - bite, 0.0)
		if f.has("hash_of"):
			w *= hash_spread(place, kind)   # rarer the farther from Hifuna (issue #254)
		weights.append(w)
		total += w
	var roll := rng.randf() * total
	for i in fish.size():
		roll -= float(weights[i])
		if roll < 0.0:
			return fish[i]
	return fish[-1]


## How much more (or less) often a Hash fish bites at `place` in water of
## `kind` (issue #254; World Lore: Hifuna's radiation leeched into the ocean,
## mostly east of it, and spread through the ecosystem, rarer the farther
## away). 1 when the place isn't known. Numbers: fish.json rules.hash_spread.
static func hash_spread(place: String, kind := "") -> float:
	var r: Dictionary = FishCatalog.rules().get("hash_spread", {})
	if r.is_empty() or place == "":
		return 1.0
	var from := Travel.place(str(r.get("from", "Hifuna")))
	var here := Travel.place(place)
	if from.is_empty() or here.is_empty():
		return 1.0
	var aspect := float(r.get("aspect", 1.0))
	var far := 0.0
	for p in Travel.places():
		far = maxf(far, _map_distance(p, from, aspect))
	var t := clampf(_map_distance(here, from, aspect) / maxf(far, 0.001), 0.0, 1.0)
	var k := lerpf(float(r.get("near", 1.0)), float(r.get("far", 1.0)), t)
	if kind in ["ocean", "shore"] and float(here.get("x", 0.0)) > float(from.get("x", 0.0)):
		k *= float(r.get("east_sea", 1.0))
	return k


static func _map_distance(a: Dictionary, b: Dictionary, aspect: float) -> float:
	return Vector2((float(a.get("x", 0.0)) - float(b.get("x", 0.0))) * aspect, float(a.get("y", 0.0)) - float(b.get("y", 0.0))).length()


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


## Sleep: energy back to full, a new day, and the loans' interest. Returns ""
## normally, or what happened in the night (Loans.overnight). Where he sleeps
## and how much energy that gives is Inn.stay (issue #126), which calls this.
static func sleep(save: Dictionary) -> String:
	var play: Dictionary = save.play
	play.day = int(play.get("day", 1)) + 1
	play.trip = {}
	# His Egua's keep: a pearl a night (issue #279).
	Egua.nightly(save)
	# Loans grow overnight, and the sharks may come (issue #85).
	var outcome := Loans.overnight(save)
	play.energy = Skills.max_energy(save)
	Achievements.highest(save, "day", int(play.day))
	if outcome == "lost":
		play.game_over = true
	return outcome


## What a catch is worth (before the market's price, issue #60): its rolled
## pearls, more at night.
static func catch_value(reward: Dictionary, night: bool) -> int:
	var value := float(reward.get("pearls", 0))
	return roundi(value * (night_pearls() if night else 1.0))
