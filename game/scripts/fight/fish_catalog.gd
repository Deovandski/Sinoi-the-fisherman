class_name FishCatalog
extends RefCounted
## Reads data/fish.json: every fish, its reward and its fight sections.

const PATH := "res://data/fish.json"

static var _entries: Array = []
static var _rules: Dictionary = {}
static var _rewards: Dictionary = {}
## Where the journal's "Read more" sends curious players (the series'
## website, from data/credits.json).
static func lore_link() -> String:
	return Credits.link("series")


## What a catch earns (quality tiers, size and pearl bonuses), from "rewards".
static func rewards() -> Dictionary:
	entries()
	return _rewards


## Rules for every fish fight (start fill, carry-over), from "rules".
static func rules() -> Dictionary:
	entries()
	return _rules


static func entries() -> Array:
	if _entries.is_empty():
		var file := FileAccess.open(PATH, FileAccess.READ)
		if file == null:
			push_error("FishCatalog: can't open %s" % PATH)
			return []
		var parsed: Variant = JSON.parse_string(file.get_as_text())
		if typeof(parsed) == TYPE_DICTIONARY and parsed.has("fish"):
			_entries = parsed.fish
			_rules = parsed.get("rules", {})
			_rewards = parsed.get("rewards", {})
		else:
			push_error("FishCatalog: %s has no 'fish' list" % PATH)
	return _entries


static func entry(id: String) -> Dictionary:
	for e in entries():
		if e.id == id:
			return e
	return {}


## A fish's art at 12 (fight-box marker), 16 (icon) or 32 (catch pop-up and
## journal) pixels: the illustrator's file when it exists, else the
## placeholder from tools/mock_art.py; null if neither does.
static func art(id: String, px := 32) -> Texture2D:
	var label: String = {12: "marker12", 16: "icon16", 32: "big32"}.get(px, "big32")
	for folder in ["res://assets/fish/", "res://assets/placeholder/fish/"]:
		var path := "%sfish_%s_%s.png" % [folder, id, label]
		if ResourceLoader.exists(path):
			return load(path)
	return null
