class_name Steen
extends RefCounted
## Sinoi's Steen habit (issue #435; data/steen.json). Steen is the World
## Lore's calming herb (Flora.md › Steen), and Sinoi chews it all day
## (Characters.md: "Steen dependent"). Every morning he chews one bundle by
## himself if he has one, and the moment he gets one if he went without (#488); each day without makes him worse, in stages that
## stop growing on day 7 and never wear off. Chewing again brings him back
## at once. Markets sell bundles everywhere, dearer the farther from Sanbi.
##
##   Steen.morning(save)            # Trip.sleep: chew one, or one more day without
##   Steen.difficulty(save)         # added to every fight (0..1)
##   Steen.price(place)             # a bundle at this market, in pearls
##   Steen.add(save, n)             # bought n bundles (he chews one at once if he went without)

const DATA := "res://data/steen.json"

static var _config := {}
static var _prices := {}


static func config() -> Dictionary:
	if _config.is_empty():
		var file := FileAccess.open(DATA, FileAccess.READ)
		var parsed: Variant = JSON.parse_string(file.get_as_text()) if file != null else null
		_config = parsed if typeof(parsed) == TYPE_DICTIONARY else {}
	return _config


## A new game's habit: some bundles in his pocket, chewed this morning.
static func new_habit() -> Dictionary:
	return {"sticks": int(config().get("start_sticks", 5)), "without": 0}


static func _habit(save: Dictionary) -> Dictionary:
	var play: Dictionary = save.get("play", {})
	if typeof(play.get("steen")) != TYPE_DICTIONARY:
		play["steen"] = new_habit()
	return play.steen


## The bundles he carries.
static func sticks(save: Dictionary) -> int:
	return int(_habit(save).get("sticks", 0))


## Days since he last chewed (0: he chewed this morning).
static func without(save: Dictionary) -> int:
	return int(_habit(save).get("without", 0))


## Gives him `n` bundles. If he's going without, he chews one at once and
## is calm again (issue #488: Deovandski, "Sinoi needs to consume the steen
## if he is feeling itchy, and I just bought some from the market"). Returns
## true if he chewed.
static func add(save: Dictionary, n: int) -> bool:
	var h := _habit(save)
	h.sticks = maxi(int(h.get("sticks", 0)) + n, 0)
	return n > 0 and chew_now(save)


## He chews a bundle now if he's going without and has one. Returns true if
## he did.
static func chew_now(save: Dictionary) -> bool:
	var h := _habit(save)
	if int(h.get("without", 0)) <= 0 or int(h.get("sticks", 0)) <= 0:
		return false
	h.sticks = int(h.sticks) - 1
	h.without = 0
	return true


## The morning: he chews a bundle if he has one, otherwise one more day goes
## by without. Returns true if he chewed.
static func morning(save: Dictionary) -> bool:
	var h := _habit(save)
	if int(h.get("sticks", 0)) > 0:
		h.sticks = int(h.sticks) - 1
		h.without = 0
		return true
	h.without = int(h.get("without", 0)) + 1
	return false


# --- The stages ---------------------------------------------------------------------------

static func stages() -> Array:
	return config().get("stages", [])


## The stage for `days` without Steen (the last one whose "from" it reached).
static func stage_for(days: int) -> Dictionary:
	var out := {}
	for s in stages():
		if days >= int(s.get("from", 0)):
			out = s
	return out


static func stage(save: Dictionary) -> Dictionary:
	return stage_for(without(save))


static func stage_id(save: Dictionary) -> String:
	return str(stage(save).get("id", "calm"))


static func stage_name(save: Dictionary) -> String:
	return TranslationServer.translate(str(stage(save).get("name", "Calm")))


static func stage_about(save: Dictionary) -> String:
	return TranslationServer.translate(str(stage(save).get("about", "")))


## Added to every fight's difficulty today (0..1).
static func difficulty(save: Dictionary) -> float:
	return float(stage(save).get("difficulty", 0.0))


## How many pixels the fight box's picture jumps while his hands shake today
## (0: steady), and the bursts' timing (issue #435).
static func shake(save: Dictionary) -> int:
	return int(stage(save).get("shake", 0))


static func tremor() -> Dictionary:
	return config().get("tremor", {"every": [3.0, 6.0], "lasts": 0.6, "step": 0.06})


## How many fewer energy bars a night's sleep gives back.
static func energy_cut(save: Dictionary) -> int:
	return int(stage(save).get("energy", 0))


## How much less the markets pay (0..1).
static func market_cut(save: Dictionary) -> float:
	return float(stage(save).get("market", 0.0))


## The energy he wakes with, after a bad night's sleep for want of Steen
## (never below one bar).
static func rested(save: Dictionary, energy: int) -> int:
	var cut := energy_cut(save)
	return energy if cut <= 0 else maxi(energy - cut, 1)


## The mumbles he borrows while he goes without (sinoi_lines.json): ""
## when he chewed this morning.
static func moment(save: Dictionary) -> String:
	match stage_id(save):
		"missing":
			return "steen_out"
		"itchy":
			return "steen_itchy"
		"craving", "withdrawn":
			return "steen_bad"
	return ""


## True once going without does something to him (itchy and worse).
static func is_suffering(save: Dictionary) -> bool:
	return difficulty(save) > 0.0 or energy_cut(save) > 0 or market_cut(save) > 0.0


# --- The price ---------------------------------------------------------------------------

## The base price of a bundle (in its home regions).
static func base_price() -> int:
	return int(config().get("pearls", 3))


static func is_home(place: String) -> bool:
	for r in config().get("home_regions", []):
		if Market.regions(place).has(str(r)):
			return true
	return false


## The fewest circles from a home-region place to `place` (0 at home, -1 if
## no road joins them).
static func freight_circles(place: String) -> int:
	if is_home(place):
		return 0
	var best := -1
	for p in Travel.places():
		var id := str(p.get("id", ""))
		if not is_home(id):
			continue
		var trip := Travel.find(id, place)
		if trip.is_empty():
			continue
		var c := int(trip.circles)
		if best < 0 or c < best:
			best = c
	return best


## What a bundle costs at `place`: the base price, plus the freight from the
## nearest home-region place, rounded up.
static func price(place: String) -> int:
	if _prices.has(place):
		return int(_prices[place])
	var circles := maxi(freight_circles(place), 0)
	var p := base_price() + ceili(circles * float(config().get("freight_per_circle", 0.25)))
	_prices[place] = p
	return p
