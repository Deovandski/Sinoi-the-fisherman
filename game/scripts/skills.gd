class_name Skills
extends RefCounted
## Sinoi's XP, levels and skills (issue #82; data/skills.json). Pure
## functions on the save's data, like Trip and Market.
##
##   var gained := Skills.add_xp(save, Skills.xp_for(fish))   # levels gained
##   Skills.spend(save, "energy")                             # a skill point
##   Skills.max_energy(save)                                  # 10 + energy points
##   Skills.sensed(save)                                      # fish ids Sinoi has a sense for
##   Skills.forecast_days(save)                               # days of weather he senses ahead
##   Skills.senses_danger(save)                               # Danger sense: how much he sees of the road
##   Skills.nibble_seconds(save)                              # Hooking: a nibble tap moves the bite this much
##   Skills.miss_bars(save)                                   # Hooking: energy bars a missed bite costs

const PATH := "res://data/skills.json"
const NAMES := ["energy", "barter", "sense", "danger", "hook"]

static var _data := {}


static func config() -> Dictionary:
	if _data.is_empty():
		var file := FileAccess.open(PATH, FileAccess.READ)
		var parsed: Variant = JSON.parse_string(file.get_as_text()) if file != null else null
		_data = parsed if typeof(parsed) == TYPE_DICTIONARY else {}
	return _data


## A new game's progress.
static func new_progress() -> Dictionary:
	return {"xp": 0, "level": 1, "points": 0, "skills": {"energy": 0, "barter": 0, "sense": 0, "danger": 0, "hook": 0}}


static func progress(save: Dictionary) -> Dictionary:
	var play: Dictionary = save.get("play", {})
	if not play.has("progress"):
		play["progress"] = new_progress()
	return play.progress


## XP the given level takes to finish (level 1: 5, level 2: 10 ... then the cap).
static func xp_to_next(level: int) -> int:
	var levels: Array = config().get("levels", [5, 10, 15, 20, 25, 30, 35])
	return int(levels[level - 1]) if level - 1 < levels.size() else int(config().get("cap", 35))


## XP for catching this fish: double for a Hash fish, more for a legend, plus an inn's buff
## (issue #126) when the save is given.
static func xp_for(fish: Dictionary, save := {}) -> int:
	var xp := int(config().get("xp_per_fish", 1))
	xp = xp * int(config().get("hash_multiplier", 2)) if fish.has("hash_of") else xp
	if bool(fish.get("young", false)):   # a young fish: half, at least 1 (issue #45)
		xp = maxi(ceili(xp * float(FishCatalog.rules().get("young", {}).get("scale", 0.5))), 1)
	if FishCatalog.is_legend(fish):   # a legend: its scale times as much (issue #269)
		xp = ceili(xp * float(fish.legend_scale))
	return xp + (Inn.xp_bonus(save) if not save.is_empty() else 0)


## Adds XP; returns how many levels were gained (each gives skill points).
static func add_xp(save: Dictionary, amount: int) -> int:
	var p := progress(save)
	p.xp = int(p.xp) + amount
	var gained := 0
	while int(p.xp) >= xp_to_next(int(p.level)):
		p.xp = int(p.xp) - xp_to_next(int(p.level))
		p.level = int(p.level) + 1
		p.points = int(p.points) + int(config().get("points_per_level", 1))
		gained += 1
	if gained > 0:
		Achievements.highest(save, "level", int(p.level))
	return gained


static func level(save: Dictionary, skill: String) -> int:
	return int(progress(save).skills.get(skill, 0))


static func max_level(skill: String) -> int:
	return int(config().get("skills", {}).get(skill, {}).get("max", 10))


static func can_spend(save: Dictionary, skill: String) -> bool:
	return int(progress(save).points) > 0 and level(save, skill) < max_level(skill)


static func spend(save: Dictionary, skill: String) -> bool:
	if not can_spend(save, skill):
		return false
	var p := progress(save)
	p.points = int(p.points) - 1
	p.skills[skill] = level(save, skill) + 1
	if skill == "sense":   # Sharp Senses (issue #513)
		Achievements.highest(save, "sense_points", level(save, skill))
	return true


