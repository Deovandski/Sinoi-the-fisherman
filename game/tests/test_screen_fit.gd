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
	_landscape()
	_desktop_build()
	if _failures == 0:
		print("All screen fit tests passed.")
	quit(1 if _failures > 0 else 0)


## Desktop builds open fullscreen (issue #547); the Steam Deck's 1280 x 800
## gets a landscape view at 3x (issue #552).
func _desktop() -> void:
	_check(ScreenFit.starts_fullscreen(true, true, false), "an exported desktop build opens fullscreen")
	_check(not ScreenFit.starts_fullscreen(false, true, false), "the editor and the tests keep their window")
	_check(not ScreenFit.starts_fullscreen(true, false, false), "a phone build is left as it is")
	_check(not ScreenFit.starts_fullscreen(true, true, true), "and so is the web build")
	var deck := ScreenFit.content_size(Vector2i(1280, 800))
	_check(ScreenFit.scale_for(Vector2i(1280, 800)) == 3 and deck == Vector2i(426, 266), "the Steam Deck: 3x and a 426 x 266 view (%s)" % deck)


## Landscape screens (issue #552; Deovandski picked "Landscape layouts at
## 3x"): at least 320 x 240, so the pixels are as big as a phone's in
## portrait and a 4K screen gets bigger ones, never a sea of tiny pixels.
func _landscape() -> void:
	for want in [[Vector2i(1280, 720), 3, Vector2i(426, 240)], [Vector2i(1920, 1080), 4, Vector2i(480, 270)],
			[Vector2i(2560, 1440), 6, Vector2i(426, 240)], [Vector2i(3840, 2160), 9, Vector2i(426, 240)],
			[Vector2i(1366, 768), 3, Vector2i(455, 256)]]:
		var win: Vector2i = want[0]
		var f := ScreenFit.scale_for(win)
		var s := ScreenFit.content_size(win)
		_check(f == want[1] and s == want[2], "%s: %dx and a %s view (%s at %dx)" % [win, want[1], want[2], s, f])
		_check(ScreenFit.landscape(Vector2(s)), "%s: a landscape view" % win)
	# A phone turned sideways keeps the portrait rules' size of pixel: the
	# landscape base is never smaller than the portrait one is wide.
	_check(ScreenFit.LANDSCAPE.y >= ScreenFit.BASE.x, "landscape pixels at least as big as portrait's")
	_check(not ScreenFit.landscape(Vector2(201, 426)), "a phone in portrait stays portrait")


## Computer builds (issue #558): fullscreen at 1280 x 800 from the first frame
## (the export's "desktop" feature), no black frame on a landscape screen, and
## Quit game on the home screen.
func _desktop_build() -> void:
	var cfg := ConfigFile.new()
	cfg.load("res://project.godot")
	_check(int(cfg.get_value("display", "window/size/mode.desktop", 0)) == DisplayServer.WINDOW_MODE_FULLSCREEN, "a desktop build starts fullscreen")
	_check(int(cfg.get_value("display", "window/size/window_width_override.desktop", 0)) == 1280, "at the Deck's width if a window shows first")
	var presets := ConfigFile.new()
	presets.load("res://export_presets.cfg")
	var linux := ""
	for section in presets.get_sections():
		if str(presets.get_value(section, "platform", "")) == "Linux":
			linux = str(presets.get_value(section, "custom_features", ""))
	_check(linux.contains("desktop"), "the Linux export has the desktop feature")
	_check(ScreenFit.fills_edges(Vector2i(1280, 800)), "the Deck: no black frame")
	_check(not ScreenFit.fills_edges(Vector2i(1008, 2131)), "a phone keeps its whole scale")


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		print("  FAIL ", label)
