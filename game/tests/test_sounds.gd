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
	# Issue #255: keep the song, cross-fade, scratch.
	audio.music("title")
	await create_timer(AudioScript.FADE + 0.3).timeout
	var song: String = audio.now_playing()
	var player: AudioStreamPlayer = audio._music
	audio.music("day")
	await process_frame
	_check(MusicCatalog.tagged("title").has(song) and audio.now_playing() == song and audio._music == player and player.playing, "day fishing keeps the main menu's song: every main menu track also plays there (#419) (%s)" % song)
	audio.music("sincera")
	await process_frame
	_check(audio._music != player and audio._music.playing and player.playing, "a new track cross-fades in while the old one fades out")
	await create_timer(AudioScript.FADE + 0.3).timeout
	_check(not player.playing and audio.now_playing() == "sincera" and is_equal_approx(audio._music.volume_db, AudioScript.LEVEL_DB), "then the old one stops and the new one is at full level")
	_check(is_equal_approx(db_to_linear(AudioScript._level(sin(PI / 4))) ** 2 + db_to_linear(AudioScript._level(cos(PI / 4))) ** 2, db_to_linear(AudioScript.LEVEL_DB) ** 2), "equal power: half way through, the two together are as loud as one")
	audio.scratch()
	await create_timer(0.7).timeout
	_check(audio.is_scratched() and audio._music.stream_paused, "trouble on the road scratches the music to a stop")
	var where: float = audio._music.get_playback_position()
	audio.unscratch()
	await create_timer(AudioScript.FADE + 0.3).timeout
	_check(not audio.is_scratched() and audio._music.playing and not audio._music.stream_paused and is_equal_approx(audio._music.pitch_scale, 1.0) and audio.now_playing() == "sincera", "after it, the same track fades back in where it stopped (at %.1f s)" % where)
	audio.scratch()
	audio.music("night")
	_check(not audio.is_scratched() and not audio._music.stream_paused, "a new screen's music ends a scratch at once")
	audio.stop_music()
	# Deo's soundtrack (issue #182): every track in music.json exists in
	# assets/music, every file there is in music.json, and the vibes pick
	# the right ones.
	for t in MusicCatalog.all():
		_check(audio.path_of("music", t).begins_with("res://assets/music/"), "music.json's %s is in assets/music" % t)
	for f in Sound.names("music"):
		_check(MusicCatalog.all().has(f), "assets/music/%s.ogg has a line in music.json" % f)
	var title_tracks: Array[String] = audio.tracks_for("title")
	title_tracks.sort()
	_check(title_tracks == ["blue-scales-slow", "fish-for-life", "fish-for-life-bossa-style"], "the main menu plays Blue Scales (slow) and both Fish for Life tracks (#419, #426) (%s)" % str(title_tracks))
	_check(audio.tracks_for("day").has("fish-for-life") and audio.tracks_for("day").has("fish-for-life-bossa-style"), "day fishing can play both Fish for Life tracks (#419)")
	_check(audio.tracks_for("world").has("blue-scales-slow"), "Blue Scales (slow) still plays anywhere but the main menu")
	var world: Array[String] = audio.tracks_for("world")
	_check(world.has("lifes-good") and world.has("blue-scales-slow") and not world.has("sincera") and world.size() == _expected(audio, "world"), "the world plays its own tracks and the ones for anywhere, not the night ones (%d)" % world.size())
	var night: Array[String] = audio.tracks_for("night")
	_check(night.has("sincera") and night.has("sway-do-reggae-banjo") and night.has("fishing-for-a-future") and night.size() == _expected(audio, "night"), "night fishing plays the night tracks and the ones for anywhere (%d)" % night.size())
	# No halfway alts (issue #371, undoing #342): every song starts at its beginning.
	_check(audio.tracks_for("sincera") == ["sincera"] and not night.any(func(t): return "#" in t), "every song plays whole, from its start")
	var inn: Array[String] = audio.tracks_for("inn")
	_check(inn.has("sway-do-banjo") and inn.has("sincera-too") and not inn.has("sincera"), "the inn plays the tracks Deo labelled for it, and the ones for anywhere")
	_check(Sound.has_track("world") and Sound.has_track("sincera") and not Sound.has_track("nowhere"), "has_track knows vibes and tracks, not anything else")
	_check(Sound.track_for("world", "no_such_city", "winter") == "world", "no city or season tracks: the plain vibe")
	_check(Sound.track_for("night", "", "") == "night", "no place or season: the plain vibe")
	_test_whistling_away(audio)
	_test_unused_music()
	_test_trouble(audio)
	_test_inn_and_road(audio)
	audio.stop_music()
	await process_frame
	audio.free()
	if _failures == 0:
		print("All sound tests passed.")
	quit(1 if _failures > 0 else 0)


