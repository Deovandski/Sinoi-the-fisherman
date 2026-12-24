extends FightMode
## River Run (issue #168, a lane runner like Subway Surfers; chapter 11):
## the hooked fish bolts downriver and the river rushes at you from the top
## of the box. Swipe left or right to change lane, up to lift the line over a
## log. Swipes count mid-move and mid-jump. Bubbles are slack in the line:
## swim through them. (Ducking under branches went in #592; Deovandski:
## "the only items is jump and evade left-right".) On a controller, L1 and R1
## change lane and A jumps (#592); the stick flicked left, right or up does
## the same.
##
## Rocks and logs passed cleanly fill the meter; bubbles fill a little; a
## snag drains it (no game over, the fish runs on).
##
## Seen from an isometric camera (issue #576; Deovandski: "Something akin to
## the Tiger Electronics Sonic 3D Blast"): the river runs from the box's
## top-right corner to the bottom-left, the fish (its own sprite, or Sinoi in
## Dodge the Herd) near the bottom-left. Only the drawing changed: the game
## still runs in lanes and pixels down the box (lane, o.y, _air), and
## the drawing projects (lane, distance, height) onto the box. In the LCD look
## (Styles.LCD, the default) it draws its own handheld screen: black segments
## that step from slot to slot over a printed backdrop, with faint ghosts of
## every segment. How far apart the slots are is the `step` tuning (#592;
## Deovandski: "too close to the 'jumpiness' of the tiger LCD"): small and
## nearly smooth on an easy fish, coarser on a hard one, and the fish itself
## always glides.

const PLAYER_Y := 0.82
const AIR_TIME := 0.6

var lane := 1
var obstacles: Array = []   # {lane, y, kind ("rock", "log", "bubble"), done}
var swipe := Swipe.new()
var _x := 0.0
var _air := 0.0     # > 0: over a log
var _pad_moves: Array[Vector2i] = []   # a controller's moves this frame (#592)
var _flick := Vector2i.ZERO            # the stick's last flick, until it's let go
var _spawn := 0.0
var _hurt := 0.0
var _bot := []      # queued bot touches: [index, position, pressed]
var _rows := {}     # row id -> {"hit", "counted"}
var _row := 0


func lanes() -> int:
	return clampi(roundi(num("lanes", 3.0)), 3, 5)


func lane_x(i: int) -> float:
	var w := side / lanes()
	return w * (i + 0.5)


func _start() -> void:
	lane = lanes() / 2
	_x = lane_x(lane)
	_spawn = 0.8


func touch(index: int, at: Vector2, pressed: bool) -> float:
	swipe.touch(index, at, pressed)
	return 0.0


## The lesson on a controller (#1064).
func pad_lesson(hands: Array) -> Dictionary:
	var h: Dictionary = hands[0]
	var way: Vector2 = h.goal - h.start
	if not h.down:
		return {"lit": []}
	return {"lit": [JOY_BUTTON_A] if absf(way.y) > absf(way.x) else [JOY_BUTTON_LEFT_SHOULDER if way.x < 0.0 else JOY_BUTTON_RIGHT_SHOULDER]}


## A controller (#592): L1 and R1 change lane, A jumps.
func pad_buttons() -> Array:
	return [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_A]


func pad_button(button: int, pressed: bool) -> void:
	if not pressed or _pad_moves.size() >= 2:
		return
	match button:
		JOY_BUTTON_LEFT_SHOULDER:
			_pad_moves.append(Vector2i.LEFT)
		JOY_BUTTON_RIGHT_SHOULDER:
			_pad_moves.append(Vector2i.RIGHT)
		JOY_BUTTON_A:
			_pad_moves.append(Vector2i.UP)


## The stick (or d-pad, or arrow keys) flicked left, right or up does the same.
func pad_axis(stick: Vector2) -> void:
	var now := Vector2i.ZERO
	if stick.length() > 0.5:
		if absf(stick.x) >= absf(stick.y):
			now = Vector2i(int(signf(stick.x)), 0)
		elif stick.y < 0.0:
			now = Vector2i.UP
	if now != _flick and now != Vector2i.ZERO and _pad_moves.size() < 2:
		_pad_moves.append(now)
	_flick = now


