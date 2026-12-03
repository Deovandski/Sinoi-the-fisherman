extends Node
## Plays the game's music and sound effects (issue #74). Autoloaded as
## "Audio", so the music keeps going across screens and fades from one track
## to the next. Scripts call it through the Sound class (scripts/audio/
## sound.gd), never by its autoload name.
##
## Sounds are found by name: game/assets/sfx/<name>.ogg (final) or
## game/assets/placeholder/sfx/<name>.ogg (tools/sound_gen.py); music the
## same way under music/. Music and Sound can each be switched off (the
## save's settings.music and settings.sounds; Debug has the switches).

const FADE := 0.6
const VOICES := 6

var _music: AudioStreamPlayer
var _track := ""
var _voices: Array[AudioStreamPlayer] = []
var _next := 0
var _cache := {}
var _fade: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_music = AudioStreamPlayer.new()
	_music.volume_db = -8.0
	add_child(_music)
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		p.volume_db = -4.0
		add_child(p)
		_voices.append(p)


func _settings() -> Dictionary:
	var save := get_node_or_null("/root/SaveManager")
	return save.data.get("settings", {}) if save != null else {}


func music_on() -> bool:
	return bool(_settings().get("music", true))


func sounds_on() -> bool:
	return bool(_settings().get("sounds", true))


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
			(s as AudioStreamOggVorbis).loop = true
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


## Plays a music track (looping); the same track keeps playing.
func music(name: String) -> void:
	if name == _track and (_music.playing or not music_on()):
		return
	_track = name
	if not music_on():
		_music.stop()
		return
	var s := stream("music", name)
	if s == null:
		return
	if _fade != null:
		_fade.kill()
	if _music.playing:
		_fade = create_tween()
		_fade.tween_property(_music, "volume_db", -40.0, FADE)
		_fade.tween_callback(func(): _start(s))
	else:
		_start(s)


func _start(s: AudioStream) -> void:
	_music.stream = s
	_music.volume_db = -30.0
	_music.play()
	_fade = create_tween()
	_fade.tween_property(_music, "volume_db", -8.0, FADE)


func stop_music() -> void:
	_track = ""
	_music.stop()


func current_track() -> String:
	return _track


## Switches (saved in settings by the caller).
func refresh() -> void:
	if not music_on():
		_music.stop()
	elif _track != "" and not _music.playing:
		var t := _track
		_track = ""
		music(t)
