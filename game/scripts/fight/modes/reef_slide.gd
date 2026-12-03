extends FightMode
## Reef Slide (issue #168, Tomb of the Mask style; chapter 11): the fish is
## in a little reef maze. Swipe a direction and it slides until it hits a
## wall; you can swipe the next way before it stops. Pick up pearls on the
## way and reach the hook. The tide drains the meter slowly the whole time.

const N := 7

var walls := []          # N x N bools, true = coral
var pearls := {}         # Vector2i -> true
var exit_cell := Vector2i.ZERO
var fish := Vector2i.ZERO
var _pos := Vector2.ZERO # drawn position (cells), slides toward `fish`
var _queued := Vector2i.ZERO
var _moving := false
var swipe := Swipe.new()
var _bot := []


func cell() -> float:
	return side / N


func _start() -> void:
	_new_maze()


func _new_maze() -> void:
	for attempt in 50:
		walls = []
		for y in N:
			var row := []
			for x in N:
				row.append(rng.randf() < num("walls", 0.3))
			walls.append(row)
		fish = Vector2i(rng.randi_range(0, N - 1), N - 1)
		exit_cell = Vector2i(rng.randi_range(0, N - 1), 0)
		walls[fish.y][fish.x] = false
		walls[exit_cell.y][exit_cell.x] = false
		if _path(fish, exit_cell).size() >= 2:
			break
	pearls.clear()
	for k in 4:
		var c := Vector2i(rng.randi_range(0, N - 1), rng.randi_range(0, N - 1))
		if not walls[c.y][c.x] and c != fish:
			pearls[c] = true
	_pos = Vector2(fish)
	_moving = false


func _open(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < N and c.y < N and not walls[c.y][c.x]


func _slide_end(from: Vector2i, d: Vector2i) -> Vector2i:
	var c := from
	while _open(c + d):
		c += d
		if c == exit_cell:
			break
	return c


## The swipes from `from` to `to` (breadth-first over slides), [] if none.
func _path(from: Vector2i, to: Vector2i) -> Array:
	var seen := {from: []}
	var queue := [from]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		if c == to:
			return seen[c] + [Vector2i.ZERO]
		for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var e := _slide_end(c, d)
			if not seen.has(e):
				seen[e] = seen[c] + [d]
				queue.append(e)
	return []


func touch(index: int, at: Vector2, pressed: bool) -> float:
	swipe.touch(index, at, pressed)
	return 0.0


func _step(delta: float, fingers: Dictionary) -> float:
	var out := -num("tide", 0.02) * delta
	for d in swipe.step(time, fingers):
		_queued = d
	swipe.taps.clear()
	if not _moving and _queued != Vector2i.ZERO:
		var end := _slide_end(fish, _queued)
		_queued = Vector2i.ZERO
		if end != fish:
			fish = end
			_moving = true
			sfx("tick")
	if _moving:
		var target := Vector2(fish)
		var before := Vector2i(_pos.round())
		_pos = _pos.move_toward(target, delta * num("slide", 14.0))
		var now := Vector2i(_pos.round())
		if now != before and pearls.has(now):
			pearls.erase(now)
			out += num("pearl", 0.04)
			judge(1.0)
			pop(_draw_at(now), "+", CYAN)
			sfx("hit")
		if _pos.is_equal_approx(target):
			_moving = false
			if fish == exit_cell:
				out += num("fill", 0.18)
				judge(1.0, 2.0)
				pop(_draw_at(fish), tr("Hooked!"), GOLD)
				sfx("hit")
				_new_maze()
	return out


func _draw_at(c: Vector2i) -> Vector2:
	return (Vector2(c) + Vector2(0.5, 0.5)) * cell()


func has_autoplay() -> bool:
	return true


func autoplay(_delta: float) -> Dictionary:
	if not _bot.is_empty():
		var s: Array = _bot.pop_front()
		return {"touches": [s]} if s.size() == 3 else {"fingers": {0: s[0]}}
	if _moving:
		return {}
	var path := _path(fish, exit_cell)
	if path.size() >= 2:
		var d: Vector2i = path[0]
		var from := center()
		var move := Vector2(d) * 16.0
		_bot = [[0, from, true], [from + move * 0.5], [from + move], [0, from + move, false]]
	return {}


func _draw_pad(canvas: CanvasItem, _shadow: bool) -> void:
	var c := cell()
	for y in N:
		for x in N:
			if walls[y][x]:
				canvas.draw_rect(Rect2(x * c + 1, y * c + 1, c - 2, c - 2), Color("c28569"))
				canvas.draw_rect(Rect2(x * c + 1, y * c + 1, c - 2, 3), Color("e8b796"))
	for p in pearls:
		canvas.draw_circle(_draw_at(p), 2.0, WHITE)
	var e := _draw_at(exit_cell)
	canvas.draw_arc(e + Vector2(0, -1), 3.5, 0.0, PI, 8, GOLD, 1.5)
	canvas.draw_line(e + Vector2(3.5, -1), e + Vector2(3.5, -6), GOLD, 1.0)
	var fp := (_pos + Vector2(0.5, 0.5)) * c
	canvas.draw_circle(fp, c * 0.3, Color("feae34"))
	canvas.draw_circle(fp + Vector2(1.5, -1), 0.8, Color("181425"))