## Energy bars each Energy point adds.
static func energy_per_point() -> int:
	return int(config().get("skills", {}).get("energy", {}).get("per_point", 1))


## What each Bartering point adds to market prices (0.05 = +5%).
static func barter_market() -> float:
	return float(config().get("skills", {}).get("barter", {}).get("market", 0.05))


## What each Bartering point takes off a loan's daily rate (0.01 = 1%).
static func barter_loan() -> float:
	return float(config().get("skills", {}).get("barter", {}).get("loan", 0.01))


## Energy bars after a night's sleep: the base plus the Energy skill.
static func max_energy(save: Dictionary) -> int:
	return Trip.max_energy() + level(save, "energy") * energy_per_point()


## Market prices are multiplied by this (Bartering).
static func market_bonus(save: Dictionary) -> float:
	return 1.0 + level(save, "barter") * barter_market() + Inn.market_bonus(save) - Steen.market_cut(save)


## A loan's daily rate after Bartering (never below the floor).
static func loan_rate(save: Dictionary, base_rate: float) -> float:
	var b: Dictionary = config().get("skills", {}).get("barter", {})
	return maxf(base_rate - level(save, "barter") * barter_loan(), float(b.get("loan_floor", 0.01)))


## Fish Sinoi has a sense for: 'per_point' more per Fish sense point, in order.
static func sensed(save: Dictionary) -> Array:
	var order: Array = config().get("skills", {}).get("sense", {}).get("order", [])
	return order.slice(0, mini((level(save, "sense") + Inn.sense_bonus(save)) * sense_per_point(), order.size()))


## How many more fish each Fish sense point reveals (issue #484).
static func sense_per_point() -> int:
	return maxi(1, int(config().get("skills", {}).get("sense", {}).get("per_point", 1)))


## With any Fish sense (a point, or an inn's bonus), Sinoi also senses whether
## the school biting is mostly young or adult, by day and at night (issue #45).
static func senses_school(save: Dictionary) -> bool:
	return level(save, "sense") + Inn.sense_bonus(save) > 0


## "Mostly young", "Mixed ages" or "Mostly adult", for a school (FishCatalog.school()).
static func school_text(school: String) -> String:
	match school:
		"young":
			return TranslationServer.translate("Mostly young")
		"adult":
			return TranslationServer.translate("Mostly adult")
	return TranslationServer.translate("Mixed ages")


## With any Fish sense, Sinoi also senses how often Hash fish bite at a
## place at night (issue #254): the Hash band of its waters in the World Lore
## (Waters), the commonest of them where it has more than one: 1 (most) to 5
## (rarest), 0 where no Hash fish lives, -1 without Fish sense or where no
## water is known.
static func hash_sense(save: Dictionary, place: String) -> int:
	if not senses_school(save):
		return -1
	var best := -1
	for f in Travel.fishing(place):
		var b := Waters.band(place, str(f.kind), "" if f.has("band") else str(f.get("water", "")))   # each spot's own water (#993)
		if b > 0 and (best <= 0 or b < best):
			best = b
		elif b == 0 and best < 0:
			best = 0
	return best


## What hash_sense() says, as a sentence.
static func hash_text(band: int) -> String:
	match band:
		0:
			return TranslationServer.translate("No Hash fish here. The Fost stone in the water keeps them out.")
		1:
			return TranslationServer.translate("Hash fish bite here more than anywhere at night. Hifuna's poison leeched into this water.")
		2:
			return TranslationServer.translate("Hash fish often bite here at night. Hifuna's poison spread this way.")
		3:
			return TranslationServer.translate("Hash fish sometimes bite here at night.")
		4:
			return TranslationServer.translate("Hash fish rarely bite here.")
	return TranslationServer.translate("Hash fish almost never bite here. Hifuna is far away.")


