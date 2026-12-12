class_name ScreenFit
extends Node
## Fills the whole screen at a whole-number pixel scale (issue #90).
## Autoloaded as "ScreenFitter" (the class keeps the static helpers).
##
## The game is drawn for 180 x 320 at an integer scale. On its own, Godot's
## integer scale with aspect "expand" leaves black bars when the screen isn't
## a multiple of 180 wide: a Pixel 8 Pro at its default 1008 px gets 5x
## (900 px) and 54 px of black on each side, plus bars above and below.
## This autoload picks the scale first (the biggest whole number that still
## fits 180 x 320) and then sizes the game's view to the screen at that
## scale, so the view grows a little (201 x 426 on that Pixel) and what's
## left over is at most a few pixels. Screens lay out with anchors, so they
## use the extra room.
##
##   ScreenFit.content_size(Vector2i(1008, 2131))   # (201, 426)

const BASE := Vector2i(180, 320)


var _fitted := Vector2i.ZERO


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().root.size_changed.connect(fit)
	if starts_fullscreen(OS.has_feature("template"), OS.has_feature("pc"), OS.has_feature("web")):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	fit()


## A desktop build (the Steam Deck, Linux, Windows, macOS) opens fullscreen
## (issue #547; Deovandski, 2026-12-11: "It is taking a \"phone\" default
## instead of using the entire screen"): the project's window size is the
## phone's 360 x 640. Only exported builds: the editor, the tests and their
## screenshots keep their window. Phones and the web build are full screen
## already.
static func starts_fullscreen(exported: bool, desktop: bool, web: bool) -> bool:
	return exported and desktop and not web


## F11, or Alt+Enter: fullscreen and a window, back and forth (desktop only).
func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if not OS.has_feature("pc") or OS.has_feature("web"):
		return
	if event.keycode == KEY_F11 or (event.keycode == KEY_ENTER and event.alt_pressed):
		toggle_fullscreen()
		get_viewport().set_input_as_handled()


func toggle_fullscreen() -> void:
	var full := DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
	if full:
		# Back in a window: a landscape one, a little smaller than the screen.
		var screen := DisplayServer.screen_get_usable_rect()
		var want := Vector2i(int(screen.size.x * 0.8), int(screen.size.y * 0.8))
		DisplayServer.window_set_size(want)
		DisplayServer.window_set_position(screen.position + (screen.size - want) / 2)


## Also checked every frame (issue #114): in the web app, when the window
## shrinks for a moment and grows back (Android's back-swipe preview), Godot
## says so for the shrink but not for the grow, and the game stayed small
## with black borders until something else resized it.
func _process(_delta: float) -> void:
	if DisplayServer.window_get_size() != _fitted:
		fit()


func fit() -> void:
	var root := get_tree().root
	_fitted = DisplayServer.window_get_size()
	var want := content_size(_fitted)
	if root.content_scale_size != want:
		root.content_scale_size = want


## The view size for a window: at the biggest whole scale that fits BASE,
## as much of the window as that scale covers.
static func content_size(window: Vector2i, base := BASE) -> Vector2i:
	if window.x <= 0 or window.y <= 0:
		return base
	var k := scale_for(window, base)
	return Vector2i(window.x / k, window.y / k)


## The whole-number scale for a window.
static func scale_for(window: Vector2i, base := BASE) -> int:
	return maxi(1, mini(window.x / base.x, window.y / base.y))
