extends FightMode
## River Run (issue #168, a lane runner like Subway Surfers; chapter 11):
## the hooked fish bolts downriver and the river rushes at you from the top
## of the box. Swipe left or right to change lane, up to lift the line over a
## log, down to drop it under a branch. Swipes count mid-move and mid-jump.
## Bubbles are slack in the line: swim through them.
##
## Rocks, logs and branches passed cleanly fill the meter; bubbles fill a
## little; a snag drains it (no game over, the fish runs on).

const PLAYER_Y := 0.82
const AIR_TIME := 0.6

var lane := 1
var obstacles: Array = []   # {lane, y, kind ("rock", "log", "branch", "bubble"), done}
var swipe := Swipe.new()
var _x := 0.0
var _air := 0.0     # > 0: over a log
var _duck := 0.0    # > 0: under a branch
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


func _step(delta: float, fingers: Dictionary) -> float:
	var out := 0.0
	for d in swipe.step(time, fingers):
		match d:
			Vector2i.LEFT:
				lane = maxi(lane - 1, 0)
			Vector2i.RIGHT:
				lane = mini(lane + 1, lanes() - 1)
			Vector2i.UP:
				if _air <= 0.0:
					_air = AIR_TIME
					_duck = 0.0
					sfx("tick")
			Vector2i.DOWN:
				if _duck <= 0.0:
					_duck = AIR_TIME
					_air = 0.0
					sfx("tock")
	swipe.taps.clear()
	lane = mini(lane, lanes() - 1)
	_x = move_toward(_x, lane_x(lane), delta * side * 3.0)
	_air = maxf(_air - delta, 0.0)
	_duck = maxf(_duck - delta, 0.0)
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
				pop(Vector2(_x, py - 8.0), "+", CYAN)
				sfx("hit")
			"rock", "log", "branch":
				var safe: bool = (o.kind == "log" and _air > 0.0) or (o.kind == "branch" and _duck > 0.0)
				if safe:
					pop(Vector2(_x, py - 8.0), tr("Nice!"), GREEN)
				else:
					_rows[o.row].hit = true
					out -= num("drain", 0.1)
					judge(0.0)
					_hurt = 0.5
					pop(Vector2(_x, py - 8.0), tr("Snag!"), RED)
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
		kinds = ["log"] if rng.randf() < 0.5 else ["branch"]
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
		# A log or branch across the whole river: jump it or duck it.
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
		if o.kind == "branch" and _duck <= 0.0 and py - o.y < lookahead * 0.6:
			_queue(Vector2(0, 16))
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


func _draw_pad(canvas: CanvasItem, _shadow: bool) -> void:
	var n := lanes()
	var w := side / n
	# Banks and the lanes' current.
	for i in range(1, n):
		for k in 6:
			var y := fposmod(time * num("speed", 70.0) + k * 22.0, side + 20.0) - 10.0
			canvas.draw_line(Vector2(w * i, y), Vector2(w * i, y + 8.0), Color(1, 1, 1, 0.12), 1.0)
	for o in obstacles:
		var x := lane_x(int(o.lane))
		match str(o.kind):
			"rock":
				canvas.draw_circle(Vector2(x, o.y), w * 0.3, Color("5a6988"))
				canvas.draw_circle(Vector2(x - 2, o.y - 2), w * 0.12, Color("8b9bb4"))
			"log":
				canvas.draw_rect(Rect2(x - w / 2.0 + 1.0, o.y - 3.0, w - 2.0, 6.0), Color("8f563b"))
				canvas.draw_line(Vector2(x - w / 2.0 + 3.0, o.y), Vector2(x + w / 2.0 - 3.0, o.y), Color("663931"), 1.0)
			"branch":
				canvas.draw_line(Vector2(x - w / 2.0, o.y), Vector2(x + w / 2.0, o.y - 2.0), Color("3e8948"), 2.0)
				canvas.draw_circle(Vector2(x, o.y - 3.0), 2.0, Color("63c74d"))
			"bubble":
				ring(canvas, Vector2(x, o.y), 3.0, CYAN)
	var py := side * PLAYER_Y - (6.0 * sin(PI * (1.0 - _air / AIR_TIME)) if _air > 0.0 else 0.0)
	var scale := 1.3 if _air > 0.0 else (0.7 if _duck > 0.0 else 1.0)
	var body := Color("feae34") if _hurt <= 0.0 or fmod(time, 0.15) < 0.08 else Color(RED, 0.6)
	if not draw_hero(canvas, Vector2(_x, py + 3.0 * scale), false, _hurt > 0.0 and fmod(time, 0.15) >= 0.08, scale):
		canvas.draw_colored_polygon(PackedVector2Array([Vector2(_x, py + 7.0 * scale), Vector2(_x - 3.0 * scale, py + 11.0 * scale), Vector2(_x + 3.0 * scale, py + 11.0 * scale)]), body.darkened(0.2))
		canvas.draw_circle(Vector2(_x, py), 4.0 * scale, body)
	if _air > 0.0:
		FightMode.text(canvas, Vector2(_x, py - 10.0), "^", WHITE)
	elif _duck > 0.0:
		FightMode.text(canvas, Vector2(_x, py - 8.0), "v", WHITE)