func _step(delta: float, fingers: Dictionary) -> float:
	var out := 0.0
	var moves: Array = swipe.step(time, fingers)
	moves.append_array(_pad_moves)
	_pad_moves.clear()
	for d in moves:
		match d:
			Vector2i.LEFT:
				lane = maxi(lane - 1, 0)
			Vector2i.RIGHT:
				lane = mini(lane + 1, lanes() - 1)
			Vector2i.UP:
				if _air <= 0.0:
					_air = AIR_TIME
					sfx("tick")
	swipe.taps.clear()
	lane = mini(lane, lanes() - 1)
	_x = move_toward(_x, lane_x(lane), delta * side * 3.0)
	_air = maxf(_air - delta, 0.0)
	_hurt = maxf(_hurt - delta, 0.0)
	_spawn -= delta
	if _spawn <= 0.0:
		_spawn_row()
		_spawn = num("spacing", 0.8)
	var py := side * PLAYER_Y
	for o in obstacles:
		o.y += num("speed", 70.0) * delta
		if o.done or absf(o.y - py) > 4.0:
			continue
		if int(o.lane) != lane or absf(_x - lane_x(lane)) > side / lanes() * 0.4:
			if o.kind != "bubble" and o.y > py:
				o.done = true
			continue
		o.done = true
		match str(o.kind):
			"bubble":
				out += num("bubble_fill", 0.03)
				pop(_spot(), "+", _ink(CYAN))
				sfx("hit")
			"rock", "log":
				var safe: bool = o.kind == "log" and _air > 0.0
				if safe:
					pop(_spot(), tr("Nice!"), _ink(GREEN))
				else:
					_rows[o.row].hit = true
					out -= num("drain", 0.1)
					judge(0.0)
					_hurt = 0.5
					pop(_spot(), tr("Snag!"), _ink(RED))
					sfx("miss")
	# Each row that goes by without a snag is a dodge.
	for o in obstacles:
		if o.kind == "bubble" or o.y < py + 6.0:
			continue
		var row: Dictionary = _rows[o.row]
		if not row.counted:
			row.counted = true
			if not row.hit:
				out += num("fill", 0.06)
				judge(1.0)
				sfx("hit")
	obstacles = obstacles.filter(func(o): return o.y < side + 12.0)
	cue = ""
	return out


func _spawn_row() -> void:
	var n := lanes()
	_row += 1
	_rows[_row] = {"hit": false, "counted": false}
	for k in _rows.keys():
		if k < _row - 20:
			_rows.erase(k)
	var kinds := ["rock"]
	if rng.randf() < num("mixed", 0.3):
		kinds = ["log"]
	if kinds[0] == "rock":
		# Rocks in some lanes, never all: one is always open.
		var open := rng.randi_range(0, n - 1)
		var count := rng.randi_range(1, n - 1)
		var lanes_list := range(n)
		lanes_list.erase(open)
		lanes_list.shuffle()
		for i in mini(count, lanes_list.size()):
			obstacles.append({"lane": lanes_list[i], "y": -8.0, "kind": "rock", "done": false, "row": _row})
	else:
		# A log across the whole river: jump it.
		for i in n:
			obstacles.append({"lane": i, "y": -8.0, "kind": kinds[0], "done": false, "row": _row})
	if rng.randf() < 0.5:
		obstacles.append({"lane": rng.randi_range(0, n - 1), "y": -30.0, "kind": "bubble", "done": false})


func has_autoplay() -> bool:
	return true


func autoplay(_delta: float) -> Dictionary:
	if not _bot.is_empty():
		var step: Array = _bot.pop_front()
		return {"touches": [step]} if step.size() == 3 else {"fingers": {0: step[0]}}
	var py := side * PLAYER_Y
	var lookahead := num("speed", 70.0) * 0.45
	for o in obstacles:
		if o.done or o.kind == "bubble" or o.y > py or py - o.y > lookahead:
			continue
		if o.kind == "log" and _air <= 0.0 and py - o.y < lookahead * 0.6:
			_queue(Vector2(0, -16))
			break
		if o.kind == "rock" and int(o.lane) == lane:
			var blocked := {}
			for p in obstacles:
				if p.kind == "rock" and not p.done and absf(p.y - o.y) < 10.0:
					blocked[int(p.lane)] = true
			for step in [1, -1, 2, -2, 3, -3]:
				var t: int = lane + step
				if t >= 0 and t < lanes() and not blocked.has(t):
					_queue(Vector2(16 * signi(step), 0))
					break
			break
	return {}


