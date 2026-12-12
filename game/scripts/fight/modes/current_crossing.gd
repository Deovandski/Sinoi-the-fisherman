extends FightMode
## Current Crossing (issue #168, Crossy Road style; chapter 11): the hooked
## fish has to cross rows of current carrying driftwood and little boats.
## Played on four arrows under the box, like Wake Trail (#592): up hops
## forward a row, left and right sidestep, down hops back, one hop a press.
## On a controller the stick or the d-pad presses them. Waiting too long on a
## row lets the current drag at the line.
##
## Each new row reached fills the meter, the far bank fills more; a bump
## knocks the fish back a row and drains it.

const COLS := 7
const ROWS := 7   # 0 = near bank, ROWS - 1 = far bank
## Bright enough to stand out from the water on every look (#614).
const WOOD := Color("d6a26c")
const BANK := Color("6b4a33")

var col := 3
var row := 0
var lanes: Array = []   # per row: {dir, speed, items: [x start, width]}
var _held := Vector2.ZERO   # the arrow under a finger
var _bot_wait := 0.0
var _bot_down := false
var _best := 0
var _wait := 0.0
var _hurt := 0.0


func cell() -> float:
	return side / COLS


func _start() -> void:
	_new_river()


func _new_river() -> void:
	lanes.clear()
	for r in ROWS:
		var lane := {"dir": 1.0 if rng.randf() < 0.5 else -1.0, "speed": 0.0, "items": []}
		if r > 0 and r < ROWS - 1:
			lane.speed = num("speed", 26.0) * rng.randf_range(0.7, 1.3)
			var x := rng.randf_range(0, side)
			while x < side * 2.0:
				var w := cell() * rng.randi_range(1, 2 + int(difficulty > 0.6))
				lane.items.append([x, w])
				x += w + cell() * rng.randf_range(num("space", 2.4) * 0.8, num("space", 2.4) * 1.5)
		lanes.append(lane)
	row = 0
	col = COLS / 2
	_best = 0


## Where on the river the items of a row are (they wrap round).
func _blocked(r: int, x: float, ahead := 0.0) -> bool:
	if r <= 0 or r >= ROWS - 1:
		return false
	var lane: Dictionary = lanes[r]
	var span := side * 2.0
	for it in lane.items:
		var start := fposmod(it[0] + lane.dir * lane.speed * ahead, span)
		for shift in [0.0, -span]:
			var a: float = start + shift
			if x + cell() * 0.35 > a and x - cell() * 0.35 < a + it[1]:
				return true
	return false


func col_x(c: int) -> float:
	return (c + 0.5) * cell()


func row_y(r: int) -> float:
	return side - (r + 0.5) * cell()


func dpad() -> bool:
	return true


func held_arrow() -> Vector2:
	return _held


func _step(delta: float, fingers: Dictionary) -> float:
	var out := 0.0
	# One hop for each arrow pressed (only the arrows count, never the box).
	var band := FightCatalog.box_gap()
	var now := Vector2.ZERO
	for p in fingers.values():
		var dir := dpad_at(p, band)
		if dir != Vector2.ZERO:
			now = dir
	var moves: Array = []
	if now != Vector2.ZERO and now != _held:
		# The pad's y runs down the screen: the up arrow is forward.
		moves.append(Vector2i(roundi(now.x), -roundi(now.y)))
	_held = now
	for d in moves:
		var nr := row
		var nc := col
		match d:
			Vector2i(0, 1):
				nr += 1
			Vector2i(0, -1):
				nr -= 1
			Vector2i.LEFT:
				nc -= 1
			Vector2i.RIGHT:
				nc += 1
		row = clampi(nr, 0, ROWS - 1)
		col = clampi(nc, 0, COLS - 1)
		_wait = 0.0
		sfx("tick")
		if row > _best:
			_best = row
			if row == ROWS - 1:
				out += num("fill", 0.06) * 3.0
				judge(1.0, 3.0)
				pop(Vector2(col_x(col), row_y(row)), tr("Across!"), GOLD)
				sfx("hit")
				_new_river()
			else:
				out += num("fill", 0.06)
				judge(1.0)
	for lane in lanes:
		for it in lane.items:
			it[0] = fposmod(it[0] + lane.dir * lane.speed * delta, side * 2.0)
	_hurt = maxf(_hurt - delta, 0.0)
	if _hurt <= 0.0 and _blocked(row, col_x(col)):
		_hurt = 0.8
		out -= num("drain", 0.1)
		judge(0.0)
		pop(Vector2(col_x(col), row_y(row)), tr("Bump!"), RED)
		sfx("miss")
		row = maxi(row - 1, 0)
	_wait += delta
	if _wait > num("patience", 3.0):
		out -= num("drain", 0.1) * 0.4 * delta
		cue = tr("The current pulls: keep going!")
	else:
		cue = ""
	return out


