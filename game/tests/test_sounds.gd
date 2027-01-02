extends SceneTree
## Sound effects and music (issue #74).

const AudioScript := preload("res://scripts/autoload/audio.gd")

## Every name the game plays (grep Sound.play / Sound.music in scripts/).
const SFX := ["bite", "cast", "drum_low", "drum_high", "village_low", "village_high", "prayer_tide", "prayer_nets", "prayer_dance", "coin", "coins", "creak", "energy_out", "escape", "fanfare", "pack", "reel", "shock", "sleep", "snore", "spit", "splash", "throw_back", "travel", "ui_tap", "yawn"]
const MUSIC := ["title", "world:day", "world:night", "day", "night", "hash_waters:day", "hash_waters:night", "big_fight:day", "big_fight:night", "inn:day", "inn:night", "trouble"]   # every screen, by day and night (music.json, issue #498)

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
	_check(MusicCatalog.tagged("intro").has(song) and audio.now_playing() == song and audio._music == player and player.playing, "day fishing keeps the main menu's song: every main menu track also plays there (#419) (%s)" % song)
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
	# assets/music, and every file there is in music.json.
	for t in MusicCatalog.all():
		_check(audio.path_of("music", t).begins_with("res://assets/music/"), "music.json's %s is in assets/music" % t)
	for f in Sound.names("music"):
		_check(MusicCatalog.all().has(f), "assets/music/%s.ogg has a line in music.json" % f)
	var title_tracks: Array[String] = audio.tracks_for("title")
	title_tracks.sort()
	_check(title_tracks == ["blue-scales-slow", "fish-for-life", "fish-for-life-bossa-style", "week-or-weekend"], "the main menu plays the intro songs: Blue Scales (slow), both Fish for Life and Week or Weekend (#419, #426, #498, #500) (%s)" % str(title_tracks))
	_check(audio.tracks_for("day").has("fish-for-life") and audio.tracks_for("day").has("fish-for-life-bossa-style"), "day fishing can play both Fish for Life tracks (#419)")
	var night: Array[String] = audio.tracks_for("night")
	_check(night.has("sincera") and night.has("sway-do-reggae-banjo") and not night.has("lifes-good"), "night fishing plays night songs, not day ones")
	# No halfway alts (issue #371, undoing #342): every song starts at its beginning.
	_check(audio.tracks_for("sincera") == ["sincera"] and not night.any(func(t): return "#" in t), "every song plays whole, from its start")
	_check(Sound.has_track("world:day") and Sound.has_track("sincera") and not Sound.has_track("nowhere"), "has_track knows screens and tracks, not anything else")
	_check(Sound.track_for("world", true) == "world:night" and Sound.track_for("world", false) == "world:day" and Sound.track_for("night") == "night", "the map follows the time of day; fishing names its own")
	await _test_hush(audio)
	_test_prayer_songs(audio)
	_test_new_songs()
	_test_fast_screens()
	_test_tags_complete()
	await _test_keep_the_vibe(audio)
	_test_prefer()
	_test_unused_music()
	_test_trouble(audio)
	_test_inn_and_road(audio)
	_test_sources()
	audio.stop_music()
	await process_frame
	audio.free()
	if _failures == 0:
		print("All sound tests passed.")
	quit(1 if _failures > 0 else 0)


## Every sound effect says where it came from (Deovandski, 2026-12-31, when
## Vraki Atlas began to share them), and the list names none that's gone.
func _test_sources() -> void:
	var listed: Array[String] = []
	for line in FileAccess.get_file_as_string("res://assets/placeholder/sfx/README.md").split("\n"):
		if line.begins_with("| `"):
			listed.append(line.get_slice("`", 1))
	var made: Array[String] = Sound.names("sfx")
	for name: String in Blip.build_all():
		made.append(name)
	for name in made:
		_check(listed.count(name) == 1, "%s is once in the list of where sounds came from (sfx/README.md)" % name)
	for name in listed:
		_check(made.has(name), "the list's %s is a sound the game has" % name)


