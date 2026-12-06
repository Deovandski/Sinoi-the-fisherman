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
	audio.music("world")
	await process_frame
	# The main menu's song is Blue Scales or its halfway alt (issue #342): either way the world shares it.
	_check(AudioScript.base_of(song) == "blue-scales-slow" and audio.now_playing() == song and audio._music == player and player.playing, "the map keeps the main menu's song: the world shares it (%s)" % song)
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
	_check(title_tracks == ["blue-scales-slow", "blue-scales-slow#alt"], "the main menu plays Deo's first track, and its second half as its alt (%s)" % str(title_tracks))
	var world: Array[String] = audio.tracks_for("world")
	_check(world.has("lifes-good") and world.has("blue-scales-slow") and not world.has("sincera") and world.size() == _expected(audio, "world"), "the world plays its own tracks and the ones for anywhere, not the night ones (%d)" % world.size())
	var night: Array[String] = audio.tracks_for("night")
	_check(night.has("sincera") and night.has("sway-do-reggae-banjo") and night.has("fishing-for-a-future") and night.size() == _expected(audio, "night"), "night fishing plays the night tracks and the ones for anywhere, with their alts (%d)" % night.size())
	# Halfway alts of the long tracks (issue #342).
	_check(audio.has_alt("sincera") and not audio.has_alt("pequenos-e-grandes-peixes"), "a track over a minute has an alt; a shorter one doesn't")
	_check(night.has("sincera#alt") and not night.has("pequenos-e-grandes-peixes#alt"), "the alts play in their vibe's rotation")
	var half := floorf(audio.stream("music", "sincera").get_length() / 2.0)
	_check(audio.start_of("sincera") == 0.0 and audio.start_of("sincera#alt") == half and audio.stream("music", "sincera#alt") == audio.stream("music", "sincera"), "an alt is the same file, starting halfway (%.0f s)" % half)
	_check(audio.tracks_for("sincera") == ["sincera"], "a track asked for by name plays whole")
	var apart := true
	for k in 20:
		var list: Array[String] = audio.tracks_for("night")
		for i in range(1, list.size()):
			apart = apart and AudioScript.base_of(list[i]) != AudioScript.base_of(list[i - 1])
	_check(apart, "a track and its alt never play one after the other")
	root.add_child(audio)
	audio._track = "night"
	audio._playlist = ["sincera", "sway-do-banjo#alt"] as Array[String]
	audio._at = 0
	audio._next_track()
	await process_frame
	var banjo_half := floorf(audio.stream("music", "sway-do-banjo").get_length() / 2.0)
	_check(audio.now_playing() == "sway-do-banjo#alt" and audio._music.get_playback_position() >= banjo_half - 1.0, "the next song, an alt, starts halfway in (%.1f s)" % audio._music.get_playback_position())
	audio.stop_music()
	root.remove_child(audio)
	var inn: Array[String] = audio.tracks_for("inn")
	_check(inn.has("sway-do-banjo") and inn.has("sincera-too") and not inn.has("sincera"), "the inn plays the tracks Deo labelled for it, and the ones for anywhere")
	_check(Sound.has_track("world") and Sound.has_track("sincera") and not Sound.has_track("nowhere"), "has_track knows vibes and tracks, not anything else")
	_check(Sound.track_for("world", "no_such_city", "winter") == "world", "no city or season tracks: the plain vibe")
	_check(Sound.track_for("night", "", "") == "night", "no place or season: the plain vibe")
	audio.free()
	if _failures == 0:
		print("All sound tests passed.")
	quit(1 if _failures > 0 else 0)


## How many songs a vibe should play: its tracks and the ones for anywhere,
## counted from music.json, plus an alt for each one over a minute.
func _expected(audio: Node, vibe: String) -> int:
	var n := 0
	for t in MusicCatalog.all():
		var vibes: Array = MusicCatalog.data().get("tracks", {}).get(t, {}).get("vibes", [])
		if vibes.has(vibe) or vibes.has("any"):
			n += 1 + int(audio.has_alt(t))
	return n


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		print("  FAIL ", label)
