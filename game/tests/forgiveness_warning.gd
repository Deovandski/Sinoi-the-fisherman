extends Node
## The forgiveness warning (issue #949). Run with the autoloads on:
##   godot --headless --path game res://tests/forgiveness_warning.tscn
## and look for FORGIVENESS OK.
## - switching Generous timing, Hold to play or a slower Game speed on shows
##   Deo's warning; switching one off, or the next slower speed, doesn't;
## - other settings (High contrast, Larger text) never warn.

var _failures := 0
var _was_generous := false
var _was_speed := 1.0
var _was_hold := false


func _ready() -> void:
	await get_tree().process_frame
	_was_generous = AccessSettings.generous
	_was_speed = AccessSettings.game_speed
	_was_hold = bool(PadInput.hold_to_play)
	AccessSettings.generous = false
	AccessSettings.game_speed = 1.0
	PadInput.hold_to_play = false
	var screen := Control.new()
	screen.size = Vector2(201, 426)
	add_child(screen)
	get_tree().current_scene = screen
	var sp := SettingsPanel.show_for(screen)
	sp.show_group("accessibility")
	await get_tree().process_frame
	await _flip(sp, "Generous timing", true, "Generous timing on")
	await _flip(sp, "Generous timing", false, "Generous timing off")
	await _flip(sp, "High contrast", false, "High contrast on")
	await _flip(sp, "Hold to play", true, "Hold to play on")
	await _flip(sp, "Hold to play", false, "Hold to play off")
	await _press(sp, "Game speed", true, "Game speed 100% to 90%")
	await _press(sp, "Game speed", false, "Game speed 90% to 80%")
	# Back to how this device had them.
	AccessSettings.generous = _was_generous
	AccessSettings.game_speed = _was_speed
	AccessSettings.high_contrast = false
	AccessSettings.save()
	PadInput.set_hold_to_play(_was_hold)
	print("FORGIVENESS %s (%d failures)" % ["OK" if _failures == 0 else "FAILED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _button(sp: Node, starts: String) -> Button:
	for b in sp.find_children("*", "Button", true, false):
		if (b as Button).text.begins_with(starts):
			return b
	return null


func _flip(sp: Node, title: String, warns: bool, what: String) -> void:
	var b := _button(sp, title)
	_check(b != null, "found " + title)
	if b == null:
		return
	b.button_pressed = not b.button_pressed
	await get_tree().process_frame
	_check(_closes_warning() == warns, "%s: warning %s" % [what, warns])


func _press(sp: Node, title: String, warns: bool, what: String) -> void:
	var b := _button(sp, title)
	_check(b != null, "found " + title)
	if b == null:
		return
	b.pressed.emit()
	await get_tree().process_frame
	_check(_closes_warning() == warns, "%s: warning %s" % [what, warns])


## Whether Deo's warning is up; closes it if so.
func _closes_warning() -> bool:
	var found := false
	for d in get_tree().root.find_children("*", "", true, false):
		if d is ExplainDialog and not d.is_queued_for_deletion():
			for l in d.find_children("*", "Label", true, false):
				if (l as Label).text.begins_with("Use this for accessibility"):
					found = true
			d.close()
	return found


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: ", what)