## Danger sense (issue #253): what Sinoi senses of the road ahead.
## {"count": he knows how many encounters, "names": and what they are,
## "slips": how many he can slip past on a trip}.
static func senses_danger(save: Dictionary) -> Dictionary:
	var d: Dictionary = config().get("skills", {}).get("danger", {})
	var points := level(save, "danger")
	return {
		"count": points >= int(d.get("count_at", 1)),
		"names": points >= int(d.get("names_at", 2)),
		"slips": maxi(points - int(d.get("slip_from", 3)) + 1, 0),
	}


## Hooking (issue #674): the skill's numbers at Sinoi's points.
static func _hook_step(save: Dictionary, key: String, fallback: Array) -> float:
	var steps: Array = config().get("skills", {}).get("hook", {}).get(key, fallback)
	if steps.is_empty():
		return 0.0
	return float(steps[clampi(level(save, "hook"), 0, steps.size() - 1)])


## Seconds a tap on a nibble moves the bite: later (it scares the fish) at
## first, then nothing, then sooner.
static func nibble_seconds(save: Dictionary) -> float:
	return _hook_step(save, "nibble", [2, 0, -1, -1.5, -2])


## Energy bars of fishing time a missed bite costs.
static func miss_bars(save: Dictionary) -> float:
	return _hook_step(save, "miss_bars", [1, 0.75, 0.5, 0.25, 0])


## How many days ahead Sinoi senses the weather (issue #147): Fish sense
## points (and an inn's sense bonus) times `forecast_days`, up to `forecast_max`.
static func forecast_days(save: Dictionary) -> int:
	var s: Dictionary = config().get("skills", {}).get("sense", {})
	var points := level(save, "sense") + Inn.sense_bonus(save)
	return clampi(points * int(s.get("forecast_days", 1)), 0, int(s.get("forecast_max", 10)))


## The weather Sinoi senses at `place` from tomorrow on: [{"day", "kind"}...],
## as many days as forecast_days(); empty without Fish sense.
static func forecast(save: Dictionary, place: String) -> Array:
	var today := int(save.get("play", {}).get("day", 1))
	var out := []
	for i in forecast_days(save):
		out.append({"day": today + 1 + i, "kind": Weather.at(today + 1 + i, place)})
	return out


## Sensed fish that bite at `place` in `kind` water (any kind if ""), by time:
## {"day": [fish...], "dusk": [fish...], "night": [fish...]}. Only where they live: the fish
## only also found there, fewer, are left out, like the map's chips (#996),
## unless `also`.
static func sense_at(save: Dictionary, place: String, kind := "", also := false) -> Dictionary:
	var out := {"day": [], "dusk": [], "night": []}
	var kinds: Array = []
	for f in Travel.fishing(place):
		if kind == "" or f.kind == kind:
			kinds.append(str(f.kind))
	for id in sensed(save):
		var fish := FishCatalog.entry(str(id))
		var waters: Array = fish.get("waters", [])
		if not kinds.any(func(k): return waters.has(k) and FishCatalog.lives_at(fish, place, k, "", also)):
			continue
		for t in fish.get("times", ["day", "night"]):
			out[t].append(fish)
	return out


## "Lakes and rivers, by day and night, only at Flatland" for the Journal.
static func describe(fish: Dictionary) -> String:
	var waters := []
	for w in fish.get("waters", []):
		waters.append(Travel.kind_name(str(w)))
	var times: Array = fish.get("times", ["day", "night"])
	var when := TranslationServer.translate("at night")
	if times.has("day"):
		when = TranslationServer.translate("day and night") if times.has("night") else TranslationServer.translate("by day")
	elif times.has("dusk"):
		when = TranslationServer.translate("at dusk and at night")
	var text := "%s, %s" % [", ".join(waters), when]
	var places: Array = fish.get("places", [])
	if not places.is_empty():
		var names := []
		for p in places:
			names.append(TranslationServer.translate(str(Travel.place(str(p)).get("name", p))))
		text += ", " + TranslationServer.translate("only at %s") % ", ".join(names)
	elif not (fish.get("habitat", []) as Array).is_empty():
		# Its World Lore waters (issue #484), as its region says them.
		text += ", " + TranslationServer.translate("only in %s") % TranslationServer.translate(str(fish.get("region", "")))
	return text
