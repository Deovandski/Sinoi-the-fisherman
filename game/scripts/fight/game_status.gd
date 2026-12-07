class_name GameStatus
## Where each fish game and land game stands (issue #409): Ready (green,
## locked), Testing (yellow, the default) or Needs work (red), from
## data/game_status.json. Debug › Fish games and Land games show it as a light
## on every name in the picker.
##
##   picker.add_icon_item(GameStatus.icon(GameStatus.state("slide_guide")), "Slide Guide")
##
## A Ready game's code and settings are locked: tools/game_status.py --check
## (CI) fails when they change. Ask Deo first (CLAUDE.md, "Ready games").

const LED := ["..ooo..", ".oLMMo.", "oLMMMMo", "oMMMMMo", "oMMMMDo", ".oMMDo.", "..ooo.."]
static var _data: Dictionary = {}
static var _icons: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		var f := FileAccess.open("res://data/game_status.json", FileAccess.READ)
		if f != null:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			if typeof(parsed) == TYPE_DICTIONARY:
				_data = parsed
	return _data


## "ready", "testing" or "rework" for a game id.
static func state(id: String) -> String:
	var s := str(data().get("games", {}).get(id, {}).get("status", data().get("default", "testing")))
	return s if data().get("states", {}).has(s) else "testing"


static func is_ready(id: String) -> bool:
	return state(id) == "ready"


## The light's colour.
static func color(s: String) -> Color:
	return Color(str(data().get("states", {}).get(s, {}).get("color", "feae34")))


## "Ready", "Testing", "Needs work", translated.
static func name_of(s: String) -> String:
	match s:
		"ready":
			return TranslationServer.translate("Ready")
		"rework":
			return TranslationServer.translate("Needs work")
	return TranslationServer.translate("Testing")


## A 7 x 7 light in the state's colour, for a picker's items.
static func icon(s: String) -> Texture2D:
	if _icons.has(s):
		return _icons[s]
	var c := color(s)
	var shades := {"o": Color("1b2233"), "L": c.lightened(0.55), "M": c, "D": c.darkened(0.3)}
	var img := Image.create(LED.size(), LED.size(), false, Image.FORMAT_RGBA8)
	for y in LED.size():
		for x in str(LED[y]).length():
			var k := str(LED[y])[x]
			if shades.has(k):
				img.set_pixel(x, y, shades[k])
	var tex := ImageTexture.create_from_image(img)
	_icons[s] = tex
	return tex
