class_name PlayGames
extends RefCounted
## The bridge to Google Play Games achievements (issue #136), for later.
## Today it does nothing: no Play Games plugin is in the project and no
## achievement has a 'play_games_id' yet. When both are there, the game's
## unlocks and progress go to Google Play with no other change:
## 1. create each achievement in Google Play Console (same name and text,
##    incremental with the same number of steps when its goal is over 1);
## 2. paste the ID Play gives it into 'play_games_id' in data/achievements.json;
## 3. add a Play Games Services plugin for Godot 4 to the Android export; it
##    registers an engine singleton, named in SINGLETONS below.
## Unlocking also happens in the game itself either way, so nothing is lost
## when Play isn't there (the web build, a phone without Play).

## Engine singletons that Godot 4 Play Games plugins register.
const SINGLETONS := ["GodotPlayGameServices", "GodotPlayGamesServices", "PlayGamesServices"]


static func _plugin() -> Object:
	for name in SINGLETONS:
		if Engine.has_singleton(name):
			return Engine.get_singleton(name)
	return null


## True once the plugin is in and signed in (nothing to do otherwise).
static func available() -> bool:
	return _plugin() != null


## Tells Google Play about one unlock, or progress on an incremental one.
static func report(save: Dictionary, id: String) -> void:
	var plugin := _plugin()
	var a := Achievements.entry(id)
	var play_id := str(a.get("play_games_id", ""))
	if plugin == null or play_id == "":
		return
	if Achievements.incremental(a) and plugin.has_method("set_achievement_steps"):
		plugin.call("set_achievement_steps", play_id, Achievements.progress(save, a))
	elif plugin.has_method("unlock_achievement"):
		plugin.call("unlock_achievement", play_id)
