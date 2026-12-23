class_name MusicCatalog
extends RefCounted
## Deo's soundtrack (issue #182), by vibe (issue #498): every track has tags
## (intro, chill, fast, intense, dark, voiced, instrumental, day, night,
## prayer) and every screen has the tags it needs and the ones it prefers, all in
## game/data/music.json. A screen keeps the song that's playing when it has
## every tag the screen needs, and only changes it when the vibe has to be
## different (Deovandski, 2026-12-11: "let songs play through different
## screens if the vibe match, and only change it if the vibe needs to be
## different").
##
##   MusicCatalog.tags_of("dies-irie")        # ["intense", "dark", "instrumental", "day", "night"]
##   MusicCatalog.need("world", true)         # ["night"]: the map at night
##   MusicCatalog.tracks("day")               # every track a day trip can play
##   MusicCatalog.fits("sincera", "night")    # true

const PATH := "res://data/music.json"
## The screens the game asks for ("title" is the main menu, "world" the map
## and the menus, "day"/"night" fishing, "hash_waters" fishing in water
## high on Hash fish, "big_fight" a fight with a legend or a Hash fish, "inn"
## the inn and the road, "trouble" Itanema's screens and the endings,
## "prayer" the melody under the Safe Fishing Prayer, #1062). Their tags are
## in music.json.
const SCREENS := ["title", "world", "day", "night", "hash_waters", "big_fight", "inn", "trouble", "prayer"]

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


## Every tag there is, in the order Debug › Music shows them.
static func all_tags() -> Array[String]:
	var out: Array[String] = []
	for tag in data().get("tags", {}):
		out.append(str(tag))
	return out


## A track's tags, in all_tags()'s order.
static func tags_of(track: String) -> Array[String]:
	var own: Array = data().get("tracks", {}).get(track, {}).get("tags", [])
	var out: Array[String] = []
	for tag in all_tags():
		if own.has(tag):
			out.append(tag)
	return out


## The tracks with this tag.
static func tagged(tag: String) -> Array[String]:
	var out: Array[String] = []
	for name in all():
		if tags_of(name).has(tag):
			out.append(name)
	return out


## A screen's key as the music player keeps it: "world:night" for a screen
## that follows the time of day, else the screen itself.
static func key(screen: String, night := false) -> String:
	if bool(_screen(screen).get("time", false)):
		return "%s:%s" % [screen, "night" if night else "day"]
	return screen


## A screen's tags as the player asked: its "need" list, plus "day" or
## "night" for a screen with "time" (key() spells it "world:night").
static func need(screen_key: String, night := false) -> Array[String]:
	var screen := screen_key.get_slice(":", 0)
	if screen_key.contains(":"):
		night = screen_key.get_slice(":", 1) == "night"
	var s := _screen(screen)
	var out: Array[String] = []
	for tag in s.get("need", []):
		out.append(str(tag))
	if bool(s.get("time", false)):
		out.append("night" if night else "day")
	return out


static func prefer(screen_key: String) -> Array[String]:
	var out: Array[String] = []
	for tag in _screen(screen_key.get_slice(":", 0)).get("prefer", []):
		out.append(str(tag))
	return out


## Whether `track` plays on this screen: it has every tag the screen needs,
## and no tag that only plays when asked (intense, dark) that the screen
## doesn't need.
static func fits(track: String, screen_key: String, night := false) -> bool:
	var tags := tags_of(track)
	var needed := need(screen_key, night)
	for tag in needed:
		if not tags.has(tag):
			return false
	for tag in data().get("only_when_asked", []):
		if tags.has(str(tag)) and not needed.has(str(tag)):
			return false
	return true


## Every track a screen can play, sorted.
static func tracks(screen_key: String, night := false) -> Array[String]:
	var out: Array[String] = []
	for name in all():
		if fits(name, screen_key, night):
			out.append(name)
	return out


## How likely a track is to come next on a screen: 1, times prefer_weight
## for each tag it has that the screen prefers.
static func weight(track: String, screen_key: String) -> float:
	var w := 1.0
	var tags := tags_of(track)
	for tag in prefer(screen_key):
		if tags.has(tag):
			w *= float(data().get("prefer_weight", 3))
	return w


## `list` in a random order where the preferred tracks tend to come first
## (a weighted shuffle: each next pick is drawn by weight()).
static func shuffled(list: Array[String], screen_key: String, rng: RandomNumberGenerator = null) -> Array[String]:
	var left := list.duplicate()
	var out: Array[String] = []
	while not left.is_empty():
		var total := 0.0
		for t in left:
			total += weight(t, screen_key)
		var roll := (rng.randf() if rng != null else randf()) * total
		var pick: String = left[-1]
		for t in left:
			roll -= weight(t, screen_key)
			if roll <= 0.0:
				pick = t
				break
		out.append(pick)
		left.erase(pick)
	return out


## Every screen, by day and by night where it follows the time: the keys
## Debug › Music lists.
static func screen_keys() -> Array[String]:
	var out: Array[String] = []
	for screen in SCREENS:
		if bool(_screen(screen).get("time", false)):
			out.append(key(screen, false))
			out.append(key(screen, true))
		else:
			out.append(screen)
	return out


## Tracks that no screen ever plays (issue #428): Debug › Music lists them
## in red, and test_sounds fails while any is left, so every track's tags
## fit at least one screen.
static func unused() -> Array[String]:
	var out: Array[String] = []
	for name in all():
		var used := false
		for k in screen_keys():
			if fits(name, k):
				used = true
				break
		if not used:
			out.append(name)
	return out


static func _screen(screen: String) -> Dictionary:
	return data().get("screens", {}).get(screen, {})