func _queue(move: Vector2) -> void:
	var from := Vector2(side / 2.0, side * 0.6)
	_bot = [[0, from, true], [from + move * 0.5], [from + move], [0, from + move, false]]


# --- Drawing: the isometric camera (issue #576) -----------------------------------------------
# Ported from the mock Deo picked (#576): drawn in a 192 x 192 space (scaled
# to the box), 2:1 floor diamonds of TW x TH, the fish at distance PV. u runs
# across the river (0 to lanes), v down it, z up.
#
# Fast on a phone (#584: 14 fps before): nothing is drawn shape by shape. The
# shapes go into one triangle list (`_add_*`), sent in a single call
# (`_flush`), and the parts that never change are built once and kept: the
# banks, river and trees repeat every PERIOD rows, so the floor is one cached
# list slid down the diagonal as the river scrolls; the LCD's ghost segments
# are another. Only the pieces in the river and the fish are built each frame.

const MOCK := 192.0
const TW := 14.0
const TH := 7.0
const PV := 10.0
const VMIN := -14.0
const VMAX := 24.0
## The floor repeats every PERIOD rows (its flowers, foam, reeds and trees).
const PERIOD := 16
const INK := Color("232b23")
const PIXEL := {"grass": Color("3e8948"), "grass2": Color("367a40"), "cliff": Color("733e39"), "cliff_top": Color("b86f50"), "water": Color("16324a"), "lane": Color("24496a"), "foam": Color("c0cbdc"), "shade": Color("0f2539"), "flower1": Color("fee761"), "flower2": Color("f6757a"), "reed": Color("63c74d"), "leaf_d": Color("265c42"), "leaf": Color("3e8948"), "leaf_l": Color("63c74d"), "trunk": Color("733e39"), "trunk_d": Color("4a2a28"), "sand": Color("e4a672")}
const PRINTED := {"grass": Color("a9b98f"), "grass2": Color("9fb085"), "cliff": Color("a89478"), "cliff_top": Color("c2ae8f"), "water": Color("a3b7b2"), "lane": Color("95aaa5"), "foam": Color("c6d2c8"), "shade": Color("93a7a2"), "flower1": Color("c9c79a"), "flower2": Color("c4ab9e"), "reed": Color("90a57c"), "leaf_d": Color("8c9f7c"), "leaf": Color("9aad86"), "leaf_l": Color("aebf98"), "trunk": Color("a08c74"), "trunk_d": Color("a89478"), "sand": Color("cdbf9c")}

var _c: Dictionary = PIXEL
var _cv: CanvasItem
var _origin := Vector2.ZERO
static var _silhouettes := {}   # texture -> its INK silhouette (the LCD's fish)

# The triangle list being built, and the kept ones.
var _pts := PackedVector2Array()
var _cols := PackedColorArray()
var _idx := PackedInt32Array()
var _floor_mesh: Array = []
var _floor_key := ""
var _ghost_mesh: Array = []
var _ghost_key := ""

var _printed_for := Color(0, 0, 0, 0)
var _printed_cache: Dictionary = PRINTED


## The LCD's printed backdrop, leaning to the season's tint (screen_tint).
func _printed() -> Dictionary:
	if screen_tint.a <= 0.0:
		return PRINTED
	if screen_tint != _printed_for:
		_printed_for = screen_tint
		_printed_cache = {}
		for key in PRINTED:
			_printed_cache[key] = (PRINTED[key] as Color).lerp(Color(screen_tint, 1.0), screen_tint.a)
	return _printed_cache


func own_look(look_id: String) -> bool:
	return look_id == Styles.LCD


