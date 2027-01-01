class_name RoadEvents
extends RefCounted
## Events on the road between towns (issue #253). Their words, choices and what
## they cost or give are data/road_events.json; how likely each is and where it
## happens is Vraki Atlas's, copied into data/encounters.json
## (tools/encounters.py; Deovandski, 2026-12-26: "set it at the atlas level and
## have that game just inherit it").
## Like the West March campaign's travel, every circle of a trip rolls once:
## an encounter from the region's table, an omen (a sign or a rumour), or
## nothing. Like the weather (issue #145), a roll comes from the day, the road
## and the circle, never from chance at the moment, so reloading changes
## nothing and Danger sense (skills.json "danger") can see it coming. A circle
## is a day and a night (issue #260): Sinoi sleeps at every circle (a
## campfire, a road inn or rough: RoadNights). The season sets the odds: a
## little more trouble in summer, less in winter, and one kind of event more
## likely in each season (fauna in spring, bandits and plants in summer...;
## plants rarer in winter, issue #901).
##
##   var plan := RoadEvents.plan(day, Travel.find("Sanbi", "Forway"))   # [{"i", "kind", "id"}]
##   var lines := RoadEvents.apply(save, choice.do, rng)                  # what it cost or gave

const PATH := "res://data/road_events.json"
const ATLAS_PATH := "res://data/encounters.json"
## Where the World Lore's fauna, flora and beasts live (issue #998;
## tools/habitats.py), for events and finds placed by the lore (issue #999).
const LANDS_PATH := "res://data/habitats.json"

static var _data := {}
static var _rare := {}
static var _lands := {}


## The game's events and the Atlas's numbers as one: the Atlas's "chances",
## "seasons", "danger" and "ground", and on each event and roadside find where
## it happens and how likely it is. The events keep road_events.json's order,
## which the rolls go by.
static func config() -> Dictionary:
	if _data.is_empty():
		_data = _read(PATH)
		var atlas := _read(ATLAS_PATH)
		for section in ["chances", "seasons", "danger", "ground"]:
			_data[section] = atlas.get(section, {})
		for e in _data.get("events", []):
			(e as Dictionary).merge(atlas.get("events", {}).get(str(e.id), {}))
		for f in _data.get("forage", []):
			(f as Dictionary).merge(atlas.get("finds", {}).get(str(f.item).trim_prefix("junk_"), {}))
	return _data


