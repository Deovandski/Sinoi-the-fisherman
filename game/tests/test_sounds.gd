extends SceneTree
## Sound effects and music (issue #74).

const AudioScript := preload("res://scripts/autoload/audio.gd")

## Every name the game plays (grep Sound.play / Sound.music in scripts/).
const SFX := ["bite", "cast", "coin", "coins", "energy_out", "escape", "fanfare", "pack", "reel", "shock", "sleep", "snore", "spit", "splash", "throw_back", "travel", "ui_tap", "yawn"]
const MUSIC := ["title", "map", "fishing_day", "fishing_night", "market"]

var _failures := 0


func _init() -> void:
	var audio: Node = AudioScript.new()
	for name in SFX:
		_check(Sound.names("sfx").has(name) and audio.stream("sfx", name) != null, "sound effect %s exists and loads" % name)
	for name in MUSIC:
		var s: AudioStream = audio.stream("music", name)
		_check(Sound.names("music").has(name) and s != null, "track %s exists and loads" % name)
		_check(s is AudioStreamOggVorbis and (s as AudioStreamOggVorbis).loop, "track %s loops" % name)
		_check(s.get_length() > 10.0, "track %s is a real loop (%.1f s)" % [name, s.get_length()])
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
	_check(sfx > 0 and not AudioServer.is_bus_mute(sfx) and is_equal_approx(AudioServer.get_bus_volume_db(sfx), linear_to_db(0.5)), "the SFX bus at half volume")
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
	audio.free()
	if _failures == 0:
		print("All sound tests passed.")
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		print("  FAIL ", label)
