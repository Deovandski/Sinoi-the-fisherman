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


## After the Music or Sound switch changes in the save.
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
