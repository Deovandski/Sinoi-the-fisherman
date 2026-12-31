class_name Trip
extends RefCounted
## The rules of a fishing trip (issue #59; docs/white-paper/10-main-loop.md).
## Pure functions on the save's data, so the screens stay thin and the tests
## need no running game.
##
## A trip costs a fee; Sinoi has energy bars, and each timehunk of fishing
## uses one (the Time Keeper, issue #467); when they're gone the trip is over.
## Sleeping refills them and starts a new day. Which fish bite comes from
## fish.json: its 'waters' and 'times'. Night (the Time Keeper's Nighttime) is
## harder and pays more (data/trips.json).
##
##   var r := Trip.start(save, "Sanbi", {"kind": "shore", "spot": "sanbi_docks"})
##   var fish := Trip.pick("shore", false, rng)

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
	return {"intro_seen": false, "day": 1, "energy": max_energy(), "trip": {}, "backpack": Gear.starting_backpack(Bags.size_of(Bags.all()[0])), "bag": "", "loans": Loans.new_loans(), "game_over": false, "made_it": 0, "progress": Skills.new_progress(), "buff": "", "trinkets": {}, "roundie": {}, "news_seen": [], "barter_done": [], "journey": {}, "egua": {}, "hearts": {}, "offer": {}, "offer_rolled": "", "tab_colors": [], "steen": Steen.new_habit(), "zones": {}, "clock": TimeKeeper.start(), "bar_used": 0.0, "science": {}, "quests": {"list": [], "next": 1}, "woke": TimeKeeper.DAY, "level": "", "itanema": ItanemaCare.new_state(), "guide": FirstCatch.NEW, "dev": false, "bite_misses": 0, "water_read": {}, "half_cruros": HalfCruros.new_hearts(), "guild": {}}


## Starting again after the game is over: the purse, the day, the backpack,
## the debts and the catch log all go (settings and the test screens' results
## stay). The intro plays again. He keeps the Journal, his XP and level, and
## the merchants' hearts (issue #726; Deovandski: "sinoi carry over journal
## and XP and merchant hearts"), like the achievements.
static func start_over(save: Dictionary) -> void:
	CatchLog.clear(save)
	begin_game(save)


## What a new game keeps from the last one (issue #726): his XP, level and
## skills, and the merchants' hearts in every town; the Cruros' hearts too
## (issue #959: "have Cruros have heart like merchant"), and
## the Half-Cruro guild's (it remembers him).
const CARRIED := ["progress", "hearts", "cruro_hearts", "half_cruros"]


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
	var kept := {}
	var old: Variant = save.get("play")
	if old is Dictionary:
		for key in CARRIED:
			if (old as Dictionary).has(key):
				kept[key] = (old as Dictionary)[key]
	save.pearls = start_pearls()
	save.play = new_play()
	save.play.merge(kept, true)
	save.location = Travel.start()
	DayLedger.forget()   # no card from the game before
	Achievements.add_to_set(save, "places", Travel.start())


## Fish that bite in `kind` water at that time of day, at `place` (fish
## with a 'places' list bite only there; fish with a 'habitat' only on their
## World Lore waters, like the Fihi on Lukewarm Lake: FishCatalog.lives_at()).
## `water` is the sea zone he sailed to, if any. `dusk` (TimeKeeper.is_dusk())
## is the end of the day: the day's fish still bite, and so do the ones with
## "dusk" in their 'times' (the Rusiara, whose hours in the World Lore are dusk
## and night).
static func pool(kind: String, night: bool, place := "", water := "", dusk := false) -> Array:
	var out := []
	for f in FishCatalog.entries():
		var times: Array = f.get("times", ["day", "night"])
		if (f.get("waters", []) as Array).has(kind) and (times.has("night" if night else "day") or (dusk and not night and times.has("dusk"))) \
				and FishCatalog.lives_at(f, place, kind, water):
			out.append(f)
	return out


