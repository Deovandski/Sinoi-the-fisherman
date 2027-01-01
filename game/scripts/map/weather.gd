class_name Weather
extends RefCounted
## Weather (issue #145; Deovandski, 2026-12-03). Every game day each place
## has a weather (clear, cloudy, rain, storm, fog, snow). It's Vraki's own, the
## same in every game (issue #1173; Deovandski, 2026-12-26: "the weather is going
## to be the same for all games on all those days"): VrakiWeather works it out
## from the date and the place's spot on the World Lore's map
## (data/vraki_weather.json; tools/shared_weather.py copies both from Vraki
## Atlas). A game with one weather a day has the noon's. What it does to the
## fishing is this game's (data/weather.json): fights get easier or harder, some
## fish bite more or less, some don't show up at all.
##
##   Weather.at(day, "Sanbi")          # "rain"
##   Weather.difficulty("storm")        # added to every fight that day
##   Weather.bite("rain", fish)         # how much more (or less) it bites; 0 = absent
##   Weather.label("rain")              # "Rain" (translated)
##   Weather.icon("rain")               # a 9 x 9 picture

const DATA := "res://data/weather.json"
const SHARED := "res://data/vraki_weather.json"
const NOON := 8       # the half timehunk of Sunnulow, for a game with one weather a day
const COAST := "coast"
const KEPT := 4000    # weathers remembered: a calendar page asks for a whole month at each redraw

static var _config: Dictionary
static var _vraki: VrakiWeather
static var _climates := {}
static var _seen := {}
static var _icons := {}


static func config() -> Dictionary:
	if _config.is_empty():
		var file := FileAccess.open(DATA, FileAccess.READ)
		var parsed: Variant = JSON.parse_string(file.get_as_text()) if file != null else null
		_config = parsed if typeof(parsed) == TYPE_DICTIONARY else {}
	return _config


static func kinds() -> Array:
	return config().get("kinds", ["clear"])


static func vraki() -> VrakiWeather:
	if _vraki == null:
		var file := FileAccess.open(SHARED, FileAccess.READ)
		_vraki = VrakiWeather.new(JSON.parse_string(file.get_as_text()))
	return _vraki


## Where `place` is on the World Lore's map: {"id", "x", "y", "zone"} ({} for
## a place the game's map doesn't have).
static func spot(place: String) -> Dictionary:
	return vraki().data.here.get(place, {})


## A place's climate: its own, or its zone's (the coast's where a zone has none).
static func climate(place: String) -> Dictionary:
	var here := spot(place)
	return _climate(str(here.get("id", "")), str(here.get("zone", "")))


static func _climate(id: String, zone: String) -> Dictionary:
	var name := id + "|" + zone
	if not _climates.has(name):
		var w := vraki()
		var known: bool = w.data.places.has(id) or w.zone_climate.has(zone)
		_climates[name] = w.place(id, zone) if known else w.climate(COAST)
	return _climates[name]


## The weather at a place on game day `day`: the noon of that Vraki day there.
static func at(day: int, place: String) -> String:
	var here := spot(place)
	if here.is_empty():
		return "clear"
	return str(noon(day, float(here.x), float(here.y), str(here.zone), str(here.id)).kind)


## The noon of game day `day` at a spot of the World Lore's map: {"kind",
## "temp" (degrees), "humidity", "wet", "fog"}. A Winga's way asks it too (Winga.held()).
static func noon(day: int, x: float, y: float, zone: String, id := "") -> Dictionary:
	var asked := "%d|%s|%s" % [day, x, y]
	if not _seen.has(asked):
		if _seen.size() > KEPT:
			_seen.clear()
		_seen[asked] = vraki().at(VrakiDate.day_number(day), NOON, x, y, _climate(id, zone))
	return _seen[asked]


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
