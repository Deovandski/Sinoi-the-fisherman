extends FightMode
## Wake Trail, the snake game (issue #588; Deovandski, 2026-12-12: "you are
## controlling the fish itself and you need to go around and eat stuff,
## basically the snake minigame"). It replaced the 2026-12-02 design, where a
## finger followed the fish's wake like a wire loop (that one's in the white
## paper's record).
##
## The fish swims a grid, a cell at a time, and its wake trails behind it:
## the wake is its body. Steer it with the four arrows under the box (the only
## thing a finger can press; a controller's stick or d-pad and the arrow keys
## press the same arrows). Baited hooks drop in; eating the bait fills the
## meter and makes the wake longer. Biting its own wake drains the meter and
## cuts the wake there. The meter also drains slowly while it swims, so keep
## eating.
##
## Bait since Deovandski's playtest of 2026-12-22 ("We need to switch to "eat
## the bait" and have a hook with a small bait on it instead of an apple"): it
## was "food", a gold ball with a stalk. `food` is the bait's cell.
##
## #612 (Deovandski): "give 25% more points" ('fill' up by a quarter), "allow
## the fish to cross boundaries all loop back on the other side of the
## screen" (no more bumps at the edge: it swims out one side and in the
## other), and "the fish tail wake should reset when they catch the fish, or
## the current fish is lost" (fish_ended(): a fresh, short wake for the next
## fish).
##
## Drawn as one triangle list a frame (TriBatch), not shape by shape: the old
## wake's hundreds of circles a frame stuttered on a phone (#588).

const START_LENGTH := 3

## The grid, cells across (and down).
var cells := 12
## The fish's head, then its wake, head first (grid cells).
var body: Array[Vector2i] = []
var facing := Vector2i.RIGHT
## Turns asked for, not yet made (two at most, so a quick left-then-up works).
var turns: Array[Vector2i] = []
var food := Vector2i(-1, -1)
var grow := 0
var eaten := 0
var crashes := 0
var _tick := 0.0
var _held := Vector2.ZERO
var _crash_flash := 0.0
var _batch := TriBatch.new()


func dpad() -> bool:
	return true


func held_arrow() -> Vector2:
	return _held


func cell_px() -> float:
	return side / float(cells)


func _start() -> void:
	cells = clampi(roundi(num("grid", 12.0)), 6, 24)
	var mid := Vector2i(cells / 2, cells / 2)
	body.clear()
	for i in START_LENGTH:
		body.append(mid - Vector2i(i, 0))
	facing = Vector2i.RIGHT
	_place_food()


func _step(delta: float, fingers: Dictionary) -> float:
	# The arrow under a finger (only the arrows count, never the box).
	var band := FightCatalog.box_gap()
	var now := Vector2.ZERO
	for p in fingers.values():
		var dir := dpad_at(p, band)
		if dir != Vector2.ZERO:
			now = dir
	if now != Vector2.ZERO and now != _held:
		_ask(Vector2i(roundi(now.x), roundi(now.y)))
	_held = now
	_crash_flash = maxf(_crash_flash - delta, 0.0)
	var out := -num("drain", 0.02) * delta
	_tick += delta
	var every := num("tick", 0.2)
	while _tick >= every:
		_tick -= every
		out += _move()
	cue = tr("Eat the bait") if eaten == 0 else ""
	return out


## Queues a turn; reversing straight into the wake is ignored.
func _ask(dir: Vector2i) -> void:
	var last: Vector2i = turns.back() if not turns.is_empty() else facing
	if dir == last or dir == -last:
		return
	if turns.size() < 2:
		turns.append(dir)


## One cell forward. Returns the meter change.
func _move() -> float:
	if not turns.is_empty():
		facing = turns.pop_front()
	# Out one side, in the other (#612).
	var next := _wrap(body[0] + facing)
	var bite := body.find(next)
	if bite > 0 and bite < body.size() - (0 if grow > 0 else 1):
		# Its own wake: cut there.
		body.resize(bite)
		_crash()
		_advance(next)
		return -num("crash", 0.1)
	_advance(next)
	if next == food:
		eaten += 1
		grow += roundi(num("grow", 2.0))
		judge(1.0)
		pop(_px(next) - Vector2(0, 6), "+", _signal(GREEN))
		_place_food()
		return num("fill", 0.12)
	judge(1.0, 0.2)
	return 0.0


func _advance(next: Vector2i) -> void:
	body.push_front(next)
	if grow > 0:
		grow -= 1
	else:
		body.pop_back()


func _crash() -> void:
	crashes += 1
	_crash_flash = 0.35
	judge(0.0)
	pop(_px(body[0]) - Vector2(0, 6), tr("Snag!"), RED)


func _signal(c: Color) -> Color:
	return c


