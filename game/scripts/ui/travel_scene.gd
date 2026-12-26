class_name TravelScene
extends Control
## A tiny looping pixel scene for a way to travel (issue #282), drawn at 1x:
## the road (or the waves) scrolls under a wagon whose wheels turn, an Egua
## trots, the escort walks alongside, Sinoi walks with his rod, a merchant's
## wagon carries crates and hearts float up. On the water the wagon is a boat.
## Placeholder art until the illustrator's (docs/art/illustrator-brief.md).
##
##   var s := TravelScene.new()
##   s.way = "private"      # Travel.WAYS
##   s.water = true         # a boat instead of a wagon
##   s.egua = "child"       # riding: his Egua's kind
##   s.custom_minimum_size = Vector2(90, 20)

const FPS := 10.0

var way := "shared"
var water := false
var egua := "adult"
var animate := true

var _t := 0.0
var _since := 0.0

const ROAD := Color("6b4f2f")
const DASH := Color("a8875a")
const SEA := Color("2d5f9a")
const FOAM := Color("9fd3ff")
const WOOD := Color("a5713a")
const WOOD_DK := Color("5a3a1a")
const CANVAS := Color("e9dcc0")
const EGUA := Color("8f8a82")
const EGUA_DK := Color("5f5a52")
const SKIN := Color("e0b48a")
const SINOI := Color("3f7f5f")
const ESCORT := Color("7fd1ff")
const ESCORT_DK := Color("2f6f9f")
const GOLD := Color("ffd166")
const HEART := Color("ff6b8a")
const SAIL_FANCY := Color("b07fd8")


func _ready() -> void:
	add_to_group(Styles.WEARS)
	restyle()


## The Egua's blanket, again when the Wardrobe changes it.
func restyle() -> void:
	_blanket = str(Styles.skin("egua").get("blanket", ""))
	_blanket_trim = str(Styles.skin("egua").get("trim", "ffffff"))
	queue_redraw()


func _process(delta: float) -> void:
	if not animate or not is_visible_in_tree():
		return
	_since += delta
	if _since >= 1.0 / FPS:
		_t += _since
		_since = 0.0
		queue_redraw()


func _frame() -> int:
	return int(_t * FPS)


func _draw() -> void:
	var w := size.x
	var h := size.y
	var f := _frame()
	var ground := h - 4.0
	if water:
		draw_rect(Rect2(0, ground, w, 4), SEA)
		for x in range(-8, int(w) + 8, 8):   # waves scroll left
			var wx := x - (f % 8)
			draw_rect(Rect2(wx, ground, 3, 1), FOAM)
	else:
		draw_rect(Rect2(0, ground + 1, w, 3), ROAD)
		for x in range(-6, int(w) + 6, 6):
			draw_rect(Rect2(x - (f % 6), ground + 2, 3, 1), DASH)
	var cx := roundf(w / 2.0)
	match "shared" if water and way == "walk" else way:   # working his passage: aboard with the rest
		"walk":
			_sinoi_walking(cx - 2, ground, f)
		"ride", "ride_escort":
			if water:
				_boat(cx - 10, ground, f, false, false)
				_egua(cx - 6, ground - 4, f, egua == "child", true)
			else:
				_egua(cx - 6, ground, f, egua == "child", false)
				_rider(cx - 4 + (0 if egua != "child" else 1), ground - (8 if egua != "child" else 6), f)
			if way == "ride_escort":
				_escorts(cx, ground - (4 if water else 0), f, water)
		"shared":
			if water:
				_boat(cx - 12, ground, f, true, false)
			else:
				_wagon(cx - 14, ground, f, true, false)
		"private":
			if water:
				_boat(cx - 10, ground, f, false, true)
			else:
				_wagon(cx - 12, ground, f, false, true)
			_escorts(cx, ground - (4 if water else 0), f, water)
		"half_cruro":
			_boat(cx - 10, ground, f, false, true)
			for i in 2:   # its crew: green crests, red robes
				var x := cx - 7.0 + i * 11.0
				_px(x, ground - 9, Color("3ea65a"), 3, 2)
				_px(x, ground - 7, Color("4b4c3f"), 3, 2)
				_px(x, ground - 5, Color("a22633"), 3, 2)
		"merchant":
			if water:
				_boat(cx - 12, ground, f, false, false, true)
			else:
				_wagon(cx - 14, ground, f, false, false, true)
			_escorts(cx, ground - (4 if water else 0), f, water)
			_hearts(cx, f)


func _px(x: float, y: float, c: Color, w := 1.0, hh := 1.0) -> void:
	draw_rect(Rect2(roundf(x), roundf(y), w, hh), c)


func _wheel(x: float, y: float, f: int) -> void:
	# A 5 x 5 wheel whose spoke turns.
	draw_rect(Rect2(x - 2, y - 2, 5, 5), WOOD_DK)
	draw_rect(Rect2(x - 1, y - 1, 3, 3), WOOD)
	var spokes := [Vector2(0, -1), Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0)]
	var s: Vector2 = spokes[f % 4]
	_px(x + s.x, y + s.y, WOOD_DK)
	_px(x, y, WOOD_DK)


var _blanket := ""
var _blanket_trim := "ffffff"