## A game with a beat of its own (issue #1073): the song fades out and waits,
## or another plays under the game, and it carries on where it was.
func _test_hush(audio: Node) -> void:
	audio.music("sincera")
	await create_timer(AudioScript.FADE + 0.3).timeout
	audio.hush()
	await create_timer(0.3).timeout
	_check(audio.is_hushed() and audio._music.volume_db < AudioScript.LEVEL_DB and not audio._music.stream_paused, "hushed, the song fades out")
	await create_timer(AudioScript.FADE).timeout
	_check(audio._music.stream_paused, "then waits, silent")
	audio.refresh()
	_check(audio.is_hushed() and audio._music.stream_paused, "moving the volume meanwhile doesn't bring it back")
	audio.unhush()
	await create_timer(AudioScript.FADE + 0.3).timeout
	_check(audio._music.playing and is_equal_approx(audio._music.volume_db, AudioScript.LEVEL_DB) and audio.now_playing() == "sincera", "after the game the same song is back at its level")
	audio.hush("nocturnal-haze")
	await process_frame
	_check(audio._under.playing and audio._under.volume_db < AudioScript.LEVEL_DB, "a game's own track plays under it, quieter")
	audio.music("night")
	_check(not audio.is_hushed(), "the next screen's music ends it")
	await create_timer(AudioScript.FADE + 0.3).timeout
	_check(not audio._under.playing and audio._music.playing, "the game's own track fades out")
	audio.scratch()
	audio.hush()
	audio.unhush()
	_check(audio.is_scratched(), "on the road, a game doesn't end the trouble's silence")
	audio.stop_music()


## The Safe Fishing Prayer's own melodies (issue #1062; Deovandski: "those will
## only be used for that. Equally random chance of being used").
func _test_prayer_songs(audio: Node) -> void:
	var two := ["true-sanbi-king-im-here", "true-sanbi-king-im-here-too"]
	_check(MusicCatalog.tagged("prayer") == two and MusicCatalog.tracks("prayer") == two, "the prayer has Deo's two melodies")
	for k in MusicCatalog.screen_keys():
		if k != "prayer":
			_check(not two.any(func(t): return MusicCatalog.fits(t, k)), "no prayer melody plays in %s" % k)
	_check(two.all(func(t): return not Jukebox.songs().has(t)), "nor can the home screen pick one")
	_check(str(LandGames.entry(Prayer.game()).get("music", "")) == "prayer", "the prayer asks for them")
	var rng := RandomNumberGenerator.new()
	rng.seed = 1062
	var first := 0
	for i in 1000:
		first += int(MusicCatalog.shuffled(MusicCatalog.tracks("prayer"), "prayer", rng)[0] == two[0])
	_check(first > 440 and first < 560, "each has an even chance (%d of 1000)" % first)
	var drawn := {}
	for i in 40:
		audio.hush("prayer")
		for t in two:
			if audio._under.stream == audio.stream("music", t):
				drawn[t] = true
		_check(audio._under.playing and audio._under.stream.loop, "one plays under the prayer, on a loop")
		audio.unhush()
	_check(drawn.size() == 2, "and it's drawn afresh each time")
	audio.stop_music()


## Issue #498: Deo's three new songs and his tags for them.
func _test_new_songs() -> void:
	for t in ["sway-do-banjo-fast", "bossa-do-banjo"]:
		_check(MusicCatalog.tags_of(t) == ["fast", "instrumental", "day"], "%s is fast, instrumental, day (%s)" % [t, str(MusicCatalog.tags_of(t))])
		_check(MusicCatalog.tracks("day").has(t) and not MusicCatalog.tracks("night").has(t), "%s plays by day" % t)
	_check(MusicCatalog.title_of("sway-do-banjo-fast") == "Sway do Banjo (Fast)" and MusicCatalog.title_of("sway-do-banjo") == "Sway do Banjo", "the fast Sway do Banjo has its own name (Deo, #503)")
	_check(MusicCatalog.tracks("night").has("sway-do-banjo") and not MusicCatalog.tracks("night").has("sway-do-banjo-fast"), "the first Sway do Banjo stays chill at night; the fast one plays by day")
	_check(MusicCatalog.tags_of("half-time-shadow") == ["fast", "instrumental", "night"], "Half-Time Shadow is fast, instrumental, night")
	_check(MusicCatalog.tracks("night").has("half-time-shadow") and MusicCatalog.tracks("world:night").has("half-time-shadow"), "Half-Time Shadow plays at night")
	_check(MusicCatalog.tags_of("dies-irie") == ["intense", "dark", "instrumental", "day", "night"], "Dies Irie is instrumental, intense, dark, day and night (Deo)")
	# Deo's corrections to Claude's guesses.
	for t in ["blue-scales-slow", "fishing-for-a-future", "lifes-good", "lifes-good-too", "lifes-good-whistling-away"]:
		_check(MusicCatalog.tags_of(t).has("voiced"), "%s is voiced (Deo)" % t)
	for t in ["sincera", "sincera-too", "nocturnal-haze"]:
		_check(MusicCatalog.tags_of(t).has("instrumental"), "%s is instrumental (Deo)" % t)