## The fish that can bite at a spot now: the pool of the hour, or, when
## nothing of the hour lives there (Sweetlake by day, Sundeath by night), the
## other hour's, never fish from far away (#796). The trip's chips show only
## these (#800). A dusk fish alone doesn't count as the hour's: where
## nothing bites by day, dusk has the night's fish like the rest of the day.
static func biting(kind: String, night: bool, place := "", water := "", dusk := false) -> Array:
	if pool(kind, night, place, water).is_empty():
		return pool(kind, not night, place, water)
	return pool(kind, night, place, water, dusk)


## `changes` (the weather's or the season's) with only the fish that can bite
## at a spot now (#800; Deovandski: "On the fight screen, we only show the
## fish chips that are up to the location we are fishing right now"). "hash"
## (any Hash fish) stays while a Hash fish can bite there.
static func changes_here(changes: Dictionary, kind: String, night: bool, place := "", water := "", dusk := false) -> Dictionary:
	var ids := {}
	var has_hash := false
	for f in biting(kind, night, place, water, dusk):
		ids[str(f.id)] = true
		has_hash = has_hash or f.has("hash_of")
	var out := changes.duplicate(true)
	for key in ["more", "fewer", "none"]:
		if out.has(key):
			out[key] = (out[key] as Array).filter(func(id): return ids.has(str(id)) or (str(id) == "hash" and has_hash))
	return out


## The fish on the line: from the pool, each as likely as its 'bite' (1 if
## it doesn't say; the Fihi bites half as often), times the weather's
## (issue #145: 0 means it doesn't show up today) and the season's (issue
## #160).
## `rarity` (tackle, issue #45) makes fish that bite less often bite more:
## each one's chance is multiplied by 1 + rarity x (1 - bite). `allowed`, when
## valid, keeps only the fish it returns true for (unless that leaves none).
## `water` is the ocean zone he sailed to (issue #432): its Hash band, The Deep
## and its leaning fish change who bites. `bait` is the bait on the hook
## (issue #938): its fish bite Bait.factor() times as often. `glow`: the Lure
## Glow Gel shows (issue #966): the fish that eat Hotasol bite LureGlow.factor()
## times as often. `dusk`: the dusk fish bite too (pool()).
static func pick(kind: String, night: bool, rng: RandomNumberGenerator, place := "", weather := "", season := "", rarity := 0.0, allowed := Callable(), water := "", bait := "", glow := false, dusk := false) -> Dictionary:
	# Nothing of the hour lives there: the other hour's bite instead (#796).
	var hour := biting(kind, night, place, water, dusk)
	var fish := hour
	if weather != "" or season != "":
		fish = fish.filter(func(f): return (weather == "" or Weather.bite(weather, f) > 0.0) and Seasons.bite(season, f) > 0.0)
	if fish.is_empty():
		fish = hour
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
		w *= Waters.zone_bite(water, f)   # the zone's Deep and leaning fish (issue #432)
		w *= FishCatalog.habitat_bite(f, place, kind, water)   # fewer in its 'also' waters (issue #996)
		w *= Bait.factor(bait, f)   # the bait on the hook draws its fish (issue #938)
		if glow:
			w *= LureGlow.factor(f)   # the glowing lure draws the Hotasol eaters (issue #966)
		if f.has("hash_of"):
			w *= hash_spread(place, kind, water)   # rarer the farther from Hifuna (issue #254)
		weights.append(w)
		total += w
	if total <= 0.0:   # nothing bites here (no Hash fish in Fost Run): any other fish of the water
		var plain := hour.filter(func(f): return not f.has("hash_of"))
		return plain[rng.randi() % plain.size()] if not plain.is_empty() else fish[-1]
	var roll := rng.randf() * total
	for i in fish.size():
		roll -= float(weights[i])
		if roll < 0.0:
			return fish[i]
	return fish[-1]


