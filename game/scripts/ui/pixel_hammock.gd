class_name PixelHammock
extends Control
## Deovandski in his hammock (#620), ported from the Deovandski site's
## PixelHammock (src/components/reusable/PixelHammock.astro, the Traveler
## tab's helper there, Deovandski/Deovandski #290): the same chibi in yellow
## king's robes and a crown hat, drawn in code on a 64 x 40 grid at 1x. Here
## the palm trees are two poles standing in Sinoi's boat, and his free hand
## holds a rod whose line drops into the sea (Deovandski: "fishing from the
## hammock in the same sunset boat as Sinoi"). He sways while on screen,
## unless Reduce flashing and motion is on. If the original's drawing changes,
## change both.
##
##   var deo := PixelHammock.new()
##   deo.position = where_the_grid_goes   # its bottom row on the boat's deck
##   deo.line_to = Vector2(-30, 52)       # where the line meets the water, from the grid's corner
##   add_child(deo)

const GW := 64
const GH := 40
const COLORS := {
	"hat": Color("1c1a1d"), "hat_trim": Color("e2b33c"), "skin": Color("f0c8a8"), "beard": Color("3b2a20"),
	"robe": Color("f5c518"), "pattern": Color("2f5fbf"), "hem": Color("ffffff"), "boots": Color("f2b705"),
}
const CLOTH := Color("e2504c")
const STRIPE := Color("ffffff")
const POLE := Color("7a5230")
const ROPE := Color("d9c9a3")
const OUTLINE := Color("0d0b10")

## Eyes open (he's talking) or closed.
var awake := true
## Where his line meets the water, from the grid's top-left; the rod's tip
## is drawn out past the hammock's head end.
var line_to := Vector2(-26, 50)
## The rod's tip, from the grid's top-left.
var rod_tip := Vector2(-14, 6)
## His hand on the rod, from the grid's top-left.
const HAND := Vector2(27, 19)

var _t := 0.0
var _cache := {}   # sway -> ImageTexture


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	custom_minimum_size = Vector2(GW, GH)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_t += delta
	queue_redraw()


func sway() -> int:
	if AccessSettings.calm:
		return 0
	return int(round(sin(_t * 1000.0 / 900.0) * 1.4))


func _draw() -> void:
	var s := sway()
	if not _cache.has(s):
		_cache[s] = ImageTexture.create_from_image(render(s, awake))
	# The rod and its line, behind him: from his hand out past his head, then
	# down to the water, bobbing a little with the swing.
	var hand := HAND + Vector2(0, s)
	draw_line(hand, rod_tip + Vector2(0, s * 0.5), Color("8a5a2b"), 1.0)
	draw_line(rod_tip + Vector2(0, s * 0.5), line_to, Color(1, 1, 1, 0.6), 1.0)
	draw_texture(_cache[s], Vector2.ZERO)


