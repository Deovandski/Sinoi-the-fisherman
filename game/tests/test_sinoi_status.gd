extends SceneTree
## Sinoi's status (issues #476, #640): it shows only when something is bad,
## its frame flashes in the worst chip's colour, and with Reduce flashing and
## motion on (#610) the frame stays lit.

const SaveManagerScript := preload("res://scripts/autoload/save_manager.gd")

var _failures := 0


func _init() -> void:
	_test_hidden_when_fine()
	_test_tones()
	_test_flash()
	_test_calm()
	if _failures == 0:
		print("SINOI STATUS OK")
	quit(1 if _failures > 0 else 0)


func _status(without: int, sticks := 0) -> SinoiStatus:
	var save: Dictionary = SaveManagerScript.default_data()
	save.play.steen = {"sticks": sticks, "without": without}
	var s := SinoiStatus.new()
	root.add_child(s)
	s.refresh(save, 180.0)
	return s


func _test_hidden_when_fine() -> void:
	var s := _status(0, 4)
	_check(not s.visible and s.tone == "" and not s.is_processing(), "with Steen in his pocket it stays hidden and still")
	s.free()


func _test_tones() -> void:
	var s := _status(1)
	_check(s.visible and s.tone == "orange", "a day without Steen: orange (%s)" % s.tone)
	s.free()
	s = _status(30)
	_check(s.visible and s.tone == "red", "withdrawn: red (%s)" % s.tone)
	s.free()


func _test_flash() -> void:
	AccessSettings.calm = false
	var s := _status(30)
	var style: StyleBoxFlat = s.get_theme_stylebox("panel")
	_check(s.is_processing(), "it flashes")
	_check(style.border_color == NoticeChips.TONES.red, "it starts lit, in red")
	s.step(SinoiStatus.FLASH_TIME + 0.01)
	_check(style.border_color == SinoiStatus.CALM, "then dims")
	s.step(SinoiStatus.FLASH_TIME)
	_check(style.border_color == NoticeChips.TONES.red, "then lights again")
	# The frame's width changes, the box's size doesn't.
	_check(style.get_border_width(SIDE_LEFT) + style.get_margin(SIDE_LEFT) == 3, "the same size lit or dim")
	s.free()


func _test_calm() -> void:
	AccessSettings.calm = true
	var s := _status(30)
	var style: StyleBoxFlat = s.get_theme_stylebox("panel")
	_check(not s.is_processing() and style.border_color == NoticeChips.TONES.red, "Reduce flashing: lit in red, not flashing")
	s.free()
	AccessSettings.calm = false


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		printerr("FAIL: " + what)