## How old the fish on the line is (issues #45, #269): young or adult by
## today's school here, unless its age goes by the water (the Sanbi: young by
## the shore, adult in the ocean, issue #268); an adult is a legend one
## FishCatalog.legend_chance() of the time (any fish, a Hash one more often;
## the tackle's rarity raises it). Right after a snapped line (`landable_only`), a legend
## bites only if the rod (`fx`, Gear.effects) can hold it.
## `boost` multiplies the legend chance (word of a legend, Quests.legend_boost, #828).
static func age_roll(fish: Dictionary, trip: Dictionary, day: int, night: bool, fx: Dictionary, rng: RandomNumberGenerator, landable_only := false, boost := 1.0) -> Dictionary:
	var kind := str(trip.get("kind", "shore"))
	var water := str(trip.get("water", ""))   # a sea zone sailed to, else the spot's own water
	if water == "":
		water = str(Waters.spot(str(trip.get("place", "")), kind).get("water", ""))
	var age := FishCatalog.age_in(fish, kind, water)
	if age == "young" or (age == "" and rng.randf() < FishCatalog.young_share(str(trip.get("place", "")), day, night)):
		return FishCatalog.young(fish)
	if FishCatalog.can_be_legend(fish) and rng.randf() < FishCatalog.legend_chance(fish, float(fx.get("rarity", 0.0))) * boost \
			and (not landable_only or bool(fx.get("legend", false))):
		var r: Array = FishCatalog.legend_rules().get("scale", [1.5, 2.0])
		return FishCatalog.legend(fish, rng.randf_range(float(r[0]), float(r[1])))
	return fish


## How much more (or less) often a Hash fish bites at `place` in water of
## `kind` (issue #254): the water's Hash band in the World Lore (Waters,
## data/waters.json), 0 where none lives, 1 when the place isn't known.
static func hash_spread(place: String, kind := "", water := "") -> float:
	return Waters.hash_factor(place, kind, water)


## What a trip to `fishing` at `place` costs: the fee, plus each step out to
## an ocean zone farther away (issue #432; fishing "water" is the zone).
static func fee_for(place: String, fishing: Dictionary) -> int:
	return fee() + Waters.zone_steps(place, str(fishing.get("water", ""))) * Waters.step_pearls() if str(fishing.get("kind", "")) == "ocean" else fee()


## The days at sea before he fishes a zone that far out (issue #432).
static func days_for(place: String, fishing: Dictionary) -> int:
	return Waters.zone_steps(place, str(fishing.get("water", ""))) * Waters.step_days() if str(fishing.get("kind", "")) == "ocean" else 0


## Sets out: pays the fee and records the trip. Returns {"ok", "reason",
## "outcome"}: "tired" (no energy: sleep first), "gear" (the water needs a
## rod or tackle he hasn't got, issue #708: Gear.missing_for()) or "pearls"
## (can't pay the fee). An ocean zone farther out (issue #432; Deovandski: "both day and
## cost") costs more and takes days at sea first, nights on deck: the days
## pass as any night does (the loans grow, his morning Steen), and if the
## sharks come in one of them the trip is off ("night", with the night's
## "outcome" for Trip.scene_after_sleep).
static func start(save: Dictionary, place: String, fishing: Dictionary) -> Dictionary:
	var play: Dictionary = save.play
	if int(play.get("energy", 0)) <= 0:
		return {"ok": false, "reason": "tired", "outcome": ""}
	var missing := Gear.missing_for(save, fishing)
	if missing != "":
		return {"ok": false, "reason": "gear", "outcome": "", "missing": missing}
	var cost := fee_for(place, fishing)
	if int(save.get("pearls", 0)) < cost:
		return {"ok": false, "reason": "pearls", "outcome": ""}
	# What the trip brings and costs, its days at sea too, for its card at the end.
	DayLedger.start_trip(save, "fishing", place, str(fishing.get("spot", "")), str(fishing.get("water", "")))
	save.pearls = int(save.pearls) - cost
	var water := str(fishing.get("water", "")) if str(fishing.get("kind", "")) == "ocean" else ""
	if water != "":
		Waters.pick_zone(save, place, water)
	elif Waters.spots_of(place, str(fishing.get("kind", ""))).size() > 1:
		water = str(fishing.get("water", ""))   # two of a kind here (Flatland's lakes, #993): the one he picked
	for i in days_for(place, fishing):
		var outcome := Inn.sleep_as(save, Inn.DECK, 0)
		if outcome != "":
			return {"ok": false, "reason": "night", "outcome": outcome}
	# Day or night is the Time Keeper's (issue #467), as he sets out.
	play.trip = {"place": place, "kind": str(fishing.get("kind", "shore")), "spot": str(fishing.get("spot", "")), "night": TimeKeeper.is_night(save)}
	if float(fishing.get("energy_rate", 1.0)) != 1.0:
		play.trip.energy_rate = float(fishing.energy_rate)   # Endlessboil's heat (issue #708)
	if water != "":
		play.trip.water = water
	if str(fishing.get("kind", "")) == "ocean":
		Achievements.count(save, "ocean_trips")   # Open Water (issue #513)
	FirstCatch.started(save)   # the Fish button stops flashing (issue #724)
	return {"ok": true, "reason": "", "outcome": ""}