func _lcd() -> bool:
	return look == Styles.LCD


## A pop's colour: ink on the LCD, else its own.
func _ink(c: Color) -> Color:
	return INK if _lcd() else c


## How many box pixels one mock pixel is.
func _k() -> float:
	return side / MOCK


## Box pixels per unit of distance down the river, so the game's spacing in
## pixels maps onto the diagonal (objects come in at about v = -1, off the
## top-right corner, and reach the fish at PV).
func _unit() -> float:
	return side * 0.082


func _v_of(y: float) -> float:
	return PV - (side * PLAYER_Y - y) / _unit()


func _u_fish() -> float:
	return _x / (side / lanes())


## The projection: (u, v, z) to the mock's pixels.
func _p(u: float, v: float, z := 0.0) -> Vector2:
	return Vector2(_origin.x + (u - v) * TW, _origin.y + (u + v) * TH - z)


## Where a pop rises from, in the box's pixels: above the fish.
func _spot() -> Vector2:
	_set_origin()
	return _p(_u_fish(), PV, 18.0) * _k()


func _set_origin() -> void:
	var n := float(lanes())
	_origin = Vector2(roundf(96.0 - (n / 2.0 - 6.0) * TW), roundf(100.0 - (n / 2.0 + 6.0) * TH))


func _scroll() -> float:
	return time * num("speed", 70.0) / _unit()


static func _hash(a: int, b: int) -> float:
	var h := (a * 374761393 + b * 668265263) & 0x7fffffff
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
	return float((h ^ (h >> 16)) & 0xffff) / 65535.0


# --- The triangle list ---------------------------------------------------------

## A convex shape (a quad, a face, a disc), as a fan.
func _add_poly(points: Array, color: Color) -> void:
	var base := _pts.size()
	for pt in points:
		_pts.append(pt)
		_cols.append(color)
	for t in range(1, points.size() - 1):
		_idx.append(base)
		_idx.append(base + t)
		_idx.append(base + t + 1)


func _add_quad(u0: float, v0: float, u1: float, v1: float, z: float, color: Color) -> void:
	_add_poly([_p(u0, v0, z), _p(u1, v0, z), _p(u1, v1, z), _p(u0, v1, z)], color)


func _add_rect(r: Rect2, color: Color) -> void:
	_add_poly([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)], color)


func _add_dot(at: Vector2, color: Color) -> void:
	_add_rect(Rect2(at.round(), Vector2.ONE), color)


## A line one mock pixel thick.
func _add_line(a: Vector2, b: Vector2, color: Color) -> void:
	var d := b - a
	var off := Vector2(0, 1) if absf(d.x) >= absf(d.y) else Vector2(1, 0)
	_add_poly([a, b, b + off, a + off], color)


func _add_disc(at: Vector2, r: float, color: Color) -> void:
	var points := []
	for i in 10:
		points.append(at + Vector2.from_angle(TAU * i / 10.0) * r)
	_add_poly(points, color)


func _add_ring(at: Vector2, r: float, color: Color) -> void:
	for i in 10:
		_add_line(at + Vector2.from_angle(TAU * i / 10.0) * r, at + Vector2.from_angle(TAU * (i + 1) / 10.0) * r, color)


## A box lit from the top left: its face toward the bottom-left, toward the
## bottom-right, then its top.
func _add_box(u0: float, v0: float, u1: float, v1: float, z0: float, z1: float, top: Color, face_v: Color, face_u: Color) -> void:
	_add_poly([_p(u0, v1, z0), _p(u1, v1, z0), _p(u1, v1, z1), _p(u0, v1, z1)], face_v)
	_add_poly([_p(u1, v0, z0), _p(u1, v1, z0), _p(u1, v1, z1), _p(u1, v0, z1)], face_u)
	_add_quad(u0, v0, u1, v1, z1, top)


## What's been built so far, taken off the list to keep.
func _take() -> Array:
	var out := [_idx, _pts, _cols]
	_idx = PackedInt32Array()
	_pts = PackedVector2Array()
	_cols = PackedColorArray()
	return out


