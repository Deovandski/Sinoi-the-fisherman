extends Node
## Plays the game's music and sound effects (issue #74). Autoloaded as
## "Audio", so the music keeps going across screens and fades from one track
## to the next. Scripts call it through the Sound class (scripts/audio/
## sound.gd), never by its autoload name.
##
## Sounds are found by name: game/assets/sfx/<name>.ogg (final) or
## game/assets/placeholder/sfx/<name>.ogg (tools/sound_gen.py); music the
## same way under music/. The music is Deo's (made with Suno, issue #182):
## a screen asks for its music ("world:night", "day"...) and the tags in
## game/data/music.json say which tracks fit (MusicCatalog, issue #498).
## Several play in a random order, the screen's preferred tags more often,
## each fading into the next; a single track loops. A track's own
## file name plays just that track (Debug › Sounds). Music and sound effects each have a volume, 0 to
## 1 (the save's settings.music_volume and settings.sounds_volume; the gear
## on the home screen has the sliders, issue #91), on their own buses.
##
## Issue #255 (Deovandski, 2026-12-04):
## - A screen whose vibe shares the track that's playing keeps it going
##   (the map, a trip and the market share the tracks for anywhere).
## - A new track cross-fades in over FADE seconds with an equal-power curve:
##   two players, one fading out while the other fades in, with no dip.
## - Trouble on the road scratches the music to a stop (scratch(): a record
##   scratch, the track slows and fades out and waits); unscratch() fades it
##   back in where it stopped.

const FADE := 1.5
const VOICES := 6
const LEVEL_DB := -8.0
const SILENT_DB := -60.0

var _music: AudioStreamPlayer   # the player that's playing (or last played)
var _other: AudioStreamPlayer   # the one that fades out, or waits for the next track
var _under: AudioStreamPlayer   # a game's own track under it (hush())
var _under_fade: Tween
var _hushed := false
var _scratched := false
var _track := ""
var _voices: Array[AudioStreamPlayer] = []
var _next := 0
var _cache := {}
var _fade: Tween
var _playlist: Array[String] = []
var _at := 0


func _on_finished(player: AudioStreamPlayer) -> void:
	if player == _music:
		_next_track()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 2:
		var m := AudioStreamPlayer.new()
		m.volume_db = LEVEL_DB
		m.bus = Sound.bus(Sound.MUSIC_BUS)
		add_child(m)
		m.finished.connect(_on_finished.bind(m))
		if i == 0:
			_music = m
		else:
			_other = m
	_under = AudioStreamPlayer.new()
	_under.bus = Sound.bus(Sound.MUSIC_BUS)
	add_child(_under)
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		p.volume_db = -4.0
		p.bus = Sound.bus(Sound.SFX_BUS)
		add_child(p)
		_voices.append(p)
	_apply_volumes()


func _settings() -> Dictionary:
	var save := get_node_or_null("/root/SaveManager")
	return save.data.get("settings", {}) if save != null else {}


func music_on() -> bool:
	return Sound.volume(_settings(), "music_volume") > 0.0


func sounds_on() -> bool:
	return Sound.volume(_settings(), "sounds_volume") > 0.0


func _apply_volumes() -> void:
	Sound.set_bus_volume(Sound.MUSIC_BUS, Sound.volume(_settings(), "music_volume"))
	Sound.set_bus_volume(Sound.SFX_BUS, Sound.volume(_settings(), "sounds_volume"))


## The file for a sound or track, or "" if there's none.
func path_of(kind: String, name: String) -> String:
	for folder in ["res://assets/%s/" % kind, "res://assets/placeholder/%s/" % kind]:
		for ext in [".ogg", ".wav"]:
			if ResourceLoader.exists(folder + name + ext):
				return folder + name + ext
	return ""


func stream(kind: String, name: String) -> AudioStream:
	var key := kind + "/" + name
	if not _cache.has(key):
		var path := path_of(kind, name)
		var s: AudioStream = load(path) if path != "" else null
		if kind == "music" and s is AudioStreamOggVorbis:
			(s as AudioStreamOggVorbis).loop = true   # music() turns it off in a playlist
		_cache[key] = s
	return _cache[key]


func play(name: String) -> void:
	_caption(name)
	if not sounds_on():
		return
	var s := stream("sfx", name)
	if s == null:
		return
	var p := _voices[_next]
	_next = (_next + 1) % _voices.size()
	p.stream = s
	p.play()