## The picture, GW x GH, for a sway of `sway` pixels (the original's render()).
static func render(sway: int, awake: bool) -> Image:
	var g := []
	for y in GH:
		var row := []
		row.resize(GW)
		g.append(row)
	var put := func(x: float, y: float, col: Color) -> void:
		var xi := int(round(x))
		var yi := int(round(y))
		if xi >= 0 and yi >= 0 and xi < GW and yi < GH:
			g[yi][xi] = col
	var rect := func(x: float, y: float, w: int, h: int, col: Color) -> void:
		for j in h:
			for i in w:
				put.call(x + i, y + j, col)
	var ellipse := func(cx: float, cy: float, rx: float, ry: float, col: Color) -> void:
		for y in range(floori(cy - ry), int(cy + ry) + 1):
			for x in range(floori(cx - rx), int(cx + rx) + 1):
				if pow((x - cx) / (rx + 0.4), 2) + pow((y - cy) / (ry + 0.4), 2) <= 1.0:
					put.call(x, y, col)
	var line := func(x0: float, y0: float, x1: float, y1: float, w: float, col: Color) -> void:
		var n := int(ceil(Vector2(x1 - x0, y1 - y0).length() * 2.0))
		for i in n + 1:
			rect.call(x0 + (x1 - x0) * i / n - w / 2.0, y0 + (y1 - y0) * i / n - w / 2.0, int(w), int(w), col)
	# Two poles standing in the boat (the original's palm trees).
	for x in [5, 58]:
		rect.call(x - 1, 12, 2, GH - 12, POLE)
		put.call(x - 1, 12, ROPE)
	var x0 := 11.0
	var x1 := 53.0
	var sag := 9.0 + sway
	var y_at := func(x: float) -> float: return 15.0 + sag * sin(PI * (x - x0) / (x1 - x0))
	line.call(5, 13, x0, y_at.call(x0), 1, ROPE)
	line.call(58, 13, x1, y_at.call(x1), 1, ROPE)
	var body_y := func(x: float) -> float: return y_at.call(x) - 4.0
	var c := COLORS
	# Boots and legs.
	line.call(38, body_y.call(38), 47, body_y.call(47) - 3, 3, c.robe)
	rect.call(46, body_y.call(47) - 6, 3, 4, c.boots)
	rect.call(42, body_y.call(43) - 5, 3, 3, c.boots)
	# Robe body.
	for x in range(21, 41):
		var y: float = body_y.call(x)
		for j in range(-4, 3):
			var col: Color = c.robe
			if x >= 38:
				col = c.hem if posmod(x + j, 2) == 1 else c.pattern
			elif posmod(x * 7 + j * 3, 11) == 0:
				col = c.pattern
			put.call(x, y + j, col)
	# Head, the arm behind it, beard, eyes, the crown hat.
	var hx := 16.0
	var hy: float = body_y.call(16) - 2.0
	line.call(24, body_y.call(24) - 3, 19, hy - 7, 3, c.robe)
	rect.call(15, hy - 9, 3, 3, c.skin)
	ellipse.call(hx, hy, 7, 7, c.skin)
	for y in range(int(hy + 2), int(hy + 7) + 1):
		for x in range(int(hx - 5), int(hx + 7) + 1):
			if pow((x - hx) / 7.4, 2) + pow((y - hy) / 7.4, 2) <= 1.0:
				put.call(x, y, c.beard)
	rect.call(hx - 1, hy + 2, 5, 1, c.beard)
	rect.call(hx, hy + 4, 3, 1, Color("b24a3a"))
	if awake:
		rect.call(hx - 3, hy - 1, 2, 2, Color("1b1b1b"))
		rect.call(hx + 3, hy - 1, 2, 2, Color("1b1b1b"))
	else:
		rect.call(hx - 4, hy, 3, 1, Color("1b1b1b"))
		rect.call(hx + 2, hy, 3, 1, Color("1b1b1b"))
	rect.call(hx - 4, hy - 3, 3, 1, c.beard)
	rect.call(hx + 2, hy - 3, 3, 1, c.beard)
	rect.call(hx - 6, hy - 11, 13, 4, c.hat)
	rect.call(hx - 7, hy - 8, 15, 2, c.hat_trim)
	rect.call(hx - 1, hy - 13, 3, 2, c.hat_trim)
	for i in [-5, -2, 1, 4]:
		put.call(hx + i, hy - 10, c.hat_trim)
	# His other hand, on the rod (#620).
	rect.call(HAND.x - 1, HAND.y + sway - 1, 3, 3, c.skin)
	# The hammock's cloth over his lower half.
	for x in range(int(x0), int(x1) + 1):
		var y := int(round(y_at.call(x)))
		for j in range(-1, 2):
			put.call(x, y + j, CLOTH if (x / 3) % 2 == 1 else STRIPE)
	# The outline.
	var img := Image.create(GW, GH, false, Image.FORMAT_RGBA8)
	for y in GH:
		for x in GW:
			var col = g[y][x]
			if col != null:
				img.set_pixel(x, y, col)
				continue
			var near := (y > 0 and g[y - 1][x] != null) or (y < GH - 1 and g[y + 1][x] != null) \
					or (x > 0 and g[y][x - 1] != null) or (x < GW - 1 and g[y][x + 1] != null)
			if near:
				img.set_pixel(x, y, OUTLINE)
	return img