## How many songs a vibe should play: its tracks and the ones for anywhere,
## counted from music.json.
## Issue #424: "Life's Good (Whistling Away)" plays only in day fishing.
func _test_whistling_away(audio: Node) -> void:
	_check(MusicCatalog.data().tracks["lifes-good-whistling-away"].vibes == ["day"], "Life's Good (Whistling Away) is tagged day only")
	_check(audio.tracks_for("day").has("lifes-good-whistling-away"), "day fishing can play Life's Good (Whistling Away)")
	for vibe in ["title", "world", "night", "inn"]:
		_check(not audio.tracks_for(vibe).has("lifes-good-whistling-away"), "Life's Good (Whistling Away) doesn't play in %s" % vibe)


## Issue #428: every track has a place; MusicCatalog.unused() finds one that
## doesn't (no vibes, or vibes the game never asks for).
func _test_unused_music() -> void:
	_check(MusicCatalog.unused().is_empty(), "every track in music.json plays somewhere (unused: %s)" % str(MusicCatalog.unused()))
	var saved: Dictionary = MusicCatalog.data().tracks.duplicate(true)
	MusicCatalog.data().tracks["test-a"] = {"title": "A", "vibes": []}
	MusicCatalog.data().tracks["test-b"] = {"title": "B", "vibes": ["nowhere"]}
	MusicCatalog.data().tracks["test-c"] = {"title": "C", "vibes": ["night_sanbi_summer"]}
	var found := MusicCatalog.unused()
	_check(found.has("test-a") and found.has("test-b") and not found.has("test-c"), "no vibes or a vibe never asked for is unused; a narrowed vibe counts (%s)" % str(found))
	MusicCatalog.data().tracks = saved


## Issue #434: "Dies Irie" is the trouble music, alone: Itanema's screens and
## the endings play it and nothing else, and it plays nowhere else.
func _test_trouble(audio: Node) -> void:
	_check(audio.tracks_for("trouble") == ["dies-irie"], "trouble plays Dies Irie alone, none of the 'any' tracks (%s)" % str(audio.tracks_for("trouble")))
	for vibe in ["title", "world", "day", "night", "inn"]:
		_check(not audio.tracks_for(vibe).has("dies-irie"), "Dies Irie doesn't play in %s" % vibe)
	for path in ["res://scripts/itanema.gd", "res://scripts/game_over.gd", "res://scripts/good_ending.gd", "res://scripts/shark_screen.gd"]:
		_check(FileAccess.get_file_as_string(path).contains("Sound.music(\"trouble\")"), "%s plays the trouble music" % path.get_file())


## Issue #485: the inn and the road are one group ("inn"), and Nocturnal
## Haze plays in night fishing and there.
func _test_inn_and_road(audio: Node) -> void:
	_check(not MusicCatalog.VIBES.has("road"), "there's no road group any more: the road plays the inn's")
	var journey := FileAccess.get_file_as_string("res://scripts/journey_screen.gd")
	_check(journey.contains("Sound.music_for(\"inn\"") and not journey.contains("Sound.music_for(\"road\""), "the journey between towns plays the inn's music")
	_check(FileAccess.get_file_as_string("res://scripts/inn_screen.gd").contains("Sound.music_for(\"inn\""), "the inn plays the inn's music")
	var inn: Array[String] = audio.tracks_for("inn")
	for t in ["nocturnal-haze", "sincera-too", "sway-do-banjo"]:
		_check(inn.has(t), "the inn and the road can play %s" % t)
	_check(audio.tracks_for("night").has("nocturnal-haze"), "night fishing can play Nocturnal Haze")
	for vibe in ["title", "world", "day", "trouble"]:
		_check(not audio.tracks_for(vibe).has("nocturnal-haze"), "Nocturnal Haze doesn't play in %s" % vibe)


func _expected(audio: Node, vibe: String) -> int:
	var n := 0
	for t in MusicCatalog.all():
		var vibes: Array = MusicCatalog.data().get("tracks", {}).get(t, {}).get("vibes", [])
		if vibes.has(vibe) or vibes.has("any"):
			n += 1
	return n


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		print("  FAIL ", label)
