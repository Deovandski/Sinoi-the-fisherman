class_name Weather
extends RefCounted
## Weather (issue #145; Deovandski, 2026-12-03). Every game day each place
## has a weather (clear, cloudy, rain, storm, fog), from its climate's odds
## (data/weather.json: by market region, with some places of their own). The
## day and the climate pick it, so it's the same every time you look and
## reloading doesn't change it. It changes fishing: fights get easier or
## harder, some fish bite more or less, some don't show up at all.
##
##   Weather.at(day, "Sanbi")          # "rain"
##   Weather.difficulty("storm")        # added to every fight that day
##   Weather.bite("rain", fish)         # how much more (or less) it bites; 0 = absent
##   Weather.label("rain")              # "Rain" (translated)
##   Weather.icon("rain")               # a 9 x 9 picture

const DATA := "res://data/weather.json"

static var _config: Dictionary
static var _icons := {}


static func config() -> Dictionary:
	if _config.is_empty():
		var file := FileAccess.open(DATA, FileAccess.READ)
		var parsed: Variant = JSON.parse_string(file.get_as_text()) if file != null else null
		_config = parsed if typeof(parsed) == TYPE_DICTIONARY else {}
	return _config


static func kinds() -> Array:
	return config().get("kinds", ["clear"])


## The climate a place uses: its own, else the one "climate_of" puts it in,
## else default (issue #268: no longer the market region).
static func climate_of(place: String) -> String:
	if config().get("places", {}).has(place):
		return place
	var of: Dictionary = config().get("climate_of", {})
	for climate in of:
		if (of[climate] as Array).has(place) and config().get("climates", {}).has(climate):
			return str(climate)
	return "default"


static func _odds(climate: String) -> Dictionary:
	if config().get("places", {}).has(climate):
		return config().places[climate]
	return config().get("climates", {}).get(climate, config().get("climates", {}).get("default", {"clear": 1}))


## A climate's odds in a season (issue #160): each weather's weight times
## the season's factor, and in winter part of the rain falls as snow (not in
## warm climates).
static func season_odds(climate: String, season: String) -> Dictionary:
	var odds := _odds(climate).duplicate()
	var factors: Dictionary = config().get("seasons", {}).get(season, {})
	for k in factors:
		odds[k] = float(odds.get(k, 0)) * float(factors[k])
	var snow: Dictionary = config().get("snow", {})
	if season == "winter" and not (snow.get("warm", []) as Array).has(climate):
		var rain := float(odds.get("rain", 0))
		var share := float(snow.get("from_rain", 0.0))
		odds["snow"] = float(odds.get("snow", 0)) + rain * share
		odds["rain"] = rain * (1.0 - share)
	return odds


## The weather at a place on game day `day` (in that day's season).
static func at(day: int, place: String) -> String:
	var climate := climate_of(place)
	var odds := season_odds(climate, Seasons.of(day))
	var total := 0.0
	for k in kinds():
		total += float(odds.get(k, 0))
	if total <= 0.0:
		return "clear"
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("weather|%d|%s" % [day, climate])
	var roll := rng.randf() * total
	for k in kinds():
		roll -= float(odds.get(k, 0))
		if roll < 0.0:
			return str(k)
	return str(kinds()[-1])


static func label(kind: String) -> String:
	return TranslationServer.translate(str(config().get("names", {}).get(kind, kind.capitalize())))


static func effects(kind: String) -> Dictionary:
	return config().get("effects", {}).get(kind, {})


## Added to every fight's difficulty in this weather.
static func difficulty(kind: String) -> float:
	return float(effects(kind).get("difficulty", 0.0))


## How much more a fish bites in this weather (1 = as usual, 0 = it doesn't
## show up).
static func bite(kind: String, fish: Dictionary) -> float:
	var e := effects(kind)
	var id := str(fish.get("id", ""))
	if (e.get("absent", []) as Array).has(id):
		return 0.0
	var m := float(e.get("bite", {}).get(id, 1.0))
	if fish.has("hash_of"):
		m *= float(e.get("bite", {}).get("hash", 1.0))
	return m


