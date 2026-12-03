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
