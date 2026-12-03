extends SceneTree
## Sound effects and music (issue #74).

const AudioScript := preload("res://scripts/autoload/audio.gd")

## Every name the game plays (grep Sound.play / Sound.music in scripts/).
const SFX := ["bite", "cast", "coin", "coins", "energy_out", "escape", "fanfare", "pack", "reel", "shock", "sleep", "snore", "splash", "throw_back", "travel", "ui_tap", "yawn"]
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
	audio.free()
	if _failures == 0:
		print("All sound tests passed.")
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		print("  FAIL ", label)