## How much faster his energy goes on this trip (Endlessboil's Boiling Lake:
## twice, issue #708).
static func energy_rate(save: Dictionary) -> float:
	# The spot's own (Endlessboil's heat), times how tired he is (#814).
	return float(save.get("play", {}).get("trip", {}).get("energy_rate", 1.0)) * Awake.drain(save) * ItanemaCare.drain(save)


static func active(save: Dictionary) -> bool:
	return not (save.get("play", {}).get("trip", {}) as Dictionary).is_empty()


## One energy bar gone (the Time Keeper spends them as he fishes, TimeKeeper.play). Returns the bars left.
static func spend_energy(save: Dictionary) -> int:
	var play: Dictionary = save.play
	play.energy = maxi(int(play.get("energy", 0)) - 1, 0)
	return int(play.energy)


static func end(save: Dictionary) -> void:
	save.play.trip = {}
	Crafting.trip_over(save)   # the Rakuja gel wears off (issue #351)
	DayLedger.end_trip(save)   # the end of trip card


## Sleep: energy back to full, a new day, and the loans' interest. Returns ""
## normally, or what happened in the night (Loans.overnight). Where he sleeps
## and how much energy that gives is Inn.stay (issue #126), which calls this.
static func sleep(save: Dictionary) -> String:
	var play: Dictionary = save.play
	play.trip = {}
	var outcome := dawn(save)
	DayLedger.slept(save)   # the day in review, before bed (#937)
	play.energy = Skills.max_energy(save)
	# He wakes at sunrise (the Time Keeper, issue #467), rested (#814).
	TimeKeeper.wake(save)
	Awake.slept(save)
	return outcome


## A new day comes, whether he slept or not (fishing through sunrise or
## waiting for it, issue #467): the day count, his Egua's keep, the loans,
## what he stored with Forway and his morning Steen. Returns what the night brought ("" for nothing).
static func dawn(save: Dictionary) -> String:
	var play: Dictionary = save.play
	DayLedger.close_day(save)   # the day in review (#937), before it ends
	play.day = int(play.get("day", 1)) + 1
	# His Egua's keep: a pearl a night (issue #279).
	Egua.nightly(save)
	# Loans grow overnight, and the sharks may come (issue #85).
	var outcome := Loans.overnight(save)
	# What's stored with Forway grows, and blood contracts fall due (issue #270).
	Bank.overnight(save)
	# His morning Steen, by himself if he has some (issue #435).
	Steen.morning(save)
	# Itanema at home: her pearls, the day's drop, gifts landing (issue #839).
	ItanemaCare.morning(save)
	Achievements.highest(save, "day", int(play.day))
	DayLedger.start_day(save)
	if outcome == "lost":
		play.game_over = true
	return outcome


## Can a net haul `fish` (issue #349; Deovandski): light and medium fish
## only, never a Hash fish (their bounties need proof of a fight), never a
## legend.
static func net_can_haul(fish: Dictionary) -> bool:
	return not fish.has("hash_of") and not FishCatalog.is_legend(fish) and Gear.weight_rank(Gear.fish_weight(fish)) <= 1


## What a catch is worth (before the market's price, issue #60): its rolled
## pearls, more at night.
static func catch_value(reward: Dictionary, night: bool) -> int:
	var value := float(reward.get("pearls", 0))
	return roundi(value * (night_pearls() if night else 1.0))
