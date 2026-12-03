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


func _ready() -> void:
	get_tree().root.size_changed.connect(fit)
	fit()


func fit() -> void:
	var root := get_tree().root
	var want := content_size(root.size)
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
