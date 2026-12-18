class_name Market
extends RefCounted
## Selling fish (issue #60; docs/white-paper/10-main-loop.md). Each fish's
## price at a place = its catch value x the region's factor for that fish x
## the day's swing (data/markets.json). The swing comes from the day, the
## place and the fish, so it holds all day and reloading can't reroll it.
##
##   var p := Market.price(piece.data, "Flatland", day)
##   var sale := Market.sell(save, bag, [piece], "Flatland")   # {earned, kept, forway}

const PATH := "res://data/markets.json"

## Set before opening the market screen: true when a trip just ended (the
## screen then offers Sleep), false when opened from the map.
static var after_trip := false
## Set before opening the market screen from the Market's menu (Deovandski,
## 2026-12-13): which of markets.json's sections it shows ("market",
## "fishing_store", "camping", "steen", "eguas"); "" shows every stall.
static var section := ""
## Set before opening the market screen from somewhere that isn't the map:
## the scene its Back goes to instead (the trip's Out of energy card,
## #812). Cleared when it goes.
static var back_to := ""
## True for the screen Back returns to (the trip), so it can skip what it
## does only the first time (the energy-out sound).
static var came_back := false
static var _data := {}


static func config() -> Dictionary:
	if _data.is_empty():
		var file := FileAccess.open(PATH, FileAccess.READ)
		var parsed: Variant = JSON.parse_string(file.get_as_text()) if file != null else null
		_data = parsed if typeof(parsed) == TYPE_DICTIONARY else {}
	return _data


## The stalls a section of the market shows (markets.json › sections); none
## for "" or a section that isn't there (the screen then shows them all).
static func stalls_of(id: String) -> Array:
	return (config().get("sections", {}) as Dictionary).get(id, [])


static func has_market(place: String) -> bool:
	return not (config().get("no_market", []) as Array).has(place) and not Travel.place(place).is_empty()


## The economic regions a place belongs to (the World Lore's, issue #268):
## ["sanbi", "tolerideme", ...]; Forway is in all four, most places in one.
static func regions(place: String) -> Array[String]:
	var out: Array[String] = []
	for r in config().get("regions", []):
		if (r.get("places", []) as Array).has(place):
			out.append(str(r.get("id", "")))
	return out


## The region a place counts as for its loan shark (and its name on screen):
## its "home" when it sits in several, else its one region; "" if none.
static func region(place: String) -> String:
	var home := str(config().get("home", {}).get(place, ""))
	if home != "":
		return home
	var all := regions(place)
	return all[0] if not all.is_empty() else ""


## The regions' factor for `fish` at `place` (1.0 if they don't say): the
## average of its regions' when it sits in several.
static func factor(place: String, fish: String) -> float:
	var total := 0.0
	var n := 0
	for r in config().get("regions", []):
		if (r.get("places", []) as Array).has(place):
			total += float(r.get("fish", {}).get(fish, 1.0))
			n += 1
	return total / n if n > 0 else 1.0


## Today's swing for `fish` at `place`: 1 +/- variance.
static func swing(day: int, place: String, fish: String) -> float:
	var rng := RandomNumberGenerator.new()
	rng.seed = ("%d|%s|%s" % [day, place, fish]).hash()
	var v := float(config().get("variance", 0.25))
	return 1.0 + v * (rng.randf() * 2.0 - 1.0)


## A Hash fish: a trophy (issue #83).
static func is_hash(fish: String) -> bool:
	return FishCatalog.entry(fish).has("hash_of")


## Does this place's market buy Hash fish (and pay extra for them)?
static func wants_hash(place: String) -> bool:
	return has_market(place) and (config().get("hash", {}).get("interested", []) as Array).has(place)


## Does Sinoi carry a Hash fish (in the backpack, placed or in the hand)?
static func carries_hash(save: Dictionary) -> bool:
	var bag := Backpack.from_dict(save.get("play", {}).get("backpack", {}))
	return bag.fish().any(func(p): return is_hash(str((p.get("data", {}) as Dictionary).get("fish", p.item))))


## The Hash Sanbi badge on the Market button and the Fishmonger tile (issue
## #880; Deovandski: "Swap the (!) for a little hash Sanbi picture and only
## show it if the player is carrying hash fish"): a market that buys Hash
## fish, while he carries one.
static func hash_badge(save: Dictionary, place: String) -> bool:
	return wants_hash(place) and carries_hash(save)


## Does this market buy this fish at all? (Hash fish only where they're wanted.)
static func buys(place: String, fish: String) -> bool:
	return has_market(place) and (not is_hash(fish) or wants_hash(place))