func _inside(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < cells and c.y < cells


## A cell past the edge comes back on the other side (#612).
func _wrap(c: Vector2i) -> Vector2i:
	return Vector2i(posmod(c.x, cells), posmod(c.y, cells))


## The fish on the line was caught or got away (#612): the next one starts
## with a fresh, short wake and new food.
func fish_ended() -> void:
	_start()
	turns.clear()
	grow = 0
	_tick = 0.0


## The way (not back) with the most open water ahead.
func _roomiest() -> Vector2i:
	var best := facing
	var best_run := -1
	for dir in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
		if dir == -facing:
			continue
		var run := 0
		var c: Vector2i = _wrap(body[0] + dir)
		while run < cells and not body.has(c):
			run += 1
			c = _wrap(c + dir)
		if run > best_run:
			best_run = run
			best = dir
	return best


func _place_food() -> void:
	var free: Array[Vector2i] = []
	for y in cells:
		for x in cells:
			var c := Vector2i(x, y)
			if not body.has(c):
				free.append(c)
	food = free[rng.randi_range(0, free.size() - 1)] if not free.is_empty() else Vector2i(-1, -1)


## A cell's middle, in pad space.
func _px(c: Vector2i) -> Vector2:
	return (Vector2(c) + Vector2(0.5, 0.5)) * cell_px()


func _draw_pad(canvas: CanvasItem, shadow: bool) -> void:
	if not shadow or body.is_empty():
		return
	var cp := cell_px()
	var b := _batch
	# The grid, faintly: a dot at every crossing.
	for y in range(1, cells):
		for x in range(1, cells):
			b.add_rect(Rect2(Vector2(x, y) * cp, Vector2.ONE), Color("1f4560"))
	if food.x >= 0:
		_add_hook(b, _px(food) + Vector2(0, roundf(sin(time * 6.0) * 0.8)))
	# The wake, tail first so the newer cells lie on top, fading to the tail.
	var wake := Color("2a8fb5")
	var n := body.size()
	for i in range(n - 1, 0, -1):
		var c := _px(body[i])
		var fade := 1.0 - float(i) / float(maxi(n, 2)) * 0.6
		var col := FightStage.BOX_WATER.lerp(wake, fade)
		var r := cp * (0.42 - 0.12 * float(i) / float(maxi(n, 2)))
		# A bridge to the next cell, so the wake reads as one band (none
		# across the box where it wraps round the edge, #612).
		var to := _px(body[i - 1])
		var box := Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0)
		if (body[i] - body[i - 1]).length_squared() <= 1:
			var mid := (c + to) / 2.0
			box = Rect2(mid - Vector2(r, r), Vector2(r, r) * 2.0).merge(box)
		b.add_rect(box, col)
	# The fish: the head, gold, red while it's just been snagged.
	var head := _px(body[0])
	var face := Vector2(facing)
	var colour := RED if _crash_flash > 0.0 else GOLD
	b.add_disc(head, cp * 0.45, colour, 12)
	var tail := head - face * cp * 0.45
	b.add_poly(PackedVector2Array([tail, tail - face * cp * 0.4 + face.orthogonal() * cp * 0.3, tail - face * cp * 0.4 - face.orthogonal() * cp * 0.3]), colour)
	b.add_rect(Rect2(head + face * cp * 0.15 + face.orthogonal() * cp * 0.15 - Vector2.ONE * 0.5, Vector2.ONE * 1.5), FightStage.BOX_WATER)
	b.draw(canvas)


## The bait: a white hook hanging from its line, with a gold bait on its bend.
## At least 9 x 15 pixels, so it reads as a hook at 1x: a little taller than a
## small cell, and kept inside the box at its edges.
func _add_hook(b: TriBatch, at: Vector2) -> void:
	var u := maxf(floorf(cell_px() / 14.0), 1.0)
	var o := at.round() - Vector2(4.0, 5.0) * u
	o = o.clamp(Vector2(0.0, 2.0) * u, Vector2(side, side) - Vector2(8.0, 13.0) * u)
	b.add_rect(Rect2(o + Vector2(6, -2) * u, Vector2(1, 2) * u), WHITE)    # the line
	b.add_rect(Rect2(o + Vector2(5, 0) * u, Vector2(3, 2) * u), WHITE)     # the eye
	b.add_rect(Rect2(o + Vector2(6, 2) * u, Vector2(2, 8) * u), WHITE)     # the shank
	b.add_rect(Rect2(o + Vector2(1, 9) * u, Vector2(6, 2) * u), WHITE)     # the bend
	b.add_rect(Rect2(o + Vector2(0, 4) * u, Vector2(2, 6) * u), WHITE)     # up to the point
	b.add_rect(Rect2(o + Vector2(2, 5) * u, Vector2(1, 1) * u), WHITE)     # its barb
	b.add_disc(o + Vector2(3.5, 10.0) * u, 2.8 * u, GOLD, 8)               # the bait


## A good player (issue #333): heads for the food the short way round,
## steering clear of the wake.
func has_autoplay() -> bool:
	return true


func autoplay(_delta: float) -> Dictionary:
	var dir := _bot_way()
	if dir == Vector2i.ZERO or dir == facing:
		return {"fingers": {}}
	return {"fingers": {0: dpad_spot(Vector2(dir), FightCatalog.box_gap())}}


## The first step of the shortest safe path to the food (a search over the
## grid), else the way with the most room.
func _bot_way() -> Vector2i:
	if body.is_empty():
		return Vector2i.ZERO
	var start: Vector2i = body[0]
	var first := {start: Vector2i.ZERO}   # each cell: the first step that led there
	var queue: Array[Vector2i] = [start]
	var blocked := {}
	for i in range(0, body.size() - 1):
		blocked[body[i]] = true
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		if c == food:
			return first[c]
		for dir in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
			var nxt: Vector2i = _wrap(c + dir)   # round the edges too (#612)
			if not blocked.has(nxt) and not first.has(nxt):
				if c == start and dir == -facing:
					continue
				first[nxt] = dir if c == start else first[c]
				queue.append(nxt)
	return _roomiest()