## The tracks for a name: the file named exactly so, or else a vibe's
## tracks from music.json, shuffled (issue #182).
func tracks_for(name: String) -> Array[String]:
	var out: Array[String] = []
	if path_of("music", name) != "":
		out.append(name)
		return out
	for t in MusicCatalog.tracks(name):
		if path_of("music", t) != "":
			out.append(t)
	return MusicCatalog.shuffled(out, name)


## Plays a name's music: its one track on a loop, or its tracks one after
## another. The same name keeps playing, and so does the track playing when
## it fits the new screen's tags (issues #255, #498: the vibe only changes
## when it has to).
func music(name: String) -> void:
	unhush()   # a new screen: the game that hushed it is over
	if _scratched:
		_unscratch_now()
	if name == _track and (_music.playing or not music_on()):
		return
	_track = name
	if not music_on():
		_stop_players()
		return
	var list := tracks_for(name)
	if list.is_empty():
		return
	var now := now_playing()
	if _music.playing and now != "" and list.has(now):
		list.erase(now)
		list.push_front(now)
		_playlist = list
		_at = 0
		_stream_at(_at)   # loops only if it's now the one track
		return
	_playlist = list
	_at = 0
	var s := _stream_at(_at)
	if s != null:
		_cross_to(s)
		_collect(_playlist[_at])


## The playlist's track at `i`: looping when it's the only one.
func _stream_at(i: int) -> AudioStream:
	var s := stream("music", _playlist[i])
	if s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = _playlist.size() == 1
	return s


## One track of several ends (or is about to: _process starts the next
## FADE seconds before the end): on to the next, a new shuffle each round,
## never the same track twice in a row.
func _next_track() -> void:
	if _playlist.size() < 2 or _track == "" or not music_on() or _scratched or _hushed:
		return
	_at += 1
	if _at >= _playlist.size():
		var last := _playlist[-1]
		_playlist = MusicCatalog.shuffled(_playlist, _track)
		if _playlist[0] == last:
			_playlist.push_back(_playlist.pop_front())
		_at = 0
	var s := _stream_at(_at)
	if s != null:
		_cross_to(s)
		_collect(_playlist[_at])


## A song starts: the song collection notes it (issue #953), and the save is
## written the first time so it's kept. Not in Dev Mode or a Debug › Story
## preview, which leave the save as it was.
func _collect(track: String) -> void:
	if StoryPreview.active:   # Debug › Story leaves the save as it was (#322)
		return
	var scene := get_tree().current_scene
	if scene != null and scene.scene_file_path.ends_with("debug.tscn"):   # Dev Mode isn't play, as with achievements (#731)
		return
	var sm := get_node_or_null("/root/SaveManager")
	if sm != null and Jukebox.collect(sm.data, track):
		sm.save_local()


func _process(_delta: float) -> void:
	if _playlist.size() < 2 or _scratched or _hushed or _fade != null or not _music.playing or _music.stream == null:
		return
	if _music.stream.get_length() - _music.get_playback_position() <= FADE:
		_next_track()


## Cross-fades from what's playing to `s` (from `at` seconds in), equal
## power: the two volumes follow cos and sin, so the sum stays level.
func _cross_to(s: AudioStream, at := 0.0) -> void:
	_stop_fade()
	var old := _music
	_music = _other
	_other = old
	_music.stream = s
	_music.pitch_scale = 1.0
	_music.stream_paused = false
	_music.volume_db = SILENT_DB
	_music.play(at)
	var fading_out := _other.playing
	var step := func(x: float) -> void:
		_music.volume_db = _level(sin(x * PI / 2.0))
		if fading_out:
			_other.volume_db = _level(cos(x * PI / 2.0))
	_fade = create_tween()
	_fade.tween_method(step, 0.0, 1.0, FADE)
	_fade.tween_callback(_end_cross)


func _end_cross() -> void:
	_other.stop()
	_fade = null


## A share (0..1) of the music's level, in dB.
static func _level(share: float) -> float:
	return maxf(LEVEL_DB + linear_to_db(maxf(share, 0.0001)), SILENT_DB)


## Trouble on the road (issue #255; Deovandski: "have the sound effect of
## music scratch to a halt and fade out"): a record scratch, and the track
## slows and fades to a stop, waiting where it was.
func scratch() -> void:
	play("scratch")
	if _scratched or not _music.playing:
		return
	_scratched = true
	_stop_fade()
	_other.stop()
	_fade = create_tween().set_parallel()
	_fade.tween_property(_music, "pitch_scale", 0.35, 0.45)
	_fade.tween_property(_music, "volume_db", SILENT_DB, 0.45)
	_fade.chain().tween_callback(_pause_scratched)


