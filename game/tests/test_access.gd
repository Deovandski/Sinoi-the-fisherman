extends SceneTree
## Accessibility (issue #610): the settings are kept on the device; Game
## speed slows the box; Generous timing widens only the listed windows;
## Left-handed moves the control strips; Larger text sizes up; High contrast
## has the colour that counts; captions name the sounds.
##   godot --headless --path game -s res://tests/test_access.gd

var _failures := 0


func _init() -> void:
	_test_generous()
	_test_left_handed()
	_test_text()
	_test_captions()
	_test_contrast_match()
	_test_saved()
	AccessSettings.reset()
	if _failures == 0:
		print("All accessibility tests passed.")
	quit(1 if _failures > 0 else 0)


func _test_generous() -> void:
	AccessSettings.reset()
	var tap := FightCatalog.create("tap_tempo", 120.0, {}, 0.5)
	var good: float = tap.num("good", 0.0)
	AccessSettings.generous = true
	_check(is_equal_approx(tap.num("good", 0.0), good * 1.3), "generous: Tap Tempo's good window 30% wider")
	var slide := FightCatalog.create("slide_guide", 120.0, {}, 0.5)
	var r: float = slide.num("radius", 0.0)
	AccessSettings.generous = false
	_check(is_equal_approx(slide.num("radius", 0.0), r), "generous: a Ready game (Slide Guide) is left alone")


func _test_left_handed() -> void:
	AccessSettings.reset()
	var lane := FightCatalog.create("depth_lane", 120.0, {}, 0.5)
	var right_hand: Rect2 = lane.slider()
	AccessSettings.left_handed = true
	var left_hand: Rect2 = lane.slider()
	_check(right_hand.position.x < 10.0 and left_hand.end.x > 110.0, "left-handed: Depth Lane's slider moves to the right")
	var wave := FightCatalog.create("wave_ride", 120.0, {}, 0.5)
	_check(wave.box().position.x > 60.0, "left-handed: Wave Ride's boxes move to the right")
	var jig := FightCatalog.create("ice_jig", 120.0, {}, 0.5)
	_check(jig.track().position.x < 10.0, "left-handed: Ice Jig's track moves to the left")
	AccessSettings.left_handed = false


func _test_text() -> void:
	AccessSettings.reset()
	_check(AccessSettings.text_size(8) == 8, "text: as it is when off")
	AccessSettings.large_text = true
	_check(AccessSettings.text_size(7) == 8 and AccessSettings.text_size(10) == 12, "larger text: a size up")
	AccessSettings.large_text = false


func _test_captions() -> void:
	AccessSettings.reset()
	_check(AccessSettings.caption("bite") == "", "captions: none when off")
	AccessSettings.captions = true
	_check(AccessSettings.caption("bite") == "Bite!" and AccessSettings.caption("ui_tap") == "", "captions: a bite says so, a tap doesn't")
	AccessSettings.captions = false


func _test_contrast_match() -> void:
	var scale := FightCatalog.create("scale_colours", 120.0, {}, 0.5)
	_check(scale.contrast_match() == scale.COLOURS[scale.colour], "high contrast: Scale Colours' lure colour is the one that counts")
	var tap := FightCatalog.create("tap_tempo", 120.0, {}, 0.5)
	_check(tap.contrast_match() == FightMode.GREEN, "high contrast: green, by default")


func _test_saved() -> void:
	AccessSettings.reset()
	AccessSettings.game_speed = 0.8
	AccessSettings.set_flag("captions", true)
	AccessSettings.reset()
	AccessSettings.load_settings()
	_check(is_equal_approx(AccessSettings.game_speed, 0.8) and AccessSettings.captions, "the settings are kept on the device")
	AccessSettings.reset()
	AccessSettings.save()


func _check(ok: bool, label: String) -> void:
	if not ok:
		_failures += 1
		print("  FAIL ", label)
