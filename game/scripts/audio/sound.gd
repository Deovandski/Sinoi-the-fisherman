class_name Sound
extends RefCounted
## Music and sound effects from anywhere (issue #74):
##
##   Sound.play("coin")            # a sound effect, once
##   Sound.music("night")          # a vibe's music (fades from the last)
##   Sound.music_for("world", "", "winter")  # world_winter tracks if there are any, else world
##
## It reaches the "Audio" autoload (scripts/autoload/audio.gd) by path, so
## scripts that use it still load in the headless tests, where it's absent
## (then it does nothing).

const MUSIC_BUS := "Music"
const SFX_BUS := "SFX"
## How loud the sound effects are at full volume (issue #184): 15%, so they
## sit under Deo's music (first 30%; Deo: "still too loud. Cut it back 50%").
## The slider in the gear still goes 0 to 100% on top.
const SFX_LEVEL := 0.15


## The bus for music or sound effects ("Music" / "SFX"), so their volumes
## are set apart (issue #91):  player.bus = Sound.bus(Sound.SFX_BUS)
## Both are in game/default_bus_layout.tres, which loads at start. They must
## be there: in the web build (Web Audio "sample" playback) a bus added while
## the game runs never reaches the speakers (issue #106). Adding one here is
## only a fallback for the headless tests.
static func bus(bus_name: String) -> String:
	if AudioServer.get_bus_index(bus_name) < 0:
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, bus_name)
		AudioServer.set_bus_send(i, "Master")
	return bus_name


## A setting's volume, 0..1 (settings.music_volume / settings.sounds_volume).
static func volume(settings: Dictionary, key: String) -> float:
	return clampf(float(settings.get(key, 1.0)), 0.0, 1.0)


## Sets a bus to a volume, 0..1 (0 mutes it). The sound effects' bus is
## scaled by SFX_LEVEL, so 100% on their slider is 15% of what it was.
static func set_bus_volume(bus_name: String, v: float) -> void:
	var i := AudioServer.get_bus_index(bus(bus_name))
	AudioServer.set_bus_mute(i, v <= 0.001)
	var level := v * (SFX_LEVEL if bus_name == SFX_BUS else 1.0)
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(level, 0.001)))


static func _audio() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	return tree.root.get_node_or_null("Audio") if tree != null else null


static func play(name: String) -> void:
	var a := _audio()
	if a != null:
		a.play(name)


static func music(name: String) -> void:
	var a := _audio()
	if a != null:
		a.music(name)


## Plays the best music for a vibe, place and season (issue #182: Deo's
## Suno soundtrack, with tracks for the cities and seasons to come). Looks
## for tracks tagged, in order: <vibe>_<place>_<season>, <vibe>_<place>,
## <vibe>_<season>, then plain <vibe> (game/data/music.json).
static func music_for(vibe: String, place := "", season := "") -> void:
	music(track_for(vibe, place, season))


static func track_for(vibe: String, place := "", season := "") -> String:
	var tries: Array[String] = []
	if place != "" and season != "":
		tries.append("%s_%s_%s" % [vibe, place, season])
	if place != "":
		tries.append("%s_%s" % [vibe, place])
	if season != "":
		tries.append("%s_%s" % [vibe, season])
	for name in tries:
		if not MusicCatalog.tagged(name).is_empty():
			return name
	return vibe


## Whether there's music for this name: a track's file, or a vibe with
## tracks (its own or "any" ones).
static func has_track(name: String) -> bool:
	if names("music").has(name) or not MusicCatalog.tagged(name).is_empty():
		return true
	return name in MusicCatalog.VIBES and not MusicCatalog.tracks(name).is_empty()


## Trouble on the road: a record scratch stops the music (issue #255).
static func scratch() -> void:
	var a := _audio()
	if a != null:
		a.scratch()


## The trouble is over: the music fades back in where it stopped.
static func unscratch() -> void:
	var a := _audio()
	if a != null:
		a.unscratch()


static func stop_music() -> void:
	var a := _audio()
	if a != null:
		a.stop_music()


static func sounds_on() -> bool:
	var a := _audio()
	return a == null or a.sounds_on()


## After the Music or Sound effects volume changes in the save.
static func refresh() -> void:
	var a := _audio()
	if a != null:
		a.refresh()


## Every sound or track there is, by name: kind "sfx" or "music".
static func names(kind: String) -> Array[String]:
	var out: Array[String] = []
	for folder in ["res://assets/%s" % kind, "res://assets/placeholder/%s" % kind]:
		if not DirAccess.dir_exists_absolute(folder):
			continue
		for f in ResourceLoader.list_directory(folder):
			var n := f.get_basename()
			if (f.ends_with(".ogg") or f.ends_with(".wav")) and not out.has(n):
				out.append(n)
	out.sort()
	return out