func _pause_scratched() -> void:
	_music.stream_paused = true
	_fade = null


## "When the event is done, fade in and continue": the track picks up where
## it stopped and fades back in.
func unscratch() -> void:
	if not _scratched:
		return
	_scratched = false
	_stop_fade()
	_music.pitch_scale = 1.0
	_music.stream_paused = false
	_fade = create_tween()
	_fade.tween_method(_fade_in_step, 0.0, 1.0, FADE)
	_fade.tween_callback(func() -> void: _fade = null)


func _fade_in_step(x: float) -> void:
	_music.volume_db = _level(sin(x * PI / 2.0))


## A new screen's music while scratched: back to normal at once.
func _unscratch_now() -> void:
	_scratched = false
	_stop_fade()
	_music.pitch_scale = 1.0
	_music.stream_paused = false
	_music.volume_db = LEVEL_DB


## The music makes room for a game with a beat of its own (issue #1073): the
## song fades out and waits where it is. With a `track` (its name, or a screen
## of music.json that several fit, such as "prayer": one drawn each time), that
## one plays under the game instead, looping, at `share` of the music's level.
func hush(track := "", share := 0.5) -> void:
	if _hushed:
		return
	_hushed = true
	_stop_under()
	var list: Array[String] = []
	if track != "" and music_on():
		list = tracks_for(track)
	var s := stream("music", list[0]) if not list.is_empty() else null
	if s != null:
		if s is AudioStreamOggVorbis:
			(s as AudioStreamOggVorbis).loop = true
		_under.stream = s
		_under.volume_db = _level(share)
		_under.play()
		_collect(list[0])
	if _scratched or not _music.playing:
		return   # trouble on the road stopped it already
	_stop_fade()
	_other.stop()
	_fade = create_tween()
	_fade.tween_method(func(x: float) -> void: _music.volume_db = _level(cos(x * PI / 2.0)), 0.0, 1.0, FADE)
	_fade.tween_callback(func() -> void:
		_music.stream_paused = true
		_fade = null)


## The track under a game, stopped at once.
func _stop_under() -> void:
	if _under_fade != null:
		_under_fade.kill()
		_under_fade = null
	_under.stop()
	_under.stream = null


## The game is over: the song fades back in where it stopped, and the track
## under the game fades out.
func unhush() -> void:
	if not _hushed:
		return
	_hushed = false
	if _under.playing:
		_under_fade = create_tween()
		_under_fade.tween_property(_under, "volume_db", SILENT_DB, FADE)
		_under_fade.tween_callback(_stop_under)
	else:
		_stop_under()
	if _scratched or _track == "":
		return
	_stop_fade()
	_music.stream_paused = false
	if not _music.playing:   # the music was off, or turned off meanwhile
		var t := _track
		_track = ""
		music(t)
		return
	_fade = create_tween()
	_fade.tween_method(_fade_in_step, 0.0, 1.0, FADE)
	_fade.tween_callback(func() -> void: _fade = null)


func is_hushed() -> bool:
	return _hushed


func is_scratched() -> bool:
	return _scratched


func stop_music() -> void:
	_track = ""
	_stop_players()


func _stop_players() -> void:
	_scratched = false
	_under.stop()
	_stop_fade()
	for m in [_music, _other]:
		m.stop()
		m.pitch_scale = 1.0
		m.stream_paused = false
		m.volume_db = LEVEL_DB


## A cross-fade still running would start its next track after the music
## was stopped (the game over and Itanema screens): end it first.
func _stop_fade() -> void:
	if _fade != null:
		_fade.kill()
		_fade = null


## The name playing (as asked for: "map", not one of its tracks).
func current_track() -> String:
	return _track


## The file playing now (for Debug › Sounds), or "".
func now_playing() -> String:
	return _playlist[_at] if _track != "" and _at < _playlist.size() else ""


## After a volume changes (saved in settings by the caller).
func refresh() -> void:
	_apply_volumes()
	if not music_on():
		_stop_players()
	elif _track != "" and not _music.playing and not _hushed:
		var t := _track
		_track = ""
		music(t)
	if music_on() and _hushed and _under.stream != null and not _under.playing:
		_under.play()   # the music was turned off and on again during the game


## Sound cues on screen (#610): the sound's words, even with the sound off.
func _caption(name: String) -> void:
	var access := get_node_or_null("/root/Access")
	if access != null:
		access.caption(name)
