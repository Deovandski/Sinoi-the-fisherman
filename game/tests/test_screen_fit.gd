extends SceneTree
## The game fills the screen at a whole-number scale (issue #90).

var _failures := 0


func _init() -> void:
	_check(ScreenFit.content_size(Vector2i(360, 640)) == Vector2i(180, 320), "the desktop window: exactly 180 x 320 at 2x")
	_check(ScreenFit.content_size(Vector2i(1080, 2400)) == Vector2i(180, 400), "1080 wide: 6x, taller view")
	var pixel := Vector2i(1008, 2131)   # Pixel 8 Pro, default resolution, under the status bar
	var size := ScreenFit.content_size(pixel)
	var k := ScreenFit.scale_for(pixel)
	_check(k == 5 and size == Vector2i(201, 426), "Pixel 8 Pro: 5x and a 201 x 426 view (%s)" % size)
	_check(pixel.x - size.x * k < k and pixel.y - size.y * k < k, "less than one game pixel left over")
	for win in [Vector2i(720, 1600), Vector2i(1344, 2992), Vector2i(1170, 2532), Vector2i(1440, 3120), Vector2i(800, 1280), Vector2i(412, 915)]:
		var s := ScreenFit.content_size(win)
		var f := ScreenFit.scale_for(win)
		_check(s.x >= 180 and s.y >= 320 and win.x - s.x * f < f and win.y - s.y * f < f, "%s: %s at %dx, no bars" % [win, s, f])
	_desktop()
	if _failures == 0:
		print("All screen fit tests passed.")
	quit(1 if _failures > 0 else 0)


## Desktop builds open fullscreen (issue #547); the Steam Deck's 1280 x 800
## gets a landscape view at 2x.
func _desktop() -> void:
	_check(ScreenFit.starts_fullscreen(true, true, false), "an exported desktop build opens fullscreen")
	_check(not ScreenFit.starts_fullscreen(false, true, false), "the editor and the tests keep their window")
	_check(not ScreenFit.starts_fullscreen(true, false, false), "a phone build is left as it is")
	_check(not ScreenFit.starts_fullscreen(true, true, true), "and so is the web build")
	var deck := ScreenFit.content_size(Vector2i(1280, 800))
	_check(ScreenFit.scale_for(Vector2i(1280, 800)) == 2 and deck == Vector2i(640, 400), "the Steam Deck: 2x and a 640 x 400 view (%s)" % deck)


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		print("  FAIL ", label)