## Draws a list (built now or kept) in one call.
func _emit(mesh: Array) -> void:
	if (mesh[0] as PackedInt32Array).is_empty():
		return
	RenderingServer.canvas_item_add_triangle_array(_cv.get_canvas_item(), mesh[0], mesh[1], mesh[2])


func _flush() -> void:
	_emit(_take())


# --- Drawing ---------------------------------------------------------------------

func _draw_pad(canvas: CanvasItem, _shadow: bool) -> void:
	_cv = canvas
	_c = _printed() if _lcd() else PIXEL
	_set_origin()
	var k := _k()
	# The floor, slid down the diagonal by how far the river has scrolled.
	var key := "%d %s %s" % [lanes(), _lcd(), screen_tint]
	if key != _floor_key:
		_floor_key = key
		_floor_mesh = _build_floor()
	var f := fposmod(_scroll(), float(PERIOD))
	canvas.draw_set_transform(Vector2(-TW * f, TH * f) * k, 0.0, Vector2(k, k))
	_emit(_floor_mesh)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2(k, k))
	if _lcd():
		_draw_lcd()
	else:
		_draw_pixel()
	_flush()
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## The banks, the river and the trees on the far bank, at scroll 0, over enough
## rows that sliding them by up to PERIOD rows still fills the box. Built once.
func _build_floor() -> Array:
	var n := float(lanes())
	var first := floori(VMIN) - PERIOD
	var last := ceili(VMAX) + 1
	_add_rect(Rect2(-400, -400, MOCK + 800, MOCK + 800), _c.grass)
	# The far bank: a checkered top 6 px up, its cliff face, flowers.
	for iw in range(first, last):
		var row := posmod(iw, PERIOD)
		for iu in range(-8, 0):
			if (iu + iw) & 1:
				_add_quad(iu, iw, iu + 1, iw + 1, 6.0, _c.grass2)
			var h := _hash(iu, row)
			if iu < -1 and h > 0.9:
				_add_dot(_p(iu + 0.5, iw + 0.5, 6.0), _c.flower1 if h > 0.95 else _c.flower2)
	_add_poly([_p(0, first), _p(0, last), _p(0, last, 6.0), _p(0, first, 6.0)], _c.cliff)
	_add_line(_p(0, first, 6.0), _p(0, last, 6.0), _c.cliff_top)
	# The river, its lane lines and foam.
	_add_quad(0, first, n, last, 0.0, _c.water)
	for i in range(1, lanes()):
		for iw in range(first, last, 2):
			_add_line(_p(i, iw), _p(i, iw + 0.7), _c.lane)
	for iw in range(first, last):
		var h := _hash(99, posmod(iw, PERIOD))
		if h > 0.35:
			_add_dot(_p(0.12, iw + h), _c.foam)
		if h > 0.8:
			_add_rect(Rect2(_p(0.3 + h * (n - 0.6), iw + 0.3).round(), Vector2(2, 1)), _c.foam)
	# The near bank: low, checkered, reeds at the water.
	for iw in range(first, last):
		var row := posmod(iw, PERIOD)
		for iu in range(lanes(), lanes() + 8):
			_add_quad(iu, iw, iu + 1, iw + 1, 2.0, _c.grass2 if (iu + iw) & 1 else _c.grass)
			var h := _hash(iu + 50, row)
			if iu == lanes() and h > 0.55:
				var r := _p(n + 0.25, iw + h, 2.0).round()
				_add_rect(Rect2(r + Vector2(0, -4), Vector2(1, 4)), _c.reed)
				_add_rect(Rect2(r + Vector2(2, -3), Vector2(1, 3)), _c.reed)
			elif iu > lanes() + 1 and h > 0.9:
				_add_dot(_p(iu + 0.5, iw + 0.5, 2.0), _c.flower1 if h > 0.95 else _c.flower2)
	_add_line(_p(n, first, 2.0), _p(n, last, 2.0), _c.sand)
	# Trees on the far bank, back to front.
	for iw in range(first, last):
		var h := _hash(7, posmod(iw, PERIOD))
		if h > 0.72:
			_tree(-2.5 - float(int(h * 10.0) % 4), iw + 0.5)
	return _take()


