class_name Inn
extends RefCounted
## Inns (issue #126; Deovandski, 2026-12-03). Sinoi sleeps free at home (his
## house in Sanbi) and wakes with full energy. Anywhere else he pays for an
## inn: the pearl, amethyst, aquamarine or sapphire inn (the ball scale), each
## a bed and a meal. Better inns wake him with more energy (even above full)
## and give a buff for his next trips: more XP per fish, a sense for more
## fish, better prices. The buff lasts until he sleeps again (issue #132),
## wherever that is: the next bed's buff, or none, replaces it. If he can't pay, he can sleep outside for a little energy.
## Rules work on the save dictionary (save.play.buff: the tier id, or "").
##
##   Inn.options(save)          # what he can do tonight where he is
##   Inn.stay(save, "amethyst") # pays, sleeps; returns Trip.sleep's outcome or "poor"
##   Inn.xp_bonus(save)         # the buff's numbers, 0 without one

const DATA := "res://data/inns.json"
const HOME := "home"
const ROUGH := "rough"
const CAMPFIRE := "campfire"     # on a main road (issue #260)
const MERCHANTS := "merchants"   # the travelling merchants' campfire (a road event)
const WAGON := "wagon"           # a bunk on a private or merchant's wagon or boat (issues #279, #282)
const DECK := "deck"             # on deck, out at sea, where there's nowhere else (issue #282)
const CAMP := "camp:"            # + a camp's gear id: his own tent or bedroll (issue #279)
const FIRE := "+fire"            # ... pitched by a main road's campfire
const CAMP_FIRE_BONUS := 0.1

static var _config: Dictionary


static func config() -> Dictionary:
	if _config.is_empty():
		var file := FileAccess.open(DATA, FileAccess.READ)
		var parsed: Variant = JSON.parse_string(file.get_as_text()) if file != null else null
		_config = parsed if typeof(parsed) == TYPE_DICTIONARY else {}
	return _config


## The nights between towns: inns.json "road" (RoadNights uses it).
static func road() -> Dictionary:
	return config().get("road", {})


static func home() -> String:
	return str(config().get("home", "Sanbi"))


static func at_home(save: Dictionary) -> bool:
	return str(save.get("location", home())) == home()


static func tier(id: String) -> Dictionary:
	for t in config().get("tiers", []):
		if str(t.id) == id:
			return t
	return {}


const TODO := "{to-do}"


## The name the data gives tier `id`'s inn at `place` (inns.json "names"):
## a lore name, "{to-do}" while it has none, or "" (no such inn there).
static func lore_name(place: String, id: String) -> String:
	return str(config().get("names", {}).get(place, {}).get(id, ""))


## What the inn is called on screen, untranslated: its lore name, or the
## tier's own ("Pearl inn") while the lore has none (issue #261).
static func name_at(place: String, id: String) -> String:
	var n := lore_name(place, id)
	return str(tier(id).get("name", id)) if n == "" or n == TODO else n


## The inns at a place, cheapest first: the tiers the World Lore names
## there (inns.json "names", issue #360), or every tier for a place it
## doesn't list.
static func tiers_at(place: String) -> Array:
	var all: Array = config().get("tiers", [])
	if (config().get("only_pearl", []) as Array).has(place):
		return all.slice(0, 1)
	var named: Dictionary = config().get("names", {}).get(place, {})
	if named.is_empty():
		# A village has only the inns named for it: none, unless named (#710).
		return [] if Travel.is_village(place) else all
	return all.filter(func(t): return named.has(str(t.id)))


## What tier `id` costs a night: at `place`, its inn's own price when the World Lore gives it one
## (inns.json "prices": the Two Pearl Hostel really costs two pearls), else the tier's.
static func price(id: String, place := "") -> int:
	return int(config().get("prices", {}).get(place, {}).get(id, tier(id).get("price", 0)))


## Tonight's choices where Sinoi is: ["home"] in Sanbi; elsewhere the inns
## and sleeping rough.
static func options(save: Dictionary) -> Array:
	if at_home(save):
		return [HOME]
	var out := tiers_at(str(save.get("location", ""))).map(func(t): return str(t.id))
	out.append(ROUGH)
	return out


static func can_afford(save: Dictionary, id: String) -> bool:
	return int(save.get("pearls", 0)) >= price(id, str(save.get("location", "")))