func has_autoplay() -> bool:
	return true


## The CPU presses an arrow for a frame, then waits BOT_STEP before its next
## move (#592; Deovandski: "The demo player is playing the game too fast.
## Slow that down by 50%": it used to move about every 0.075 s).
func autoplay(delta: float) -> Dictionary:
	if _bot_down:
		_bot_down = false
		return {"fingers": {}}
	_bot_wait -= delta
	if _bot_wait > 0.0 or _hurt > 0.5:
		return {"fingers": {}}
	_bot_wait = BOT_STEP
	var move := _plan()
	if move == Vector2i.ZERO:
		return {"fingers": {}}
	_bot_down = true
	return {"fingers": {0: dpad_spot(Vector2(move), FightCatalog.box_gap())}}


## Looks a few seconds ahead, one move every BOT_STEP, for the safe way that
## gets furthest across soonest, and returns its first move.
const BOT_STEP := 0.15
const BOT_STEPS := 30


func _plan() -> Vector2i:
	var moves := [Vector2i.ZERO, Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN]
	var layer := {Vector2i(col, row): Vector2i.ZERO}   # cell -> first move
	var best_row := -1
	var best_move := Vector2i.ZERO
	for k in BOT_STEPS:
		var next := {}
		for at in layer:
			for m in moves:
				var c: Vector2i = at + Vector2i(m.x, -m.y)
				if c.x < 0 or c.x >= COLS or c.y < 0 or c.y >= ROWS or next.has(c):
					continue
				if not _safe(c, k * BOT_STEP):
					continue
				next[c] = m if k == 0 else layer[at]
				if c.y > best_row:
					best_row = c.y
					best_move = next[c]
		if next.is_empty():
			break
		layer = next
		if best_row == ROWS - 1:
			break
	return best_move


## Whether cell `c` stays clear from `t` until a little after the next move.
func _safe(c: Vector2i, t: float) -> bool:
	for i in 6:
		if _blocked(c.y, col_x(c.x), t + i * BOT_STEP * 0.3):
			return false
	return true


func _draw_pad(canvas: CanvasItem, _shadow: bool) -> void:
	# The river is the box's own water and the driftwood stands out from it
	# by brightness, so every look (#576) shows the banks, the rows and the
	# wood apart (#614: on a glowing look the old dark blues, browns and
	# greens all came out the same, and the river looked empty).
	var c := cell()
	canvas.draw_rect(Rect2(0, side - c, side, c), BANK)                   # near bank
	canvas.draw_rect(Rect2(0, 0, side, c), BANK)                          # far bank
	for r in range(1, ROWS):
		var edge := side - r * c
		canvas.draw_line(Vector2(0, edge), Vector2(side, edge), Color(WHITE, 0.25), 1.0)
	for r in range(1, ROWS - 1):
		var y := side - (r + 1) * c
		var lane: Dictionary = lanes[r]
		for k in 3:
			var x := fposmod(time * lane.speed * lane.dir + k * 50.0, side + 10.0) - 5.0
			canvas.draw_line(Vector2(x, y + c / 2.0), Vector2(x + 5.0 * lane.dir, y + c / 2.0), Color(1, 1, 1, 0.15), 1.0)
		for it in lane.items:
			for shift in [0.0, -side * 2.0]:
				var rect := Rect2(it[0] + shift, y + 2.0, it[1], c - 4.0)
				if rect.end.x > 0 and rect.position.x < side:
					canvas.draw_rect(rect, WOOD)
					canvas.draw_rect(rect, WOOD.darkened(0.35), false, 1.0)
	var body := GOLD if _hurt <= 0.0 or fmod(time, 0.15) < 0.08 else Color(RED, 0.6)
	var p := Vector2(col_x(col), row_y(row))
	if not draw_hero(canvas, p, false, _hurt > 0.0 and fmod(time, 0.15) >= 0.08):
		_draw_fish(canvas, p, c, body)


func _draw_fish(canvas: CanvasItem, p: Vector2, c: float, body: Color) -> void:
	canvas.draw_circle(p, c * 0.3, body)
	canvas.draw_colored_polygon(PackedVector2Array([p + Vector2(0, c * 0.25), p + Vector2(-3, c * 0.45), p + Vector2(3, c * 0.45)]), body.darkened(0.2))
