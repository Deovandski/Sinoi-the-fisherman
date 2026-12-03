class_name Sound
extends RefCounted
## Music and sound effects from anywhere (issue #74):
##
##   Sound.play("coin")            # a sound effect, once
##   Sound.music("fishing_night")  # a looping track (fades from the last)
##
## It reaches the "Audio" autoload (scripts/autoload/audio.gd) by path, so
## scripts that use it still load in the headless tests, where it's absent
## (then it does nothing).

const MUSIC_BUS := "Music"
const SFX_BUS := "SFX"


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


## Sets a bus to a volume, 0..1 (0 mutes it).
static func set_bus_volume(bus_name: String, v: float) -> void:
	var i := AudioServer.get_bus_index(bus(bus_name))
	AudioServer.set_bus_mute(i, v <= 0.001)
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 0.001)))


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
