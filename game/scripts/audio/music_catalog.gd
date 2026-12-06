class_name MusicCatalog
extends RefCounted
## Deo's soundtrack (issue #182): which of his tracks play where, from
## game/data/music.json. A screen asks for a vibe ("title", "world", "day",
## "night", "inn", "road": the journey between towns, issue #257); the vibe plays the tracks tagged with it, plus the ones
## tagged "any" (everywhere but the main menu).
##
##   MusicCatalog.tracks("world")   # ["blue-scales-slow", "fishing-for-a-future", ...]
##   MusicCatalog.tagged("inn")     # only the ones tagged "inn" (no "any")

const PATH := "res://data/music.json"
## The vibes the game asks for. Places and seasons narrow them
## ("world_winter"), but these are the ones every screen falls back to.
const VIBES := ["title", "world", "day", "night", "inn", "road"]
const ANYWHERE := "any"
const MENU := "title"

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


## Whether a track may also play as its alt from halfway (issue #342): yes
## unless its line says "alt": false. Audio decides by its length.
static func alt_allowed(track: String) -> bool:
	return data().get("tracks", {}).get(track, {}).get("alt", true) != false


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
## menu keeps to its own).
static func tracks(vibe: String) -> Array[String]:
	var out := tagged(vibe)
	if vibe != MENU and not vibe.begins_with(MENU + "_"):
		for name in tagged(ANYWHERE):
			if not out.has(name):
				out.append(name)
	return out