## Deovandski, 2026-12-11: "Regions high on hash fish, or with challenge fish
## when the user enter the fight screen, or the user will fight a legendary
## fish requires the \"fast\" tag". He picked Hash and bounty fish as the
## challenge fish, and Hash bands 1 and 2 as the high ones.
func _test_fast_screens() -> void:
	for k in ["hash_waters:day", "hash_waters:night", "big_fight:day", "big_fight:night"]:
		var list := MusicCatalog.tracks(k)
		_check(not list.is_empty() and list.all(func(t): return MusicCatalog.tags_of(t).has("fast")), "%s plays only fast songs (%s)" % [k, str(list)])
	_check(MusicCatalog.tracks("big_fight:night") == ["half-time-shadow"], "a big fight at night plays Half-Time Shadow")
	var TripScreen := load("res://scripts/trip_screen.gd")
	_check(TripScreen.music_screen({"place": "Flatland", "kind": "lake"}, false) == "hash_waters", "Lukewarm Lake (Hash band 2) plays the Hash waters' music")
	_check(TripScreen.music_screen({"place": "Fuhrair", "kind": "lake"}, true) == "hash_waters", "and its north end (band 2, #904) too, at night")
	var calm: String = TripScreen.music_screen({"place": "Sanbi", "kind": "shore"}, false)
	_check(Waters.band("Sanbi", "shore") > 2 and calm == "day", "a calmer water plays the day's music (band %d)" % Waters.band("Sanbi", "shore"))
	_check(TripScreen.big_fight({"id": "hash_karkoi"}), "a Hash fish is a big fight")
	_check(TripScreen.big_fight({"id": "karkoi", "legend_scale": 1.7}), "a legend is a big fight")
	_check(not TripScreen.big_fight({"id": "karkoi"}) and not TripScreen.big_fight({"id": "hash_karkoi", "junk": true}), "a plain fish or junk isn't")
	for b in Loans.bounties({"play": {"day": 3}}, "Sanbi"):
		_check(TripScreen.big_fight({"id": str(b.fish)}), "a Forway bounty fish (%s) is a big fight" % b.fish)
	_check(MusicCatalog.tags_of("week-or-weekend-feeling-high") == ["chill", "voiced", "day"], "Week or Weekend Feeling High is chill, voiced, day (Deo)")
	_check(MusicCatalog.tags_of("week-or-weekend") == ["intro", "chill", "voiced", "day"], "Week or Weekend is intro, chill, voiced, day (Deo, #500)")


## Every track's tags are known ones; every track is voiced or instrumental
## (not both), and fits the day, the night or both.
func _test_tags_complete() -> void:
	var known := MusicCatalog.all_tags()
	for t in MusicCatalog.all():
		var own: Array = MusicCatalog.data().tracks[t].get("tags", [])
		_check(own.all(func(tag): return known.has(tag)), "%s's tags are all in music.json's tags (%s)" % [t, str(own)])
		if own.has("prayer"):   # only the prayer plays it, by day or night
			continue
		_check(own.has("voiced") != own.has("instrumental"), "%s is voiced or instrumental" % t)
		_check(own.has("day") or own.has("night"), "%s fits the day, the night or both" % t)
		_check(not (own.has("chill") and own.has("fast")), "%s isn't both chill and fast" % t)


## The vibe only changes when it has to (Deo: "let songs play through
## different screens if the vibe match"): a song that fits the next screen
## keeps playing; one that doesn't fades out.
func _test_keep_the_vibe(audio: Node) -> void:
	audio.music("sway-do-banjo-fast")   # a day song, instrumental: fits the map by day and day fishing
	await process_frame
	var player: AudioStreamPlayer = audio._music
	audio.music("world:day")
	await process_frame
	_check(audio.now_playing() == "sway-do-banjo-fast" and audio._music == player, "the map by day keeps a day song going")
	audio.music("day")
	await process_frame
	_check(audio.now_playing() == "sway-do-banjo-fast" and audio._music == player, "and so does day fishing after it")
	audio.music("world:night")
	await process_frame
	_check(audio.now_playing() != "sway-do-banjo-fast" and MusicCatalog.tags_of(audio.now_playing()).has("night"), "at night the map changes it for a night song")
	audio.music("trouble")
	await process_frame
	_check(audio.now_playing() == "dies-irie", "Itanema's trouble changes it for Dies Irie")
	audio.stop_music()