func _tree(u: float, v: float, ink := false) -> void:
	var trunk: Color = INK if ink else _c.trunk
	_add_box(u - 0.15, v - 0.15, u + 0.15, v + 0.15, 6.0, 22.0, trunk, trunk, INK if ink else _c.trunk_d)
	var top := _p(u, v, 30.0)
	_add_disc(top, 8.0, INK if ink else _c.leaf_d)
	_add_disc(top - Vector2(2, 2), 6.0, INK if ink else _c.leaf)
	if not ink:
		_add_disc(top - Vector2(4, 4), 2.0, _c.leaf_l)


func _rock(u: float, v: float, lane_i: int, ink := Color(0, 0, 0, 0)) -> void:
	var solid := ink.a > 0.0
	if not solid and int(time * 4.0 + lane_i) % 2 == 1:
		_add_line(_p(u - 0.45, v - 0.2), _p(u + 0.1, v + 0.45), _c.foam)
	_add_box(u - 0.32, v - 0.32, u + 0.32, v + 0.32, 0.0, 7.0, ink if solid else Color("8b9bb4"), ink if solid else Color("5a6988"), ink if solid else Color("3a4466"))
	_add_box(u - 0.18, v - 0.2, u + 0.16, v + 0.16, 7.0, 10.0, ink if solid else Color("c0cbdc"), ink if solid else Color("8b9bb4"), ink if solid else Color("5a6988"))


func _log(v: float, ink := Color(0, 0, 0, 0)) -> void:
	var solid := ink.a > 0.0
	var n := float(lanes())
	var z := 0.0 if solid else roundf(sin(time * 6.0 + v))
	_add_box(0.05, v - 0.22, n - 0.05, v + 0.22, z, z + 5.0, ink if solid else Color("b86f50"), ink if solid else Color("8f563b"), ink if solid else Color("e4a672"))
	if not solid:
		_add_line(_p(0.3, v, z + 5.0), _p(n - 0.4, v, z + 5.0), Color("8f563b"))


func _bubble(u: float, v: float, ink := Color(0, 0, 0, 0)) -> void:
	var solid := ink.a > 0.0
	var p := _p(u, v, 4.0 + roundf(sin(time * 5.0 + v)))
	_add_ring(p, 3.0, ink if solid else CYAN)
	if not solid:
		_add_dot(p - Vector2.ONE, WHITE)


## The fish's height over the water: up to 14 px over a log.
func _lift() -> float:
	return roundf(14.0 * sin(PI * (1.0 - _air / AIR_TIME))) if _air > 0.0 else 0.0


## The fish (or the land game's hero) at u, facing down-left: lifted off its
## shadow over a log. A picture, so the
## list so far is drawn first.
func _swimmer(u: float, z: float, alpha := 1.0, ink := false) -> void:
	var art: Texture2D = hero if hero != null else fish_art
	var p := _p(u, PV, z)
	if art == null:
		# No art (a test): the old orange dot.
		_add_disc(p - Vector2(0, 4), 4.0, Color(INK if ink else Color("feae34"), alpha))
		return
	_flush()
	if ink:
		art = _silhouette(art)
	var tint := Color(1, 1, 1, alpha)
	# Its art at its own size on the box (pixel for pixel), whatever the box's scale.
	var size := art.get_size() / _k()
	_cv.draw_texture_rect(art, Rect2(p + Vector2(size.x / 2.0, -size.y * 0.75), Vector2(-size.x, size.y)), false, tint)


static func _silhouette(tex: Texture2D) -> Texture2D:
	if _silhouettes.has(tex):
		return _silhouettes[tex]
	var img := tex.get_image()
	if img == null:
		return tex
	img = img.duplicate()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	for y in img.get_height():
		for x in img.get_width():
			img.set_pixel(x, y, Color(INK, img.get_pixel(x, y).a))
	var out := ImageTexture.create_from_image(img)
	_silhouettes[tex] = out
	return out


