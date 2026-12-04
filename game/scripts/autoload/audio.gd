extends Node
## Plays the game's music and sound effects (issue #74). Autoloaded as
## "Audio", so the music keeps going across screens and fades from one track
## to the next. Scripts call it through the Sound class (scripts/audio/
## sound.gd), never by its autoload name.
##
## Sounds are found by name: game/assets/sfx/<name>.ogg (final) or
## game/assets/placeholder/sfx/<name>.ogg (tools/sound_gen.py); music the
## same way under music/. The music is Deo's (made with Suno, issue #182):
## a screen asks for a vibe ("world", "night"...) and game/data/music.json
## says which tracks play there (MusicCatalog). Several play in a random
## order, each fading into the next; a single track loops. A track's own
## file name plays just that track (Debug › Sounds). Music and sound effects each have a volume, 0 to
## 1 (the save's settings.music_volume and settings.sounds_volume; the gear
## on the home screen has the sliders, issue #91), on their own buses.

const FADE := 0.6
const VOICES := 6

var _music: AudioStreamPlayer
var _track := ""
var _voices: Array[AudioStreamPlayer] = []
var _next := 0
var _cache := {}
var _fade: Tween
var _playlist: Array[String] = []
var _at := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_music = AudioStreamPlayer.new()
	_music.volume_db = -8.0
	_music.bus = Sound.bus(Sound.MUSIC_BUS)
	add_child(_music)
	_music.finished.connect(_next_track)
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
	out.shuffle()
	return out


## Plays a name's music: its one track on a loop, or its tracks one after
## another. The same name keeps playing.
func music(name: String) -> void:
	if name == _track and (_music.playing or not music_on()):
		return
	_track = name
	if not music_on():
		_music.stop()
		return
	_playlist = tracks_for(name)
	if _playlist.is_empty():
		return
	_at = 0
	var s := _stream_at(_at)
	if s == null:
		return
	_stop_fade()
	if _music.playing:
		_fade = create_tween()
		_fade.tween_property(_music, "volume_db", -40.0, FADE)
		_fade.tween_callback(func(): _start(s))
	else:
		_start(s)


## The playlist's track at `i`: looping when it's the only one.
func _stream_at(i: int) -> AudioStream:
	var s := stream("music", _playlist[i])
	if s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = _playlist.size() == 1
	return s


## One track of several ended: on to the next (a new shuffle each round,
## never the same track twice in a row).
func _next_track() -> void:
	if _playlist.size() < 2 or _track == "" or not music_on():
		return
	_at += 1
	if _at >= _playlist.size():
		var last := _playlist[-1]
		_playlist.shuffle()
		if _playlist[0] == last:
			_playlist.reverse()
		_at = 0
	var s := _stream_at(_at)
	if s != null:
		_start(s)


func _start(s: AudioStream) -> void:
	_music.stream = s
	_music.volume_db = -30.0
	_music.play()
	_fade = create_tween()
	_fade.tween_property(_music, "volume_db", -8.0, FADE)


func stop_music() -> void:
	_track = ""
	_stop_fade()
	_music.stop()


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
		_stop_fade()
		_music.stop()
	elif _track != "" and not _music.playing:
		var t := _track
		_track = ""
		music(t)