## A screen's preferred tags come first more often: day fishing prefers chill
## and voiced, the map instrumental.
func _test_prefer() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 498
	var firsts := {}
	var day := MusicCatalog.tracks("day")
	for i in 600:
		var first: String = MusicCatalog.shuffled(day, "day", rng)[0]
		firsts[first] = int(firsts.get(first, 0)) + 1
	var voiced := 0
	for t in firsts:
		if MusicCatalog.tags_of(t).has("voiced"):
			voiced += int(firsts[t])
	_check(voiced > 400, "day fishing starts with a chill voiced song most of the time (%d of 600)" % voiced)
	_check(MusicCatalog.weight("sway-do-banjo-fast", "world:day") > MusicCatalog.weight("lifes-good-too", "world:day"), "the map prefers an instrumental to a voiced song")
	_check(MusicCatalog.tracks("world:day").has("lifes-good-too"), "but still plays voiced ones")
	_check(MusicCatalog.shuffled(day, "day", rng).size() == day.size(), "a shuffle keeps every song")


## Issue #428: every track has a place; MusicCatalog.unused() finds one whose
## tags fit no screen.
func _test_unused_music() -> void:
	_check(MusicCatalog.unused().is_empty(), "every track in music.json plays somewhere (unused: %s)" % str(MusicCatalog.unused()))
	var saved: Dictionary = MusicCatalog.data().tracks.duplicate(true)
	MusicCatalog.data().tracks["test-a"] = {"title": "A", "tags": []}
	MusicCatalog.data().tracks["test-b"] = {"title": "B", "tags": ["fast", "instrumental"]}
	MusicCatalog.data().tracks["test-c"] = {"title": "C", "tags": ["intense", "day"]}
	MusicCatalog.data().tracks["test-d"] = {"title": "D", "tags": ["intro", "voiced"]}
	var found := MusicCatalog.unused()
	_check(found.has("test-a") and found.has("test-b") and found.has("test-c") and not found.has("test-d"), "no time of day, or only an asked-for tag without its pair, is unused; intro plays on the main menu (%s)" % str(found))
	MusicCatalog.data().tracks = saved


## Issue #434: "Dies Irie" is the trouble music, alone: Itanema's screens and
## the endings play it and nothing else, and it plays nowhere else.
func _test_trouble(audio: Node) -> void:
	_check(audio.tracks_for("trouble") == ["dies-irie"], "trouble needs intense and dark: Dies Irie alone (%s)" % str(audio.tracks_for("trouble")))
	for k in MusicCatalog.screen_keys():
		if k != "trouble":
			_check(not audio.tracks_for(k).has("dies-irie"), "Dies Irie doesn't play in %s: intense and dark play only when asked" % k)
	for path in ["res://scripts/itanema.gd", "res://scripts/game_over.gd", "res://scripts/good_ending.gd", "res://scripts/ui/shark_menu.gd"]:
		_check(FileAccess.get_file_as_string(path).contains("Sound.music(\"trouble\")"), "%s plays the trouble music" % path.get_file())


## Issue #485: the inn and the road are one screen ("inn"), and it follows
## the time of day (issue #498).
func _test_inn_and_road(audio: Node) -> void:
	_check(not MusicCatalog.SCREENS.has("road"), "there's no road screen: the road plays the inn's")
	var journey := FileAccess.get_file_as_string("res://scripts/journey_screen.gd")
	_check(journey.contains("Sound.music_for(\"inn\"") and not journey.contains("Sound.music_for(\"road\""), "the journey between towns plays the inn's music")
	_check(FileAccess.get_file_as_string("res://scripts/ui/sleep_menu.gd").contains("Sound.music_for(\"inn\""), "the inn plays the inn's music")
	var inn: Array[String] = audio.tracks_for("inn:night")
	for t in ["nocturnal-haze", "sincera-too", "sway-do-banjo"]:
		_check(inn.has(t), "the inn and the road at night can play %s" % t)
	_check(audio.tracks_for("night").has("nocturnal-haze"), "night fishing can play Nocturnal Haze")
	for k in ["title", "world:day", "day", "trouble"]:
		_check(not audio.tracks_for(k).has("nocturnal-haze"), "Nocturnal Haze doesn't play in %s" % k)


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		print("  FAIL ", label)