## Does this market buy this piece (its data)? Junk worth nothing is only
## tossed (issue #349).
static func buys_piece(place: String, data: Dictionary) -> bool:
	var fish := str(data.get("fish", ""))
	if Junk.is_junk(fish):   # a Hash find or a Kumurso glow: only the scientist (issue #721)
		return has_market(place) and int(data.get("value", 0)) > 0 and Junk.sold_at_markets(fish)
	return buys(place, fish)


## What a caught fish (a backpack piece's data) sells for here today (0: not
## bought here).
static func price(catch_data: Dictionary, place: String, day: int, barter := 1.0) -> int:
	var fish := str(catch_data.get("fish", ""))
	var value := float(catch_data.get("value", 0))
	if Junk.is_junk(fish):   # junk and treasure: no daily swing; stone buyers (issue #349)
		return Junk.price(catch_data, place, barter) if has_market(place) else 0
	if is_hash(fish):
		if not wants_hash(place):
			return 0
		var extra := float(config().get("hash", {}).get("extra", 1.6))
		return maxi(1, roundi(value * extra * swing(day, place, fish) * barter * desert_factor(place)))
	return maxi(1, roundi(value * factor(place, fish) * swing(day, place, fish) * barter * shiny_factor(catch_data, place) * desert_factor(place)))


## What a desert town pays for any fish, times its usual price (issue #963):
## markets.json "desert" by place (Sundeath and Gandew 1.5); 1 elsewhere.
static func desert_factor(place: String) -> float:
	return float(config().get("desert", {}).get(place, 1.0))


## What a market pays for a shiny fish's looks, times its usual price (issue
## #360): markets.json "shiny" by place (Forway and Gandew 2, Freeish 1.5); 1
## anywhere else or for a plain fish.
static func shiny_factor(catch_data: Dictionary, place: String) -> float:
	return looks_factor(place) if bool(catch_data.get("shiny", false)) else 1.0


## What `place` pays for a shiny fish, times its usual price (1: no more).
static func looks_factor(place: String) -> float:
	return float(config().get("shiny", {}).get(place, 1.0))


## True if this market pays more for shiny fish (issue #360).
static func likes_shiny(place: String) -> bool:
	return looks_factor(place) > 1.0


## What a catch sells for at `place` today, with Sinoi's Bartering and his
## inn's market buff (one source for the market, its counter, the
## explainers and the fish pop-up; issue #309).
static func price_today(save: Dictionary, catch_data: Dictionary, place: String) -> int:
	return price(catch_data, place, int(save.get("play", {}).get("day", 1)), Skills.market_bonus(save))


## Sells `pieces` of `bag` at `place`: pearls into the save (less Forway's
## share while Sinoi owes Forway, issue #84), the fish out of the bag, and
## each sale's pearls into its catch log entry and the journal. Returns
## {"earned": the sale, "kept": what he got, "forway": what Forway took}.
static func sell(save: Dictionary, bag: Backpack, pieces: Array, place: String) -> Dictionary:
	var total := 0
	var sold := 0
	for piece in pieces:
		if Gear.is_gear(str(piece.item)):   # gear is never sold (issue #45)
			continue
		var data: Dictionary = piece.get("data", {})
		var fish := str(data.get("fish", piece.item))
		if not buys(place, fish) or (Junk.is_junk(fish) and (int(data.get("value", 0)) <= 0 or not Junk.sold_at_markets(fish))):
			continue
		sold += 1
		if not data.has("fish"):
			data = data.duplicate()
			data["fish"] = fish
		var p := price_today(save, data, place)
		total += p
		bag.remove(piece)
		# Newest first: the fish in the bag were caught lately (#636).
		var entries: Array = save.get("catches", [])
		for k in range(entries.size() - 1, -1, -1):
			var c = entries[k]
			if c is Dictionary and str(c.get("fish", "")) == fish and str(c.get("caught_at", "")) == str(data.get("caught_at", "-")) and int(c.get("pearls", 0)) == 0:
				c.pearls = p
				break
		var entry: Dictionary = save.get("journal", {}).get(fish, {})
		if not entry.is_empty():
			entry.pearls_total = int(entry.get("pearls_total", 0)) + p
	var split := Loans.garnish(save, total)
	save.pearls = int(save.get("pearls", 0)) + int(split.kept)
	var hearts := Merchants.add_sale(save, place, total)   # friendship with its merchants (issue #282)
	if total > 0:
		Achievements.count(save, "fish_sold", sold)
		Achievements.purse(save)
	return {"earned": total, "kept": int(split.kept), "forway": int(split.forway), "hearts": hearts}