## The energy he wakes with after `id` (home, rough or an inn), with his full
## energy `full` and `before` the bars he had.
static func wake_energy(id: String, full: int, before: int) -> int:
	var kept := mini(before, full)
	match id:
		HOME:
			return full
		ROUGH:
			return maxi(ceili(full * float(config().get("rough", {}).get("energy", 0.3))), kept)
		CAMPFIRE:
			return maxi(ceili(full * float(road().get("campfire", {}).get("energy", 0.4))), kept)
		MERCHANTS:
			id = merchants_tier()
		WAGON:
			return maxi(ceili(full * float(Travel.way("private").get("night", 0.55))), kept)
		DECK:
			return maxi(ceili(full * float(road().get("deck", {}).get("energy", 0.35))), kept)
	# A camp from his backpack (issue #279): "camp:<gear id>", "+fire" by a
	# main road's campfire.
	if id.begins_with(CAMP):
		var gear := id.trim_prefix(CAMP).trim_suffix(FIRE)
		var share := float(Gear.entry(gear).get("energy", 0.3)) + (CAMP_FIRE_BONUS if id.ends_with(FIRE) else 0.0)
		return maxi(ceili(full * minf(share, 1.0)), kept)
	var t := tier(id)
	var share := float(t.get("energy", 1.0))
	if share >= 1.0:
		return full + int(t.get("extra", 0))
	return maxi(ceili(full * share), kept)


## Sleeps at home, rough or at an inn (paying for it). Returns "poor" if he
## can't pay, "nowhere" if that isn't on offer here, else Trip.sleep's outcome
## ("" for a quiet night).
static func stay(save: Dictionary, id: String) -> String:
	if not options(save).has(id):
		return "nowhere"
	return sleep_as(save, id, 0 if id == HOME or id == ROUGH else price(id, str(save.get("location", ""))))


## The inn tier the merchants' campfire counts as (its energy and buff).
static func merchants_tier() -> String:
	return str(road().get("merchants", "amethyst"))


## Sleeps a night as `id` (home, rough, campfire, merchants or an inn tier),
## paying `cost` pearls: the town's inns go through stay(), the road's nights
## through RoadNights. Returns "poor" if he can't pay, else Trip.sleep's
## outcome ("" for a quiet night).
static func sleep_as(save: Dictionary, id: String, cost: int) -> String:
	if cost > 0:
		if int(save.get("pearls", 0)) < cost:
			return "poor"
		save.pearls = int(save.pearls) - cost
	var before := int(save.play.get("energy", 0))
	var used_before := float(save.play.get("bar_used", 0.0))
	var outcome := Trip.sleep(save)
	var as_tier := merchants_tier() if id == MERCHANTS else id
	save.play.buff = as_tier if not tier(as_tier).get("buff", {}).is_empty() else ""
	if not bool(save.play.get("game_over", false)):
		# A bad night's sleep for want of Steen (issue #435).
		save.play.energy = Steen.rested(save, wake_energy(id, Skills.max_energy(save), before))
		# A bed that gives less than he had keeps the bar he's part way through
		# as it was: otherwise every night would hand back the half bar a
		# circle of travel took, and the road's beds wouldn't matter (#783).
		if wake_energy(id, Skills.max_energy(save), 0) < before and int(save.play.energy) == before:
			save.play.bar_used = used_before
	if id == "sapphire":
		Achievements.count(save, "sapphire_inn")
	elif id == ROUGH or id == CAMPFIRE or id == DECK or id.begins_with(CAMP):
		Achievements.count(save, "slept_outside")
	return outcome


# --- The buff ------------------------------------------------------------------------

static func buff(save: Dictionary) -> Dictionary:
	var id := str(save.get("play", {}).get("buff", ""))
	return tier(id).get("buff", {}) if id != "" else {}


static func buff_name(save: Dictionary) -> String:
	return str(buff(save).get("name", ""))


static func xp_bonus(save: Dictionary) -> int:
	return int(buff(save).get("xp", 0))


static func sense_bonus(save: Dictionary) -> int:
	return int(buff(save).get("sense", 0))


static func market_bonus(save: Dictionary) -> float:
	return float(buff(save).get("market", 0.0))


## The buff in a few words: "+1 XP a fish, +1 fish sense".
static func describe_buff(b: Dictionary) -> String:
	var parts: Array[String] = []
	if int(b.get("xp", 0)) > 0:
		parts.append(TranslationServer.translate("+%d XP a fish") % int(b.xp))
	if int(b.get("sense", 0)) > 0:
		parts.append(TranslationServer.translate("+%d fish sense") % int(b.sense))
	if float(b.get("market", 0.0)) > 0.0:
		parts.append(TranslationServer.translate("+%d%% market prices") % roundi(float(b.market) * 100.0))
	return ", ".join(parts)
