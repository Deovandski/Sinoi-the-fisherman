class_name Jukebox
extends RefCounted
## The song collection (issue #953): each of Deo's songs (music.json's
## tracks) is collected the first time it plays in a game, and Settings ›
## Sounds › Home screen song lets the player pick any collected one for the
## home screen. Everywhere else the music stays by vibe (#498; Deovandski:
## "Home screen only").
##
## The prayer's melodies (tag "prayer", #1062) play only in the prayer, so
## they aren't part of it (music.json "not_for_home").
##
## Kept in the save, outside `play`, so a new game keeps it like the Journal
## (#726): `songs_heard` (track ids, in the order first heard) and
## `settings.home_song` ("" plays the home screen by vibe).
##
##   Jukebox.collect(save, "sincera")   # true the first time
##   Sound.music(Jukebox.home_track(save))


## Every song there is to collect.
static func songs() -> Array[String]:
	var out := MusicCatalog.all()
	for tag in MusicCatalog.data().get("not_for_home", []):
		for track in MusicCatalog.tagged(str(tag)):
			out.erase(track)
	return out


## The tracks heard so far, in the order first heard.
static func heard(save: Dictionary) -> Array:
	return save.get("songs_heard", [])


## Notes that `track` played. True the first time; false for a track that
## isn't one to collect (a placeholder, a prayer's melody) or one already
## collected.
static func collect(save: Dictionary, track: String) -> bool:
	if track == "" or not songs().has(track):
		return false
	var list: Array = save.get("songs_heard", [])
	if list.has(track):
		return false
	list.append(track)
	save["songs_heard"] = list
	return true


## The song picked for the home screen, or "" for by vibe.
static func pick(save: Dictionary) -> String:
	return str(save.get("settings", {}).get("home_song", ""))


static func set_pick(save: Dictionary, track: String) -> void:
	if typeof(save.get("settings")) != TYPE_DICTIONARY:
		save["settings"] = {}
	save.settings["home_song"] = track


## What the home screen plays: the picked song if it's been heard, else its
## vibe ("title").
static func home_track(save: Dictionary) -> String:
	var t := pick(save)
	return t if t != "" and heard(save).has(t) else "title"
