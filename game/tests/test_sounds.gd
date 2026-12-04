extends SceneTree
## Sound effects and music (issue #74).

const AudioScript := preload("res://scripts/autoload/audio.gd")

## Every name the game plays (grep Sound.play / Sound.music in scripts/).
const SFX := ["bite", "cast", "coin", "coins", "energy_out", "escape", "fanfare", "pack", "reel", "shock", "sleep", "snore", "spit", "splash", "throw_back", "travel", "ui_tap", "yawn"]
const MUSIC := ["title", "world", "day", "night", "inn"]   # the vibes (music.json)

var _failures := 0


func _init() -> void:
	var audio: Node = AudioScript.new()
	for name in SFX:
		_check(Sound.names("sfx").has(name) and audio.stream("sfx", name) != null, "sound effect %s exists and loads" % name)
	for name in MUSIC:
		var tracks: Array[String] = audio.tracks_for(name)
		_check(Sound.has_track(name) and not tracks.is_empty(), "music for %s exists" % name)
		for t in tracks:
			var s: AudioStream = audio.stream("music", t)
			_check(s is AudioStreamOggVorbis and s.get_length() > 10.0, "track %s loads and is a real track" % t)
	_check(audio.path_of("sfx", "no_such_sound") == "" and audio.stream("sfx", "no_such_sound") == null, "a missing sound is skipped, not an error")
	# Without the autoload (as here), the helpers do nothing rather than fail.
	Sound.play("coin")
	Sound.music("map")
	_check(Sound.sounds_on(), "sound is on by default")
	# The buses are in the bus layout, not added at run time: added ones
	# never reach the speakers in the web build (issue #106).
	var layout := FileAccess.get_file_as_string("res://default_bus_layout.tres")
	_check(layout.contains('&"Music"') and layout.contains('&"SFX"') and ProjectSettings.get_setting("audio/buses/default_bus_layout", "res://default_bus_layout.tres") == "res://default_bus_layout.tres", "Music and SFX are in default_bus_layout.tres")
	# Volumes (issue #91): their own buses, 0 mutes.
	_check(Sound.volume({}, "music_volume") == 1.0 and Sound.volume({"sounds_volume": 1.7}, "sounds_volume") == 1.0, "volume defaults to full and stays within 0..1")
	Sound.set_bus_volume(Sound.SFX_BUS, 0.5)
	var sfx := AudioServer.get_bus_index(Sound.SFX_BUS)
	_check(sfx > 0 and not AudioServer.is_bus_mute(sfx) and is_equal_approx(AudioServer.get_bus_volume_db(sfx), linear_to_db(0.5 * Sound.SFX_LEVEL)), "the SFX bus at half volume, under the 15% level (#184)")
	Sound.set_bus_volume(Sound.SFX_BUS, 1.0)
	_check(is_equal_approx(db_to_linear(AudioServer.get_bus_volume_db(sfx)), 0.15), "sound effects at full volume are 85% quieter than they were (#184)")
	Sound.set_bus_volume(Sound.MUSIC_BUS, 0.0)
	_check(AudioServer.is_bus_mute(AudioServer.get_bus_index(Sound.MUSIC_BUS)), "0 mutes the music bus")
	# Stopping the music mid cross-fade keeps it stopped: the fade used to
	# start its next track anyway (the game over and Itanema screens).
	root.add_child(audio)
	await process_frame
	audio.music("map")
	await process_frame
	audio.music("title")
	audio.stop_music()
	await create_timer(AudioScript.FADE + 0.4).timeout
	_check(not audio._music.playing and audio.current_track() == "", "stopping the music mid cross-fade keeps it stopped")
	# Deo's soundtrack (issue #182): every track in music.json exists in
	# assets/music, every file there is in music.json, and the vibes pick
	# the right ones.
	for t in MusicCatalog.all():
		_check(audio.path_of("music", t).begins_with("res://assets/music/"), "music.json's %s is in assets/music" % t)
	for f in Sound.names("music"):
		_check(MusicCatalog.all().has(f), "assets/music/%s.ogg has a line in music.json" % f)
	var title_tracks: Array[String] = audio.tracks_for("title")
	_check(title_tracks.size() == 1 and title_tracks[0] == "blue-scales-slow", "the main menu plays Deo's first track, alone")
	var world: Array[String] = audio.tracks_for("world")
	_check(world.size() == 3 and not world.has("sincera"), "the world plays the tracks for anywhere, not the night ones")
	var night: Array[String] = audio.tracks_for("night")
	_check(night.has("sincera") and night.has("fishing-for-a-future") and night.size() == 6, "night fishing plays the night tracks and the ones for anywhere")
	var inn: Array[String] = audio.tracks_for("inn")
	_check(inn.has("sway-do-banjo") and inn.has("sincera-too") and not inn.has("sincera"), "the inn plays the tracks Deo labelled for it, and the ones for anywhere")
	_check(Sound.has_track("world") and Sound.has_track("sincera") and not Sound.has_track("nowhere"), "has_track knows vibes and tracks, not anything else")
	_check(Sound.track_for("world", "no_such_city", "winter") == "world", "no city or season tracks: the plain vibe")
	_check(Sound.track_for("night", "", "") == "night", "no place or season: the plain vibe")
	audio.free()
	if _failures == 0:
		print("All sound tests passed.")
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		print("  FAIL ", label)
