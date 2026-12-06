class_name Seasons
extends RefCounted
## The seasons (issue #154; Deovandski, 2026-12-03): the Vraki months are the
## seasons (data/calendar.json: Asa spring, Paulin summer, Moacir fall,
## Adrian winter). The fishing backgrounds change with them; the world map
## doesn't, but shows a badge for the season that opens the calendar.
##
##   Seasons.of(day)            # "winter" on day 1 (Adrian 39th, 1015 A.G.)
##   Seasons.label("winter")    # "Winter", translated
##   Seasons.icon("winter")     # a 9x9 icon (a snowflake)
##   Seasons.bite("winter", fish)  # how often it bites then (0: not at all)
##
## The seasons also change which fish bite (fish.json "seasons") and the
## weather's odds (weather.json "seasons", snow in winter): issue #160.

const ALL := ["spring", "summer", "fall", "winter"]

static var _icons := {}


## The season of game day `day`: "spring", "summer", "fall" or "winter".
static func of(day: int) -> String:
	return str(VrakiDate.of(day).season).to_lower()


## The season of the game day in a save.
static func now(save: Dictionary) -> String:
	return of(int(save.get("play", {}).get("day", 1)))


## The season's name to show ("Winter"), from calendar.json.
static func label(season: String) -> String:
	for m in VrakiDate.months():
		if str(m.get("season", "")).to_lower() == season:
			return TranslationServer.translate(str(m.season))
	return season.capitalize()


## How often `fish` bites in `season`, times its usual bite (fish.json
## "seasons"; 1 if not given, 0 if it doesn't bite then). Hash fish keep
## to the night and aren't changed by the season.
static func bite(season: String, fish: Dictionary) -> float:
	if season == "" or fish.has("hash_of"):
		return 1.0
	return float(fish.get("seasons", {}).get(season, 1.0))


## What the season does, for FishChips (issue #284): {"more", "fewer",
## "none": [fish ids], "fight": 0}.
static func changes(season: String) -> Dictionary:
	var out := {"more": [], "fewer": [], "none": [], "fight": 0}
	for f in FishCatalog.entries():
		var b := bite(season, f)
		if b <= 0.0:
			out.none.append(str(f.id))
		elif b > 1.0:
			out.more.append(str(f.id))
		elif b < 1.0:
			out.fewer.append(str(f.id))
	return out

## What the season does to the fishing: "More Sanbi. Fewer Magatum,
## Karkoi." ("" when it changes nothing).
static func describe(season: String) -> String:
	var more: Array[String] = []
	var fewer: Array[String] = []
	var none: Array[String] = []
	for f in FishCatalog.entries():
		var b := bite(season, f)
		var name := TranslationServer.translate(str(f.get("name", f.id)))
		if b <= 0.0:
			none.append(name)
		elif b > 1.0:
			more.append(name)
		elif b < 1.0:
			fewer.append(name)
	var parts: Array[String] = []
	if not more.is_empty():
		parts.append(TranslationServer.translate("More %s.") % ", ".join(more))
	if not fewer.is_empty():
		parts.append(TranslationServer.translate("Fewer %s.") % ", ".join(fewer))
	if not none.is_empty():
		parts.append(TranslationServer.translate("No %s.") % ", ".join(none))
	return " ".join(parts)


## A 9x9 icon: a blossom (spring), a leaf (summer), an orange leaf (fall),
## a snowflake (winter). Drawn here, like the weather icons.
static func icon(season: String) -> Texture2D:
	if _icons.has(season):
		return _icons[season]
	var rows: Array = {
		"spring": [
			"...P.P...",
			"..PPPPP..",
			".PPPYPPP.",
			"..PYYYP..",
			".PPPYPPP.",
			"..PPPPP..",
			"...P.P...",
			"....G....",
			"...GG....",
		],
		"summer": [
			"......GG.",
			"....GGGG.",
			"...GGLGG.",
			"..GGLGGG.",
			"..GLGGG..",
			".GLGGG...",
			".LGGG....",
			"L........",
			".........",
		],
		"fall": [
			"......OO.",
			"....OOOO.",
			"...OORRO.",
			"..OORROO.",
			"..ORROO..",
			".ORROO...",
			".ROOO....",
			"B........",
			".........",
		],
		"winter": [
			"....W....",
			".W..W..W.",
			"..W.W.W..",
			"...WWW...",
			"WWWWCWWWW",
			"...WWW...",
			"..W.W.W..",
			".W..W..W.",
			"....W....",
		],
	}.get(season, [])
	var colours := {"P": Color("f6757a"), "Y": Color("fee761"), "G": Color("63c74d"), "L": Color("3e8948"),
		"O": Color("f77622"), "R": Color("be4a2f"), "B": Color("733e39"), "W": Color("ffffff"), "C": Color("2ce8f5")}
	var img := Image.create(9, 9, false, Image.FORMAT_RGBA8)
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			if colours.has(row[x]):
				img.set_pixel(x, y, colours[row[x]])
	var tex := ImageTexture.create_from_image(img)
	_icons[season] = tex
	return tex