## What the weather does, for FishChips (issue #284): {"more", "fewer",
## "none": [fish ids, or "hash" for every Hash fish], "fight": 1 harder, -1
## easier, 0 as usual}.
static func changes(kind: String) -> Dictionary:
	var e := effects(kind)
	var out := {"more": [], "fewer": [], "none": [], "fight": 0}
	var d := difficulty(kind)
	out.fight = 1 if d > 0.001 else (-1 if d < -0.001 else 0)
	for id in e.get("bite", {}):
		if float(e.bite[id]) > 1.0:
			out.more.append(str(id))
		elif float(e.bite[id]) < 1.0:
			out.fewer.append(str(id))
	for id in e.get("absent", []):
		out.none.append(str(id))
	return out

## What the weather does, in a line: "Harder fights. More Sanbi, Hash fish. No Magatum."
static func describe(kind: String) -> String:
	var e := effects(kind)
	var parts: Array[String] = []
	var d := difficulty(kind)
	if d > 0.001:
		parts.append(TranslationServer.translate("Harder fights."))
	elif d < -0.001:
		parts.append(TranslationServer.translate("Easier fights."))
	var more: Array[String] = []
	var fewer: Array[String] = []
	for id in e.get("bite", {}):
		var label := TranslationServer.translate("Hash fish") if str(id) == "hash" else TranslationServer.translate(str(FishCatalog.entry(str(id)).get("name", id)))
		if float(e.bite[id]) > 1.0:
			more.append(label)
		elif float(e.bite[id]) < 1.0:
			fewer.append(label)
	if not more.is_empty():
		parts.append(TranslationServer.translate("More %s.") % ", ".join(more))
	if not fewer.is_empty():
		parts.append(TranslationServer.translate("Fewer %s.") % ", ".join(fewer))
	var absent: Array[String] = []
	for id in e.get("absent", []):
		absent.append(TranslationServer.translate(str(FishCatalog.entry(str(id)).get("name", id))))
	if not absent.is_empty():
		parts.append(TranslationServer.translate("No %s.") % ", ".join(absent))
	return " ".join(parts) if not parts.is_empty() else TranslationServer.translate("Fish bite as usual.")


## A 9 x 9 pixel picture of the weather, drawn once.
static func icon(kind: String) -> ImageTexture:
	if _icons.has(kind):
		return _icons[kind]
	var shapes := {
		"clear": ["....Y....", ".Y.....Y.", "...YYY...", "..YYYYY..", "Y.YYYYY.Y", "..YYYYY..", "...YYY...", ".Y.....Y.", "....Y...."],
		"cloudy": [".........", ".........", "...WWW...", "..WWWWW..", ".WWWWWWW.", "WWWWWWWWW", ".WWWWWWW.", ".........", "........."],
		"rain": ["...WWW...", "..WWWWW..", ".WWWWWWW.", "WWWWWWWWW", ".........", ".B..B..B.", "B..B..B..", ".B..B..B.", "B..B..B.."],
		"storm": ["...GGG...", "..GGGGG..", ".GGGGGGG.", "GGGGGGGGG", "....YY...", "...YY....", "..YYYY...", "....YY...", "...Y....."],
		"fog": [".........", "WWWW.WWW.", ".........", ".WWWWW.WW", ".........", "WW.WWWWW.", ".........", ".WWWW.WWW", "........."],
		"snow": ["...WWW...", "..WWWWW..", ".WWWWWWW.", "WWWWWWWWW", ".........", ".S...S...", "...S...S.", ".S...S...", "...S...S."],
	}
	var colors := {"Y": Color("feae34"), "W": Color("c0cbdc"), "B": Color("0099db"), "G": Color("5a6988"), "S": Color("ffffff")}
	var img := Image.create(9, 9, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var rows: Array = shapes.get(kind, shapes.clear)
	for y in rows.size():
		for x in str(rows[y]).length():
			var c := str(rows[y])[x]
			if colors.has(c):
				img.set_pixel(x, y, colors[c])
	_icons[kind] = ImageTexture.create_from_image(img)
	return _icons[kind]