func _draw_pixel() -> void:
	var u_fish := _u_fish()
	# The fish's shadow on the water while it jumps.
	if _air > 0.0:
		_add_quad(u_fish - 0.3, PV - 0.2, u_fish + 0.3, PV + 0.2, 0.0, _c.shade)
	# The wake behind the fish.
	for k in range(1, 4):
		_add_dot(_p(u_fish + (0.2 if (k + int(time * 8.0)) % 2 == 1 else -0.2), PV - k * 0.45), _c.foam)
	# The pieces in the river and the fish, back to front.
	var items: Array = []
	for o in obstacles:
		if o.kind == "log" and int(o.lane) != 0:
			continue   # one piece across the river is drawn for its row
		var v := _v_of(o.y)
		var across: bool = o.kind == "log"
		items.append({"o": o, "v": v, "key": INF if across else int(o.lane) + 0.5 + v, "across": across})
	items.append({"fish": true, "v": PV + (0.6 if _air > 0.0 else 0.0), "key": u_fish + PV + (2.0 if _air > 0.0 else 0.0), "across": false})
	items.sort_custom(func(a, b): return a.v < b.v if (a.across or b.across) else a.key < b.key)
	for it in items:
		if it.has("fish"):
			var blink := _hurt > 0.0 and fmod(time, 0.15) > 0.08
			_swimmer(u_fish, _lift(), 0.4 if blink else 1.0)
			continue
		var o: Dictionary = it.o
		match str(o.kind):
			"rock":
				_rock(int(o.lane) + 0.5, it.v, int(o.lane))
			"log":
				_log(it.v)
			"bubble":
				if not o.done:
					_bubble(int(o.lane) + 0.5, it.v)


# The LCD: every segment sits in a fixed slot, and the ghosts of all of them
# stay faintly printed on the screen (kept: they never move).
func _slots() -> Array:
	var out := []
	var v := PV
	while v > -3.0:
		out.append(v)
		v -= _step_v()
	return out


## How far apart the LCD's slots are, down the river (#592): `step` in the
## tuning, from nearly smooth on an easy fish to a few steps on a hard one.
func _step_v() -> float:
	return clampf(num("step", 0.6), 0.15, 1.6)


## The slot a piece at `v` lights, or -INF when it has none: past the fish's
## own slot by a step it has gone by, and disappears (#642: Deovandski,
## pieces were "sticking by where the player is instead of continuing to move
## past or disappear").
func _slot(v: float) -> float:
	if v >= PV + _step_v():
		return -INF
	var best := -INF
	for sv in _slots():
		if sv <= v + 0.01 and sv > best:
			best = sv
	return best


func _build_ghosts() -> Array:
	# Closer slots overlap, so each ghost is fainter: the print looks the same.
	var ghost := Color(INK, 0.05 * clampf(_step_v() / 1.6, 0.2, 1.0))
	for v in _slots():
		_log(v, ghost)
		for l in lanes():
			_rock(l + 0.5, v, l, ghost)
	return _take()


func _draw_lcd() -> void:
	var key := "%d %.2f" % [lanes(), _step_v()]
	if key != _ghost_key:
		_ghost_key = key
		_ghost_mesh = _build_ghosts()
	_emit(_ghost_mesh)
	for l in lanes():
		_swimmer(l + 0.5, 0.0, 0.05, true)
		_swimmer(l + 0.5, 12.0, 0.05, true)
	var on: Array = []
	for o in obstacles:
		if o.kind == "log" and int(o.lane) != 0:
			continue
		if o.kind == "bubble" and o.done:
			continue
		var v := _slot(_v_of(o.y))
		if v > -INF:
			on.append([o, v])
	on.sort_custom(func(a, b): return a[1] < b[1])
	for pair in on:
		var o: Dictionary = pair[0]
		match str(o.kind):
			"rock":
				_rock(int(o.lane) + 0.5, pair[1], int(o.lane), INK)
			"log":
				_log(pair[1], INK)
			"bubble":
				_bubble(int(o.lane) + 0.5, pair[1], INK)
	if not (_hurt > 0.0 and fmod(time, 0.3) > 0.15):
		# The fish glides between lanes and arcs over a log (#592), as in
		# the full-colour look, rather than jumping from segment to segment.
		_swimmer(_u_fish(), _lift(), 1.0, true)
