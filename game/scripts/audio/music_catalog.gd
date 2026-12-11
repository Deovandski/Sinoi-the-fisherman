class_name MusicCatalog
extends RefCounted
## Deo's soundtrack (issue #182): which of his tracks play where, from
## game/data/music.json. A screen asks for a vibe ("title", "world", "day",
## "night", "inn": the inn and the road between towns, one group since issue
## #485, "trouble":
## Itanema's screens and the endings, issue #434); the vibe plays the tracks
## tagged with it, plus the ones tagged "any" (everywhere but the main menu
## and trouble, which keep to their own).
##
##   MusicCatalog.tracks("world")   # ["blue-scales-slow", "fishing-for-a-future", ...]
##   MusicCatalog.tagged("inn")     # only the ones tagged "inn" (no "any")

const PATH := "res://data/music.json"
## The vibes the game asks for. Places and seasons narrow them
## ("world_winter"), but these are the ones every screen falls back to.
const VIBES := ["title", "world", "day", "night", "inn", "trouble"]
const ANYWHERE := "any"
const MENU := "title"
## Vibes that play only their own tracks, never the "any" ones: the main menu,
## and trouble (issue #434; Deo: "It is a heavy departure from the rest of the
## game but that's the whole point").
const OWN_ONLY := [MENU, "trouble"]

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		_data = parsed if typeof(parsed) == TYPE_DICTIONARY else {"tracks": {}}
	return _data


## Every track's file name (without .ogg), sorted.
static func all() -> Array[String]:
	var out: Array[String] = []
	for name in data().get("tracks", {}):
		out.append(str(name))
	out.sort()
	return out


static func title_of(track: String) -> String:
	return str(data().get("tracks", {}).get(track, {}).get("title", track))


## The tracks tagged with exactly this vibe.
static func tagged(vibe: String) -> Array[String]:
	var out: Array[String] = []
	for name in all():
		if vibe in data().tracks[name].get("vibes", []):
			out.append(name)
	return out


## What plays for a vibe: its own tracks, and the "any" ones (but the main
## menu and trouble keep to their own, OWN_ONLY).
static func tracks(vibe: String) -> Array[String]:
	var out := tagged(vibe)
	if not OWN_ONLY.has(vibe.get_slice("_", 0)):
		for name in tagged(ANYWHERE):
			if not out.has(name):
				out.append(name)
	return out


## Tracks that no screen ever plays (issue #428): no vibes, or only vibes the
## game never asks for (a narrowed vibe such as "night_sanbi_summer" counts
## by its first word). Debug › Music lists them in red, and test_sounds fails
## while any is left, so every new track gets a place.
static func unused() -> Array[String]:
	var out: Array[String] = []
	for name in all():
		var used := false
		for v in data().tracks[name].get("vibes", []):
			var base := str(v).get_slice("_", 0)
			if str(v) == ANYWHERE or VIBES.has(base):
				used = true
		if not used:
			out.append(name)
	return out