func _egua(x: float, ground: float, f: int, small: bool, still: bool) -> void:
	# A heavy horse with a hippo's head (World Lore, Fauna.md), facing right.
	var bob := 0.0 if still else float(f % 2)
	var bw := 6.0 if small else 9.0
	var bh := 3.0 if small else 4.0
	var top := ground - 3 - bh - bob
	draw_rect(Rect2(x, top, bw, bh), EGUA)
	# legs, alternating
	var a := (f % 2 == 0) or still
	for lx in [x, x + bw - 2]:
		_px(lx + (0 if a else 1), ground - 3, EGUA_DK, 1, 3)
	draw_rect(Rect2(x + bw - 1, top - 2, 4 if not small else 3, 3 if not small else 2), EGUA)   # the hippo head
	# The tailor's blanket on its back (#632).
	if _blanket != "":
		draw_rect(Rect2(x + 1, top, bw - 3, 2 if small else 3), Color(_blanket))
		draw_rect(Rect2(x + 1, top + (2 if small else 3) - 1, bw - 3, 1), Color(_blanket_trim))
	_px(x + bw + (2 if not small else 1), top - 2, Color("1b1b1b"))                              # the eye


func _rider(x: float, top: float, f: int) -> void:
	_px(x, top - 1 - (f % 2), SKIN, 2, 2)
	_px(x, top + 1 - (f % 2), SINOI, 2, 3)


func _sinoi_walking(x: float, ground: float, f: int) -> void:
	var b := float(f % 2)
	_px(x, ground - 9 - b, SKIN, 3, 3)             # head
	_px(x - 1, ground - 10 - b, WOOD_DK, 5, 1)     # hat brim
	_px(x, ground - 6 - b, SINOI, 3, 3)            # body
	var a := f % 4 < 2
	_px(x + (0 if a else 2), ground - 3, WOOD_DK, 1, 3)
	_px(x + (2 if a else 0), ground - 3, WOOD_DK, 1, 3)
	for i in 6:                                     # the rod over his shoulder
		_px(x + 3 + i, ground - 8 - i - b, WOOD)


func _escorts(cx: float, ground: float, f: int, on_deck: bool) -> void:
	# Two hired adventurers, one ahead and one behind, walking (or standing on
	# deck), with a spear.
	for i in 2:
		var x := cx - 20.0 if i == 0 else cx + 18.0
		if on_deck:
			x = cx - 6.0 + i * 10.0
		var b := float((f + i) % 2) if not on_deck else 0.0
		_px(x, ground - 8 - b, SKIN, 2, 2)
		_px(x, ground - 6 - b, ESCORT, 2, 3)
		if not on_deck:
			var a := (f + i) % 4 < 2
			_px(x + (0 if a else 1), ground - 3, ESCORT_DK, 1, 3)
		for k in 7:
			_px(x + 2, ground - 10 + k - b, Color("c0c0c0") if k == 0 else WOOD_DK)


func _wagon(x: float, ground: float, f: int, shared: bool, fancy: bool, crates := false) -> void:
	var w := 18.0 if not shared else 22.0
	var body := Color("6f4e8f") if fancy else WOOD
	draw_rect(Rect2(x, ground - 9, w, 5), body)
	if fancy:
		draw_rect(Rect2(x, ground - 9, w, 1), GOLD)
	if crates:
		for i in 3:
			draw_rect(Rect2(x + 2 + i * 5, ground - 13, 4, 4), WOOD_DK if i % 2 == 0 else WOOD)
	else:
		draw_rect(Rect2(x + 1, ground - 13, w - 2, 4), CANVAS)   # the canvas roof
	if shared:   # passengers' heads, and the company's sign
		for i in 3:
			_px(x + 4 + i * 6, ground - 15, SKIN, 2, 2)
		draw_rect(Rect2(x + 6, ground - 8, 8, 2), CANVAS)
	_wheel(x + 4, ground - 2, f)
	_wheel(x + w - 4, ground - 2, f)
	_egua(x + w + 2, ground, f, false, false)


func _boat(x: float, ground: float, f: int, shared: bool, fancy: bool, crates := false) -> void:
	var bob := float((f / 2) % 2)
	var w := 22.0 if shared else 18.0
	var y := ground - 1 + bob
	draw_rect(Rect2(x + 1, y - 3, w - 2, 3), WOOD)
	draw_rect(Rect2(x, y - 4, w, 1), WOOD_DK)
	var mast := x + w / 2.0
	draw_rect(Rect2(mast, y - 14, 1, 10), WOOD_DK)
	var sail := SAIL_FANCY if fancy else CANVAS
	for k in 8:
		draw_rect(Rect2(mast + 1, y - 13 + k, 1 + k * 0.8, 1), sail)
	if shared:
		for i in 3:
			_px(x + 3 + i * 4, y - 6, SKIN, 2, 2)
	if crates:
		draw_rect(Rect2(x + 2, y - 8, 4, 4), WOOD_DK)
		draw_rect(Rect2(x + 6, y - 7, 3, 3), WOOD)


func _hearts(cx: float, f: int) -> void:
	# Hearts floating up from the merchants' wagon.
	for i in 2:
		var k := (f + i * 5) % 10
		var hx := cx - 12 + i * 6
		var hy := 8.0 - k * 0.8
		if hy < 0:
			continue
		_px(hx, hy, HEART, 1, 1)
		_px(hx + 2, hy, HEART, 1, 1)
		_px(hx, hy + 1, HEART, 3, 1)
		_px(hx + 1, hy + 2, HEART, 1, 1)