static func _read(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	var parsed: Variant = JSON.parse_string(file.get_as_text()) if file != null else null
	return parsed if typeof(parsed) == TYPE_DICTIONARY else {}


## Nights on the road for a trip of `circles`: one at every circle
## (Deovandski, 2026-12-04: "1 circle = 1 night").
static func nights_for(circles: int) -> int:
	return maxi(circles, 0)


## The season's odds: {"rate": encounter chance multiplier, "kinds": {kind: weight}}.
static func season_odds(season: String) -> Dictionary:
	var s: Dictionary = config().get("seasons", {}).get(season, {})
	return {"rate": float(s.get("rate", 1.0)), "kinds": s.get("kinds", {})}


## The chance of an encounter at a circle in `season`.
static func encounter_chance(season: String) -> float:
	return float(config().get("chances", {}).get("encounter", 0.1)) * float(season_odds(season).rate)


## How likely event `e` is to be the one met in `season` (its kind's weight),
## and on circle `here` (Travel.circle_at: the lore map's Danger types, #983,
## #991): a faction's or a bandit event by the bandits' level, the weather's by
## nature's, an animal's or a Hash creature's by the circle's Hash band.
static func weight(e: Dictionary, season: String, here: Dictionary = {}) -> float:
	var w := float(season_odds(season).kinds.get(str(e.get("kind", "")), 1.0)) * float(e.get("weight", 1.0))
	if grounded(e) and here.has("lands"):   # rarer where the lore has it only "also" (#999)
		w *= lore_match(e, here)
	if e.has("faction") and (here.get("reaches", []) as Array).has(str(e.faction)):   # ground it only reaches into
		w *= float(ground_rules().get("reaches", 0.35))
	if here.is_empty() or is_good(e):   # a stray Egua isn't a danger
		return w
	var type := danger_type(e)
	return w if type == "" else w * _danger(type, "weight", here)


## What's rougher than a road on `trip`, said before he goes and never in his
## way (Deovandski, 2026-12-25: the player takes "control more. And face the
## consequences"): [{"icon", "count" (circles), "title", "text"}].
static func warnings(trip: Dictionary) -> Array:
	var out := []
	var off := Travel.off_road(trip)
	if off > 0:
		out.append({"icon": "campfire", "count": off, "title": TranslationServer.translate("Off the road"),
			"text": TranslationServer.translate_plural("%d circle has no road: no fare, no inn and no bunk there, and a lot more trouble.", "%d circles have no road: no fare, no inn and no bunk there, and a lot more trouble.", off) % off})
	if Travel.past_castle(trip):   # only on the days it isn't moody (#1174)
		out.append({"icon": "danger", "count": 0, "title": TranslationServer.translate("Past Bahyum"),
			"text": TranslationServer.translate("The Moody Castle is calm today, so this road goes right past it. Sinoi won't stop there.")})
	var desert := Travel.circles_in(trip, "Gandew Desert")
	if desert > 0:
		out.append({"icon": "day", "count": desert, "title": TranslationServer.translate("The desert"),
			"text": TranslationServer.translate_plural("%d circle crosses the desert, with its sandstorms and sand worms.", "%d circles cross the desert, with its sandstorms and sand worms.", desert) % desert})
	return out


## Which danger type an event goes by ("bandits", "nature" or "hash"), ""
## none: a faction's event by the bandits, the rest by kind.
static func danger_type(e: Dictionary) -> String:
	if e.has("faction"):
		return "bandits"
	return str(config().get("danger", {}).get("kinds", {}).get(str(e.get("kind", "")), ""))


## What circle `here`'s level of danger `type` ("bandits" and "nature", 1 Low
## to 3 High, or "hash", band 1 Most to 5 Rarest) does to `what`: the "chance"
## of an encounter, or the "weight" of the type's own events.
static func _danger(type: String, what: String, here: Dictionary) -> float:
	var levels: Array = here.get("danger", [1, 1])
	var level: int = {"bandits": int(levels[0]), "nature": int(levels[1]), "hash": int(here.get("hash", 5))}[type]
	var by: Array = config().get("danger", {}).get("types", {}).get(type, {}).get(what, [1.0])
	return float(by[clampi(level - 1, 0, by.size() - 1)])


## How much likelier an encounter is on circle `here` than the plain chance:
## the bandits', nature's and the Hash band's factors, averaged (#991: like the
## West March campaign, band 1 widens the roll most, band 2 a little, and
## bands 3 to 5 count as the calmest level), and more again off the road.
static func danger_factor(here: Dictionary) -> float:
	if (here.get("danger", []) as Array).size() < 2:
		return 1.0
	var f := (_danger("bandits", "chance", here) + _danger("nature", "chance", here) + _danger("hash", "chance", here)) / 3.0
	return f * float(ground_rules().get("off_road", 1.0)) if bool(here.get("off_road", false)) else f


## True for an event that's no trouble (the music plays on).
static func is_good(e: Dictionary) -> bool:
	return bool(e.get("good", false))


## The kinds of road event, the order Dev Mode groups them in (Debug › Road
## events): every event has one kind, and the seasons go by it.
const KINDS := ["people", "bandits", "fauna", "hash", "flora", "weather"]


## A kind's name for Dev Mode.
static func kind_name(kind: String) -> String:
	match kind:
		"people":
			return TranslationServer.translate("People")
		"bandits":
			return TranslationServer.translate("Bandits")
		"fauna":
			return TranslationServer.translate("Animals")
		"hash":
			return TranslationServer.translate("Hash creatures")
		"flora":
			return TranslationServer.translate("Plants")
		"weather":
			return TranslationServer.translate("Weather")
	return kind


## The events grouped by kind, in KINDS' order (a kind not in KINDS after
## them): [{"kind", "name", "events": [event]}], each group's events in
## road_events.json's order. A kind with no events is left out.
static func groups() -> Array:
	var kinds: Array = KINDS.duplicate()
	for e in config().get("events", []):
		if not kinds.has(str(e.get("kind", ""))):
			kinds.append(str(e.get("kind", "")))
	var out := []
	for kind in kinds:
		var list := (config().get("events", []) as Array).filter(func(e): return str(e.get("kind", "")) == kind)
		if not list.is_empty():
			out.append({"kind": kind, "name": kind_name(kind), "events": list})
	return out


static func event(id: String) -> Dictionary:
	for e in config().get("events", []):
		if str(e.id) == id:
			return e
	return {}


static func omen(id: String) -> Dictionary:
	for o in config().get("omens", []):
		if str(o.id) == id:
			return o
	return {}


## The encounters that can happen in `region`. With `factions` (the lore
## ids whose ground the circle is on, #983), a faction's event happens only on
## its ground: anywhere there when it names no regions, else in those too. A
## Hash creature's ("hash_bands", #991) only on a circle of those bands. An
## event that names its World Lore entry ("lore"), its lands ("lands") or a
## town it keeps near ("near") happens only on a circle there (issue #999),
## so only with `spot` (spot_at()); one that names its road ("road", #1090)
## only on that one.
static func events_in(region: String, factions: Variant = null, band := 0, spot: Dictionary = {}) -> Array:
	return (config().get("events", []) as Array).filter(func(e): return can_meet(e, region, factions, band, spot))


static func can_meet(e: Dictionary, region: String, factions: Variant, band := 0, spot: Dictionary = {}) -> bool:
	var regions: Array = e.get("regions", [])
	if e.has("hash_bands") and not (e.hash_bands as Array).has(float(band)) and not (e.hash_bands as Array).has(band):
		return false
	if grounded(e):
		return lore_match(e, spot) > 0.0
	if not e.has("faction"):
		return regions.has(region)
	if factions == null:   # no ground known: its regions, as before
		return regions.has(region)
	if not (factions as Array).has(str(e.faction)):
		return false
	return regions.is_empty() or regions.has(region) or (bool(e.get("off_road", false)) and bool(spot.get("off_road", false)))


## What circle `k` of a leg holds on the lore map: {"danger", "hash", "factions"}.
static func ground(leg: Dictionary) -> Dictionary:
	return Travel.circle_at(str(leg.get("from", "")), str(leg.get("to", "")), int(leg.get("k", 0)), str(leg.get("via", "")))


# --- The World Lore's lands (issue #999) -------------------------------------------------------

## The World Lore's land areas and who lives on them (habitats.json, from
## the lore's habitats.json): {"areas": {id: name}, "entries": {name:
## {"group", "main", "also"}}}, each entry's land areas only (its waters left
## out), and only the entries that have some.
static func lands_data() -> Dictionary:
	if _lands.is_empty():
		var lore := _read(LANDS_PATH)
		var areas := {}
		for a in lore.get("areas", []):
			areas[str(a.id)] = str(a.get("name", a.id))
		var entries := {}
		for e in lore.get("entries", []):
			var main := (e.get("main", []) as Array).filter(func(x): return areas.has(str(x)))
			var also := (e.get("also", []) as Array).filter(func(x): return areas.has(str(x)))
			if not main.is_empty() or not also.is_empty():
				entries[str(e.name)] = {"group": str(e.get("group", "")), "main": main, "also": also}
		_lands = {"areas": areas, "entries": entries}
	return _lands


## Everything circle `i` of `trip` is: its leg ({"from", "to", "via",
## "region", "k", "n"}), its ground on the lore map ({"danger", "hash",
## "factions"}) and its lands ({"lands"}, issue #999).
static func spot_at(trip: Dictionary, i: int) -> Dictionary:
	var leg := leg_at(trip, i)
	if leg.is_empty():
		return {}
	var spot := leg.duplicate()
	spot.merge(ground(leg), true)
	if not spot.has("lands"):
		spot["lands"] = []
	return spot


## The Atlas's rules for the ground: "reaches" (how likely a faction's event
## is where it only reaches in), "off_road" (how much likelier an encounter is
## where no road goes) and, for events and finds placed by the World Lore,
## "also" (how likely where the entry is only also found), "near" (how many
## circles from a town count as near it) and "off" (the regions where none
## happen: the sea lanes).
static func ground_rules() -> Dictionary:
	return config().get("ground", {})


## True for an event or a find placed by the World Lore: it names its entry
## ("lore"), its lands ("lands") or a town it keeps near ("near").
static func grounded(e: Dictionary) -> bool:
	return e.has("lore") or e.has("lands") or e.has("near")


## The World Lore entries an event or find names.
static func lore_names(e: Dictionary) -> Array:
	return (e.get("lore", []) as Array).map(func(x): return str(x))


## How well circle `spot` (spot_at()) fits an event or find placed by the
## World Lore: 1 where its entry lives ("main"), on its lands or near its
## town, "also" where the entry is only also found, 0 elsewhere, on the sea
## lanes, and when the circle isn't known.
static func lore_match(e: Dictionary, spot: Dictionary) -> float:
	if spot.is_empty() or not spot.has("lands"):
		return 0.0
	var rules := ground_rules()
	if (rules.get("off", []) as Array).has(str(spot.get("region", ""))):
		return 0.0
	if not on_road(e, spot):
		return 0.0
	var lands: Array = spot.lands
	for land in e.get("lands", []):
		if lands.has(str(land)):
			return 1.0
	var near := int(rules.get("near", 2))
	for town in e.get("near", []):
		var k := int(spot.get("k", 0))
		var n := int(spot.get("n", 0))
		if (str(spot.get("from", "")) == str(town) and k < near) or (str(spot.get("to", "")) == str(town) and n - 1 - k < near):
			return 1.0
	var entries: Dictionary = lands_data().get("entries", {})
	var best := 0.0
	for name in lore_names(e):
		var entry: Dictionary = entries.get(name, {})
		for land in entry.get("main", []):
			if lands.has(str(land)):
				return 1.0
		for land in entry.get("also", []):
			if lands.has(str(land)):
				best = float(rules.get("also", 0.35))
	return best


## Whether circle `spot` is on the event's own road ("road": the towns at its
## two ends, either way round; issue #1090). True for one that names none.
static func on_road(e: Dictionary, spot: Dictionary) -> bool:
	var road: Array = e.get("road", [])
	return road.is_empty() or (road.has(str(spot.get("from", ""))) and road.has(str(spot.get("to", ""))))


## Which leg circle `i` (0-based, counted over the whole trip) is on:
## {"from", "to", "region", "k"} (k: the circle's place on its leg).
static func leg_at(trip: Dictionary, i: int) -> Dictionary:
	var left := i
	for leg in trip.get("legs", []):
		var n := int(leg.circles)
		if left < n:
			# The road's table, or its circle's zone's (the desert's edge, HusbandOutWorld M29).
			var zone := str(Travel.circle_at(str(leg.from), str(leg.to), left, str(leg.get("via", ""))).get("region", ""))
			return {"from": str(leg.from), "to": str(leg.to), "via": str(leg.get("via", "")), "region": zone if zone != "" else _region(str(leg.from), str(leg.to)), "k": left, "n": n}
		left -= n
	return {}


## The place circle `i` of `trip` is nearer: its leg's start for the first
## half of the leg, its end after (issue #375: the fish there are the ones
## a school brings past the boat).
static func near_place(trip: Dictionary, i: int) -> String:
	var leg := leg_at(trip, i)
	if leg.is_empty():
		return ""
	return str(leg.from) if float(leg.k) < float(leg.n) / 2.0 else str(leg.to)


## A fish from a school passing the boat near `place` (issue #375): one that
## bites in the open ocean there by day this season, the bigger kinds the
## likelier ('school' in road_events.json: each kind's chance is its bite
## times its biggest size over the smallest one's, to the 'bigger' power).
## Always an adult. {} if none bite there.
static func school_fish(place: String, day: int, rng: RandomNumberGenerator) -> Dictionary:
	var cfg: Dictionary = config().get("school", {})
	var season := Seasons.of(day)
	var pool := Trip.pool(str(cfg.get("water", "ocean")), false, place).filter(func(f): return Seasons.bite(season, f) > 0.0)
	if pool.is_empty():
		return {}
	var smallest := INF
	for f in pool:
		smallest = minf(smallest, float((f.get("size_cm", [1, 1]) as Array)[1]))
	var weights := []
	var total := 0.0
	for f in pool:
		var big := float((f.get("size_cm", [1, 1]) as Array)[1]) / maxf(smallest, 1.0)
		var w := float(f.get("bite", 1.0)) * Seasons.bite(season, f) * pow(big, float(cfg.get("bigger", 1.0)))
		weights.append(w)
		total += w
	var roll := rng.randf() * total
	for i in pool.size():
		roll -= float(weights[i])
		if roll < 0.0:
			return pool[i]
	return pool[-1]


## Lands a fish from a passing school (issue #375): rolled as on a hot
## streak ('school.streak' catches in a row), so bigger and finer than
## usual, then counted like any catch (journal, achievements, XP) and put
## in the backpack, or in its hand if there's no room. Returns the line
## for the event card, or {} if no fish bite there.
static func land_school_fish(save: Dictionary, place: String, rng: RandomNumberGenerator) -> Dictionary:
	var play: Dictionary = save.play
	var day := int(play.get("day", 1))
	var fish := school_fish(place, day, rng)
	if fish.is_empty():
		return {}
	var reward := CatchReward.roll(fish, int(config().get("school", {}).get("streak", 5)), 0.5, rng)
	var data := {"fish": str(fish.id), "quality": int(reward.quality), "size_cm": float(reward.size_cm),
		"value": Trip.catch_value(reward, false), "night": false, "place": place,
		"caught_at": Time.get_datetime_string_from_system(true)}
	var entry := {"fish": data.fish, "pearls": 0, "quality": data.quality, "size_cm": data.size_cm, "streak": 0,
		"caught_at": data.caught_at, "day": day, "place": place, "night": false}
	CatchLog.add(save, entry)
	Journal.record(save.journal, entry)
	Achievements.caught(save, fish, false)
	var xp := Skills.xp_for(fish, save)
	Skills.add_xp(save, xp)
	var bag := Bags.backpack(play)
	var piece := bag.add_to_hand(str(fish.id), 0, data)
	var cell := bag.first_fit(piece)
	if cell.x >= 0:
		bag.place(piece, cell)
	play.backpack = bag.to_dict()
	return {"what": "catch", "amount": 1, "name": FishCatalog.display_name(fish), "size_cm": float(reward.size_cm),
		"quality": TranslationServer.translate(str(reward.quality_name)), "xp": xp, "packed": cell.x >= 0}


static func _region(a: String, b: String) -> String:
	for r in Travel.routes():
		if (str(r.from) == a and str(r.to) == b) or (str(r.from) == b and str(r.to) == a):
			return str(r.get("region", ""))
	return ""


## What circle `i` of `trip` holds on game day `day`: {} (nothing),
## {"kind": "encounter", "id"}, {"kind": "omen", "id"} or, word of a legend
## (#828, the road half of #728), {"kind": "legend", "fish", "place"}.
## `cut` comes off the encounter chance (an Egua, a wagon: issue #279), and
## `fewer` is the share of bandits who let him by (Travel.fewer_bandits, #1162).
## `met_before` counts the events with dice of their own he has met (met()).
static func roll(day: int, trip: Dictionary, i: int, cut := 0.0, lamp := false, fewer := 0.0, met_before := {}) -> Dictionary:
	var leg := leg_at(trip, i)
	if leg.is_empty():
		return {}
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("road|%d|%s|%s|%d" % [day, leg.from, leg.to, int(leg.k)])
	var season := Seasons.of(day)
	# The circle's danger, Hash band and factions, from the lore map (#983,
	# #991), and its lands (#999).
	var here := spot_at(trip, i)
	for id in _own_dice():
		if _dice("own|" + str(id), day, leg) < _own_chance(str(id), trip, leg, here, met_before):
			return {"kind": "encounter", "id": str(id)}
	var chance := maxf(encounter_chance(season) * danger_factor(here) - cut, 0.0)
	var r := rng.randf()
	var pool := _pool(leg, here)
	if r < chance and not pool.is_empty():
		var total := 0.0
		for e in pool:
			total += weight(e, season, here)
		var pick := rng.randf() * total
		var met: Dictionary = pool[pool.size() - 1]
		for e in pool:
			pick -= weight(e, season, here)
			if pick <= 0.0:
				met = e
				break
		# A lit Fost Lamp (issue #750): beasts keep away from a camp by salt water.
		if lamp and lamp_keeps_off(str(met.id), str(leg.region)) and rng.randf() < float(Crafting.rules().get("lamp", {}).get("share", 0.5)):
			return {}
		# Bandits think twice about a wagon with adventurers and guards on it
		# (#1162). A roll of its own, so no other trouble takes their place.
		if fewer > 0.0 and str(met.kind) == "bandits" and RoadGuards.is_trouble(met) and _by_wagon(leg, here) and _shy(day, leg) < fewer:
			return {}
		return {"kind": "encounter", "id": str(met.id)}
	var omens: Array = config().get("omens", [])
	var omen := float(config().get("chances", {}).get("omen", 0.07))
	if r < chance + omen and not omens.is_empty():
		return {"kind": "omen", "id": str(omens[rng.randi() % omens.size()].id)}
	var legend := float(config().get("chances", {}).get("legend", 0.0))
	if r < chance + omen + legend:
		var word := legend_word(trip, leg, rng)
		if not word.is_empty():
			return word
	# Something by the roadside (issue #747): after the rest, so their rolls
	# stay as they were.
	if r >= chance + omen + legend and r < chance + omen + legend + float(config().get("chances", {}).get("forage", 0.0)):
		var found := roadside(str(leg.region), rng, here)
		if not found.is_empty():
			return found
	return {}


## True where a wagon carries him: on land, on a road.
static func _by_wagon(leg: Dictionary, here: Dictionary) -> bool:
	return not bool(here.get("off_road", false)) and not Travel.water_on(str(leg.from), str(leg.to), int(leg.k), str(leg.get("via", "")))


## How bold the bandits are on that day and circle, 0 to 1: the same in every game.
static func _shy(day: int, leg: Dictionary) -> float:
	return _dice("shy", day, leg)


static func _dice(what: String, day: int, leg: Dictionary) -> float:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s|%d|%s|%s|%d" % [what, day, leg.from, leg.to, int(leg.k)])
	return rng.randf()


# --- Events with dice of their own (Perderhora, #1175) -------------------------------

## The events that never come up with the others, somebody rare: id -> the
## event. Its 'one_in' is Vraki Atlas's (encounters.json).
static func _own_dice() -> Dictionary:
	if _rare.is_empty():
		for e in config().get("events", []):
			if e.has("one_in"):
				_rare[str(e.id)] = e
	return _rare


## What a circle's own encounter can be: every event of its ground but those.
static func _pool(leg: Dictionary, here: Dictionary) -> Array:
	return events_in(str(leg.region), here.get("factions") if here.has("factions") else null, int(here.get("hash", 0)), here).filter(func(e): return not e.has("one_in"))


## The chance of event `id` at circle `here`: one trip along its road in
## "one_in" the first time, half that once he has met it, a third after two
## times… (Deovandski: "make it 1/10, then it becomes 1/20, then 1/30..."),
## shared out over the circles it can happen on.
static func _own_chance(id: String, trip: Dictionary, leg: Dictionary, here: Dictionary, met_before: Dictionary) -> float:
	var e := event(id)
	if e.is_empty() or not can_meet(e, str(leg.region), here.get("factions") if here.has("factions") else null, int(here.get("hash", 0)), here) or lore_match(e, here) <= 0.0:
		return 0.0
	var circles := range(int(trip.circles)).filter(func(k): return lore_match(e, spot_at(trip, k)) > 0.0).size()
	var whole := 1.0 / (float(_own_dice()[id].one_in) * (int(met_before.get(id, 0)) + 1))
	return 1.0 - pow(1.0 - whole, 1.0 / maxi(circles, 1))


## How often he has met each event with dice of its own: id -> times.
static func met(save: Dictionary) -> Dictionary:
	return save.get("play", {}).get("road_met", {})


## He met event `id` on the road.
static func count_met(save: Dictionary, id: String) -> void:
	if not _own_dice().has(id):
		return
	var times := met(save).duplicate()
	times[id] = int(times.get(id, 0)) + 1
	save.play["road_met"] = times


## What an Emerenthy does on encounter `id` (issue #967): "easier" (its
## game plays two steps easier), "pass" (the Wood People guide him past) or
## "" (nothing).
static func torch_for(id: String) -> String:
	var em: Dictionary = config().get("emerenthy", {})
	if (em.get("pass", []) as Array).has(id):
		return "pass"
	if (em.get("easier", []) as Array).has(id):
		return "easier"
	return ""


## How much easier an Emerenthy makes the game (a share of the difficulty).
static func torch_ease() -> float:
	return float(config().get("emerenthy", {}).get("steps", 2)) * 0.1


## Uses one Emerenthy from the backpack, if he has one (issue #967).
static func use_torch(save: Dictionary) -> bool:
	var bag := Bags.backpack(save.play)
	for p in bag.pieces:
		if str(p.item) == "junk_emerenthy":
			bag.remove(p)
			save.play.backpack = bag.to_dict()
			return true
	return false


## Whether a Fost Lamp keeps this encounter away on a road in `region`
## (any road unless the rules name "regions").
static func lamp_keeps_off(id: String, region: String) -> bool:
	var lr: Dictionary = Crafting.rules().get("lamp", {})
	var regions: Array = lr.get("regions", [])   # none: every road (Deovandski, #750: "keeps beasts away anywhere")
	return (lr.get("events", []) as Array).has(id) and (regions.is_empty() or regions.has(region))


## What Sinoi can pick by the roadside in `region` (road_events.json
## "forage"): {"kind": "forage", "item", "count"}, or {} when nothing grows there.
## A find that names its World Lore entry grows only where the lore puts it
## (issue #999: on circle `spot`, spot_at()), rarer where it's only "also" found.
static func roadside(region: String, rng: RandomNumberGenerator, spot: Dictionary = {}) -> Dictionary:
	var pool := []
	var weights := []
	var total := 0.0
	for found in forage_pool(region, spot):
		pool.append(found[0])
		weights.append(found[1])
		total += float(found[1])
	if pool.is_empty():
		return {}
	var pick := rng.randf() * total
	var f: Dictionary = pool[pool.size() - 1]
	for j in pool.size():
		pick -= float(weights[j])
		if pick <= 0.0:
			f = pool[j]
			break
	var c: Array = f.get("count", [1, 1])
	return {"kind": "forage", "item": str(f.item), "count": rng.randi_range(int(c[0]), int(c[1]))}


## What can be picked by the roadside in `region` on circle `spot`, in
## road_events.json's order: [[find, weight]] (roadside(); Dev Mode's odds).
static func forage_pool(region: String, spot: Dictionary = {}) -> Array:
	var out := []
	for f in config().get("forage", []):
		var w := lore_match(f, spot) if grounded(f) else (1.0 if (f.get("regions", []) as Array).has(region) else 0.0)
		if w > 0.0:
			out.append([f, w])
	return out


## Puts `count` of `item` (a junk.json item) in the backpack, or his hands when
## it doesn't fit. Returns how many fit.
static func give_items(save: Dictionary, item: String, count: int) -> int:
	var bag := Bags.backpack(save.play)
	var packed := 0
	for i in count:
		var e := Junk.entry(item)
		var p: Array = e.get("pearls", [0, 0])
		var value := int(round((float(p[0]) + float(p[1])) / 2.0))
		var piece := bag.add_to_hand(item, 0, Junk.catch_data(e, value, str(save.get("location", ""))))
		var cell := bag.first_fit(piece)
		if cell.x >= 0:
			bag.place(piece, cell)
			packed += 1
	save.play.backpack = bag.to_dict()
	return packed


## Picks a roadside find (a roll of kind "forage") and says so.
static func forage_words(save: Dictionary, roll: Dictionary) -> String:
	var item := str(roll.get("item", ""))
	var n := int(roll.get("count", 1))
	var packed := RoadEvents.give_items(save, item, n)
	var name := TranslationServer.translate(str(Junk.entry(item).get("name", item)))
	var words := TranslationServer.translate("By the roadside, Sinoi picks some %s (%d).") % [name, n]
	if packed < n:
		words += " " + TranslationServer.translate("No room in the backpack: it waits in the hand.")
	return words


## Any line junk (worth something, sold at markets, not a Hash find): a
## bandit camp's leftovers (issue #747).
static func any_junk(rng: RandomNumberGenerator) -> String:
	var pool := Junk.items().filter(func(e): return str(e.get("kind", "")) == "junk" and float(e.get("weight", 0)) > 0.0 and not bool(e.get("hash", false)) and bool(e.get("market", true)) and int((e.get("pearls", [0, 0]) as Array)[1]) > 0)
	return str(pool[rng.randi() % pool.size()].id) if not pool.is_empty() else ""


## Word of a legend (#828; #728: "Rumours tell Sinoi where a legendary fish
## has been seen"): a fishing place near the road (this leg's ends, or where
## he's going) and a fish that lives there and can bite as a legend. {} when
## none fits.
static func legend_word(trip: Dictionary, leg: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var near: Array = []
	for p in [str(leg.get("to", "")), str(leg.get("from", "")), str(trip.get("to", ""))]:
		if p != "" and not near.has(p) and not Travel.fishing(p).is_empty():
			near.append(p)
	if near.is_empty():
		return {}
	var place: String = near[rng.randi() % near.size()]
	var fish := FishCatalog.at_place(place).filter(func(f): return FishCatalog.can_be_legend(f))
	if fish.is_empty():
		return {}
	return {"kind": "legend", "fish": str(fish[rng.randi() % fish.size()].id), "place": place}


## Word of a legend in town (the town half of #728; Deovandski: "That would
## also happen in town when Sinoi sleeps somewhere Or eat somewhere"): a
## night at the inn (`source` "inn") or a meal ("meal") at `place` brings it
## `legend_rumour.town` of the time, about a fishing place in town or one road
## away. A seeded roll of the source, the day and the town (#636), so a
## replayed day hears the same. {} when there's no word.
static func town_word(place: String, day: int, source: String) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = ("town_rumour|%s|%d|%s" % [source, day, place]).hash()
	if rng.randf() >= float(config().get("legend_rumour", {}).get("town", 0.25)):
		return {}
	var near: Array = []
	if not Travel.fishing(place).is_empty():
		near.append(place)
	for r in Travel.routes():
		var other := ""
		if str(r.get("from", "")) == place:
			other = str(r.get("to", ""))
		elif str(r.get("to", "")) == place:
			other = str(r.get("from", ""))
		if other != "" and not near.has(other) and not Travel.fishing(other).is_empty():
			near.append(other)
	near.sort()
	if near.is_empty():
		return {}
	var at: String = near[rng.randi() % near.size()]
	var fish := FishCatalog.at_place(at).filter(func(f): return FishCatalog.can_be_legend(f))
	if fish.is_empty():
		return {}
	return {"kind": "legend", "fish": str(fish[rng.randi() % fish.size()].id), "place": at, "from": source}


## How long word of a legend holds, in days, and how many times as often its
## legends bite there meanwhile (road_events.json "legend_rumour").
static func legend_days() -> int:
	return int(config().get("legend_rumour", {}).get("days", 4))


static func legend_boost() -> float:
	return float(config().get("legend_rumour", {}).get("boost", 5.0))


## Every circle that holds something on a trip set out on `start_day` (circle
## i is reached on day start_day + i): [{"i", "kind", "id"}].
static func plan(start_day: int, trip: Dictionary, cut := 0.0, lamp := false, fewer := 0.0, met_before := {}) -> Array:
	var out := []
	for i in int(trip.get("circles", 0)):
		var r := roll(start_day + i, trip, i, cut, lamp, fewer, met_before)
		if not r.is_empty():
			r["i"] = i
			out.append(r)
	return out


## The odds at circle `i` of `trip` in `season` (Dev Mode's world map;
## Deovandski, 2026-12-22: "have the circles show the odds of a given event
## happening"): what roll() brings there, each as a share of 1, worked out
## from the very chances, pools and weights roll() uses, in its order, so
## they're what the road brings over many days of that season:
## {"any", "encounter", "omen", "legend", "forage", "events": {id: share}}
## ("omen" is all the signs together; each one is an equal share of it). A
## lit Fost Lamp and the Shared Wagon's company aren't counted.
static func odds(season: String, trip: Dictionary, i: int, cut := 0.0, met_before := {}) -> Dictionary:
	var out := {"any": 0.0, "encounter": 0.0, "omen": 0.0, "legend": 0.0, "forage": 0.0, "events": {}}
	var leg := leg_at(trip, i)
	if leg.is_empty():
		return out
	var here := spot_at(trip, i)
	var chances: Dictionary = config().get("chances", {})
	var chance := maxf(encounter_chance(season) * danger_factor(here) - cut, 0.0)
	var omen := float(chances.get("omen", 0.07))
	var legend := float(chances.get("legend", 0.0))
	var forage := float(chances.get("forage", 0.0))
	var pool := _pool(leg, here)
	# roll() takes one number and walks its bands in turn: the encounter's
	# [0, chance), then each band up to its end that the ones before left.
	var taken := 0.0
	if not pool.is_empty():
		taken = minf(chance, 1.0)
		out.encounter = taken
		var total := 0.0
		for e in pool:
			total += weight(e, season, here)
		for e in pool:
			out.events[str(e.id)] = taken * weight(e, season, here) / total if total > 0.0 else 0.0
	if not (config().get("omens", []) as Array).is_empty():
		var end := minf(chance + omen, 1.0)
		out.omen = maxf(end - taken, 0.0)
		taken = maxf(taken, end)
	var legend_end := minf(chance + omen + legend, 1.0)
	out.legend = maxf(legend_end - taken, 0.0) * legend_share(trip, leg)
	if not forage_pool(str(leg.region), here).is_empty():
		out.forage = maxf(minf(legend_end + forage, 1.0) - legend_end, 0.0)
	# The events with dice of their own come first, and the rest is what's left.
	for id in _own_dice():
		var own := _own_chance(str(id), trip, leg, here, met_before)
		if own <= 0.0:
			continue
		for what in ["encounter", "omen", "legend", "forage"]:
			out[what] = float(out[what]) * (1.0 - own)
		for other in out.events:
			out.events[other] = float(out.events[other]) * (1.0 - own)
		out.events[str(id)] = own
		out.encounter = float(out.encounter) + own
	out.any = float(out.encounter) + float(out.omen) + float(out.legend) + float(out.forage)
	return out


## How much of the time word of a legend finds a fish (legend_word()): the
## share of the fishing places near the road that have a fish that can bite
## as a legend.
static func legend_share(trip: Dictionary, leg: Dictionary) -> float:
	var near: Array = []
	for p in [str(leg.get("to", "")), str(leg.get("from", "")), str(trip.get("to", ""))]:
		if p != "" and not near.has(p) and not Travel.fishing(p).is_empty():
			near.append(p)
	if near.is_empty():
		return 0.0
	var some := near.filter(func(p): return not FishCatalog.at_place(p).filter(func(f): return FishCatalog.can_be_legend(f)).is_empty())
	return float(some.size()) / near.size()


## The encounters only.
static func encounters(start_day: int, trip: Dictionary, cut := 0.0, lamp := false, fewer := 0.0, met_before := {}) -> Array:
	return plan(start_day, trip, cut, lamp, fewer, met_before).filter(func(r): return r.kind == "encounter")


# --- Effects ---------------------------------------------------------------------------------

## Applies an event's effects to the save; returns what happened, for the
## screen to say: [{"what": "pearls" | "fish" | "tackle" | "xp" | "energy" |
## "days" | "trinket" | "camp" | "egua" | "catch" | "lent" | "found" | "steen" | "nothing", "amount": int, "name": String}].
## A night lost ("days") and tonight's camp ("camp") are only reported: the
## journey screen sleeps them.
static func apply(save: Dictionary, effects: Dictionary, rng: RandomNumberGenerator) -> Array:
	var out := []
	var play: Dictionary = save.play
	if str(effects.get("says", "")) != "":   # what happens, before what it cost or gave (issue #1090)
		out.append({"what": "said", "text": TranslationServer.translate(str(effects.says))})
	if effects.has("pearls_pct"):
		var purse := int(save.get("pearls", 0))
		var take := mini(purse, maxi(roundi(purse * float(effects.pearls_pct)), int(effects.get("min", 0))))
		save.pearls = purse - take
		out.append({"what": "pearls", "amount": -take})
	if effects.has("pearls"):
		var amount := int(effects.pearls)
		if amount < 0:
			amount = -mini(-amount, int(save.get("pearls", 0)))
		save.pearls = int(save.get("pearls", 0)) + amount
		out.append({"what": "pearls", "amount": amount})
	for key in ["fish", "fish_any"]:
		if int(effects.get(key, 0)) < 0:
			var bag := Bags.backpack(play)
			var fish := bag.fish()
			if fish.is_empty():
				out.append({"what": "nothing", "name": "fish"})
				continue
			var piece: Dictionary = fish[rng.randi() % fish.size()]
			if key == "fish":   # the best one
				for p in fish:
					if float(p.get("data", {}).get("value", 0)) > float(piece.get("data", {}).get("value", 0)):
						piece = p
			var name := FishCatalog.piece_name(piece)
			bag.remove(piece)
			play.backpack = bag.to_dict()
			out.append({"what": "fish", "amount": -1, "name": name})
	if int(effects.get("tackle", 0)) < 0:
		var bag := Bags.backpack(play)
		var tackle := bag.pieces.filter(func(p): return Gear.kind_of(str(p.item)) == "tackle")
		if tackle.is_empty():
			out.append({"what": "nothing", "name": "tackle"})
		else:
			var piece: Dictionary = tackle[rng.randi() % tackle.size()]
			bag.remove(piece)
			play.backpack = bag.to_dict()
			out.append({"what": "tackle", "amount": -1, "name": TranslationServer.translate(str(Gear.entry(str(piece.item)).get("name", piece.item)))})
	if effects.has("xp"):
		var n := int(effects.xp)
		if n > 0:
			Skills.add_xp(save, n)
		else:
			var p := Skills.progress(save)   # never below the level's start
			n = -mini(-n, int(p.xp))
			p.xp = int(p.xp) + n
		out.append({"what": "xp", "amount": n})
	if effects.has("energy"):
		var before := int(play.get("energy", 0))
		play.energy = clampi(before + int(effects.energy), 0, maxi(Skills.max_energy(save), before))
		out.append({"what": "energy", "amount": int(play.energy) - before})
	if int(effects.get("days", 0)) > 0:
		out.append({"what": "days", "amount": int(effects.days)})
	# A tamed Egua left behind (issue #279): his if he has none.
	if str(effects.get("egua", "")) != "" and not Egua.owns(save) and not Egua.entry(str(effects.egua)).is_empty():
		Egua.give(save, str(effects.egua))
		out.append({"what": "egua", "name": str(Egua.entry(str(effects.egua)).name)})
	if str(effects.get("camp", "")) != "":
		out.append({"what": "camp", "name": str(effects.camp)})
	# A fish from a passing school (issue #375); the journey screen says
	# where ('at': the place the boat is nearer).
	if int(effects.get("catch", 0)) > 0:
		var line := land_school_fish(save, str(effects.get("at", "")), rng)
		out.append(line if not line.is_empty() else {"what": "nothing", "name": "fish"})
	# A stranger's loan on a blood contract (issue #270).
	if int(effects.get("lend", 0)) > 0:
		var lent := Bank.lend(save, rng)
		if int(lent.amount) > 0:
			out.append({"what": "lent", "amount": int(lent.amount), "due": int(lent.due)})
		else:
			out.append({"what": "nothing", "name": "lend"})
	# Pointed to a legend (issue #1090): the road's word of one (#828), near
	# the leg he's on ('leg', from the screen). Nothing if he knows it already.
	if str(effects.get("legend", "")) != "":
		var leg: Dictionary = effects.get("leg", {})
		var word := legend_word({}, leg, rng)
		if not word.is_empty() and not Quests.heard(save, str(word.fish), str(word.place)):
			var id := Quests.add_rumour(save, str(word.fish), str(word.place), int(play.get("day", 1)) + legend_days(), str(effects.legend))
			var quest := Quests.find(save, id)
			out.append({"what": "legend", "text": str(Quests.view(save, quest).text), "tracked": bool(quest.get("tracked", false))})
	# Wild Steen picked (issue #760): bundles for his habit; he chews one at
	# once if he was going without.
	if int(effects.get("steen", 0)) > 0:
		var chewed := Steen.add(save, int(effects.steen))
		out.append({"what": "steen", "amount": int(effects.steen), "chewed": chewed})
	if int(effects.get("trinket", 0)) > 0:
		var all := Roundies.trinkets()
		if not all.is_empty():
			var t: Dictionary = all[rng.randi() % all.size()]
			var mine: Dictionary = play.get("trinkets", {})
			mine[str(t.id)] = int(mine.get(str(t.id), 0)) + 1
			play.trinkets = mine
			out.append({"what": "trinket", "amount": 1, "name": TranslationServer.translate(str(t.name))})
	# Roundie Trade (issue #756): understood, the White Roundies take his best
	# fish and pay it back with a trinket picked as for a better one.
	if int(effects.get("roundie_trade", 0)) > 0:
		var bag := Bags.backpack(play)
		var best: Dictionary = {}
		for p in bag.fish():
			if Junk.is_junk(str(p.get("data", {}).get("fish", p.item))):
				continue
			if best.is_empty() or float(p.get("data", {}).get("value", 0)) > float(best.get("data", {}).get("value", 0)):
				best = p
		if best.is_empty():
			out.append({"what": "nothing", "name": "fish"})
		else:
			var name := FishCatalog.piece_name(best)
			var id := Roundies.pick_trinket(Roundies.gesture_value(int(best.get("data", {}).get("value", 0))), rng)
			bag.remove(best)
			play.backpack = bag.to_dict()
			out.append({"what": "fish", "amount": -1, "name": name})
			if id != "":
				Roundies.keep(save, id)
				out.append({"what": "trinket", "amount": 1, "name": TranslationServer.translate(str(Roundies.trinket(id).get("name", id)))})
	# Forage and finds (issue #747): last, so the rolls above stay as they were.
	for l in effects.get("loot", []):
		if rng.randf() >= float(l.get("chance", 1.0)):
			continue
		var c: Array = l.get("count", [1, 1])
		var n := rng.randi_range(int(c[0]), int(c[1]))
		var item := str(l.item)
		if item == "junk":
			item = any_junk(rng)
		if item == "" or not Junk.is_junk(item) or n <= 0:
			continue
		var packed := give_items(save, item, n)
		out.append({"what": "found", "amount": n, "name": TranslationServer.translate(str(Junk.entry(item).get("name", item))), "packed": packed == n})
	return out
