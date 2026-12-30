class_name Magazine
extends RefCounted
## Tight Lines, the game's old-school magazine guide (issue #1167), as data:
## data/magazine.json, written by tools/magazine.py from the website's source
## (tools/site_parts/magazine.json) and the game's own numbers, fish, games
## and achievements. Never edit the JSON; MagazinePages draws it and
## scripts/magazine_screen.gd turns its pages.
##
##   Magazine.pages()                    # [{id, tab, kicker, title, colour, blocks}]
##   Magazine.text("Costs {fee} pearls.")   # translated, its numbers in place
##   Magazine.word("tip")                # "Hot tip!"

const PATH := "res://data/magazine.json"

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		var file := FileAccess.open(PATH, FileAccess.READ)
		var parsed: Variant = JSON.parse_string(file.get_as_text()) if file != null else null
		if typeof(parsed) == TYPE_DICTIONARY:
			_data = parsed
		else:
			push_error("Magazine: can't read %s" % PATH)
	return _data


static func pages() -> Array:
	return data().get("pages", [])


## A text of the magazine in the player's language. A {number} is filled in
## after translating, so a number that changes never undoes a translation.
static func text(english: String) -> String:
	return str(TranslationServer.translate(english)).format(data().get("numbers", {}))


static func word(id: String) -> String:
	return text(str(data().get("words", {}).get(id, "")))


## "Issue 0.5"
static func issue() -> String:
	return "%s %s" % [text(str(data().get("issue", ""))), str(data().get("number", ""))]


## The picture of a card or a block: "fish/sanbi", "item/junk_grubs",
## "game/reel_spin", "land/bone_sack" or "pic/docks". A medal is the
## achievement's own (AchievementMedals), so it isn't here.
static func picture(pic: String) -> Texture2D:
	var kind := pic.get_slice("/", 0)
	var id := pic.get_slice("/", 1)
	match kind:
		"fish":
			return FishCatalog.art(id, 32)
		"item":
			return Art.tex("res://assets/placeholder/junk/%s_big32.png" % id)
	var path := "res://assets/magazine/%s_%s.png" % [kind, id]
	return load(path) if ResourceLoader.exists(path) else null
