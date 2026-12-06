extends FightMode
## Beat Notes: a rhythm mode in the spirit of osu! and Project Diva (mechanics
## only). Numbered circles appear ahead of time with a ring that closes on
## the beat; tap when it meets the circle. Drag notes are tapped, then held
## while following a ball along a path (osu!'s sliders, Ouendan's phrase
## markers). A metronome ticks the beat. The chart is endless and generated
## a bar at a time, starting sparse and adding drags and half-beats as the
## fight goes on (`ramp_time`).
##
## Timing windows follow osu!'s shape (perfect / good / ok, misses outside),
## sized wider than osu! defaults because phone touch latency varies.
##
## Groups (issue #364): the numbers start again at 1 with each bar, as osu!'s
## "new combo" and Elite Beat Agents' marker groups do. Each group has its own
## colour, and dots lead from one circle to the next in it, so "1, 2, 3"
## reads as an order. The number that keeps going up is the hits-in-a-row
## counter in the pad's corner, which a miss resets.

## The groups' colours, in turn (osu!'s combo colours): pink, orange, purple, green.
const GROUP_COLORS := [Color(0.94, 0.28, 0.44), Color(0.95, 0.55, 0.16), Color(0.55, 0.36, 0.86), Color(0.2, 0.68, 0.38)]

const PATTERNS := {
	"sparse": [[0.0, "tap"], [2.0, "tap"]],
	"quarters": [[0.0, "tap"], [1.0, "tap"], [2.0, "tap"], [3.0, "tap"]],
	"drag": [[0.0, "tap"], [1.0, "tap"], [2.0, "drag", 1.0]],
	"long_drag": [[0.0, "drag", 2.0], [2.5, "tap"], [3.0, "tap"]],
	"eighths": [[0.0, "tap"], [1.0, "tap"], [1.5, "tap"], [2.0, "tap"], [3.0, "tap"]],
}

var notes: Array[Dictionary] = []
var _beat := 0.625
var _origin := 2.0
var _generated_until := 0.0
var _last_pos := Vector2.ZERO
var _last_dir := 0.0
var _last_beat_index := -1000
var _group := 0
## Hits in a row (osu!'s combo): up with every hit, back to 0 on a miss.
var streak := 0


func _start() -> void:
	_beat = 60.0 / num("bpm", 96.0)
	_origin = num("preempt", 1.2) + 0.8
	_generated_until = _origin
	_last_pos = center()
	_last_dir = rng.randf() * TAU
	_generate()


func max_fingers() -> int:
	return 2


## The next note still waiting to be hit (tests use it).
func next_note() -> Dictionary:
	for n in notes:
		if n.state == "wait":
			return n
	return {}


func _now() -> float:
	return time - num("offset_ms", 0.0) / 1000.0


func _step(delta: float, fingers: Dictionary) -> float:
	_generate()
	var change := 0.0
	var now := _now()
	# Metronome.
	var beat_index := floori((time - _origin) / _beat)
	if beat_index != _last_beat_index:
		_last_beat_index = beat_index
		sfx("tock" if posmod(beat_index, 4) == 0 else "tick")
	for n in notes:
		if n.state == "wait" and now > n.t + num("ok", 0.18):
			n.state = "done"
			change -= _miss(n.pos, tr("Miss"))
		elif n.state == "held":
			change += _follow(n, now, delta, fingers)
	notes = notes.filter(func(n): return not (n.state == "done" and now > n.t + n.dur + 0.4))
	cue = ""
	for n in notes:
		if n.state == "held":
			cue = tr("Follow the ball")
	return change


func _follow(n: Dictionary, now: float, delta: float, fingers: Dictionary) -> float:
	var u: float = (now - n.t) / n.dur
	var change := 0.0
	if not fingers.has(n.finger):
		return 0.0
	var ball := _path(n, minf(u, 1.0))
	if fingers[n.finger].distance_to(ball) > num("follow", 16.0):
		n.off += delta
		if n.off > 0.15:
			n.state = "done"
			return -_miss(ball, tr("Break"), num("break", 0.06))
	else:
		n.off = 0.0
	# Ticks every half beat while following.
	var ticks_due := floori(minf(u, 1.0) * n.dur / (_beat / 2.0))
	while n.ticks < ticks_due:
		n.ticks += 1
		judge(1.0, 0.25)
		change += num("tick", 0.01)
	if u >= 1.0:
		n.state = "done"
		judge(1.0)
		pop(ball, tr("OK"), GREEN)
		sfx("hit")
		change += num("gain", 0.05) * 0.6
	return change


func touch(index: int, at: Vector2, pressed: bool) -> float:
	var now := _now()
	if not pressed:
		for n in notes:
			if n.state == "held" and n.finger == index:
				n.state = "done"
				var u: float = (now - n.t) / n.dur
				if u < 0.85:
					return -_miss(_path(n, clampf(u, 0.0, 1.0)), tr("Break"), num("break", 0.06))
				judge(1.0)
				pop(n.end, tr("OK"), GREEN)
				return num("gain", 0.05) * 0.6
		return 0.0
	# The circle that's due soonest among those in reach (issue #255: a tap
	# out of number order hits the circle it's on, not the next one in line).
	var reach := num("radius", 10.0) + 6.0
	var n: Dictionary = {}
	for c in notes:
		if c.state != "wait" or absf(now - c.t) > num("early", 0.35) or at.distance_to(c.pos) > reach:
			continue
		if n.is_empty() or absf(now - c.t) < absf(now - n.t):
			n = c
	if not n.is_empty():
		var error: float = now - n.t
		if error < -num("ok", 0.18):
			n.state = "done"
			return -_miss(n.pos, tr("Early"))
		var grade := 1.0
		var label := tr("Perfect")
		if absf(error) > num("good", 0.12):
			grade = 0.33
			label = tr("OK")
		elif absf(error) > num("perfect", 0.06):
			grade = 0.66
			label = tr("Good")
		judge(grade)
		streak += 1
		pop(n.pos, label, GREEN if grade == 1.0 else GOLD)
		sfx("hit")
		if n.kind == "drag":
			n.state = "held"
			n.finger = index
		else:
			n.state = "done"
		return num("gain", 0.05) * grade
	return 0.0


func _miss(at: Vector2, label: String, cost := -1.0) -> float:
	judge(0.0)
	streak = 0
	pop(at, label, RED)
	sfx("miss")
	return num("miss", 0.08) if cost < 0.0 else cost


# --- Chart generation --------------------------------------------------------

func _generate() -> void:
	while _generated_until < time + num("preempt", 1.2) + _beat * 8.0:
		var level := time / num("ramp_time", 20.0)
		var choices := ["sparse", "quarters", "quarters"]
		if level >= 1.0:
			choices += ["drag", "long_drag"]
		if level >= 1.6:
			choices += ["eighths"]
		var pattern: Array = PATTERNS[choices[rng.randi() % choices.size()]]
		var number := 1
		_group += 1
		var last_t := _generated_until - _beat
		for item in pattern:
			var t: float = _generated_until + float(item[0]) * _beat
			notes.append(_make_note(t, t - last_t, item, number))
			last_t = t + (float(item[2]) * _beat if item.size() > 2 else 0.0)
			number += 1
		_generated_until += _beat * 4.0


func _make_note(t: float, gap: float, item: Array, number: int) -> Dictionary:
	var margin := num("radius", 10.0) + 4.0
	var distance := clampf(14.0 + 24.0 * gap / _beat, 16.0, 48.0)
	var pos := _last_pos
	for _i in 8:
		_last_dir += rng.randf_range(-1.1, 1.1)
		pos = _last_pos + Vector2.from_angle(_last_dir) * distance
		if pos == clamp_in_pad(pos, margin):
			break
		_last_dir += PI
	pos = clamp_in_pad(pos, margin)
	var note := {"t": t, "kind": item[1], "pos": pos, "end": pos, "ctrl": pos, "dur": 0.0,
		"number": number, "group": _group, "state": "wait", "finger": -1, "ticks": 0, "off": 0.0}
	if item[1] == "drag":
		note.dur = float(item[2]) * _beat
		var length := rng.randf_range(30.0, 50.0) * (1.0 + 0.3 * (float(item[2]) - 1.0))
		var end := pos
		for _i in 8:
			end = pos + Vector2.from_angle(_last_dir + rng.randf_range(-0.8, 0.8)) * length
			if end == clamp_in_pad(end, margin):
				break
			_last_dir += PI / 2.0
		end = clamp_in_pad(end, margin)
		var bend := (end - pos).orthogonal().normalized() * rng.randf_range(-14.0, 14.0)
		note.end = end
		note.ctrl = clamp_in_pad((pos + end) / 2.0 + bend, margin)
		_last_dir = (end - pos).angle()
		pos = end
	_last_pos = pos
	return note


func _path(n: Dictionary, u: float) -> Vector2:
	var a: Vector2 = n.pos.lerp(n.ctrl, u)
	var b: Vector2 = n.ctrl.lerp(n.end, u)
	return a.lerp(b, u)


# --- Drawing -------------------------------------------------------------------

func _draw_pad(canvas: CanvasItem, shadow: bool) -> void:
	var now := _now()
	var r := num("radius", 10.0)
	var preempt := num("preempt", 1.2)
	for i in range(notes.size() - 1, -1, -1):
		var n: Dictionary = notes[i]
		if n.state == "done" or now < n.t - preempt:
			continue
		var fade := clampf((now - (n.t - preempt)) / (preempt / 3.0), 0.0, 1.0)
		var tint: Color = GROUP_COLORS[int(n.group) % GROUP_COLORS.size()]
		if shadow and i + 1 < notes.size():
			_draw_dots(canvas, n, notes[i + 1], now, preempt, r)
		if not shadow:
			if n.t - now < 0.6:
				ring(canvas, n.pos, r, Color(FAINT, FAINT.a * fade))
			continue
		if n.kind == "drag":
			var points := PackedVector2Array()
			for k in 13:
				points.append(_path(n, k / 12.0))
			canvas.draw_polyline(points, Color(tint, 0.4 * fade), r * 1.6)
			ring(canvas, n.end, r, Color(1, 1, 1, 0.5 * fade))
		var held: bool = n.state == "held"
		if held:
			var ball := _path(n, clampf((now - n.t) / n.dur, 0.0, 1.0))
			canvas.draw_circle(ball, r * 0.7, GOLD)
			ring(canvas, ball, num("follow", 16.0), Color(1, 1, 1, 0.5))
		else:
			canvas.draw_circle(n.pos, r, Color(tint, 0.8 * fade))
			ring(canvas, n.pos, r, Color(1, 1, 1, fade))
			text(canvas, n.pos, str(n.number), Color(1, 1, 1, fade))
			if now < n.t:
				ring(canvas, n.pos, r * (1.0 + 2.2 * (n.t - now) / preempt), Color(1, 1, 1, 0.8 * fade))
	if shadow:
		_draw_streak(canvas)


## Dots from a circle to the next one in its group (osu!'s follow points),
## shown once the next one is on the pad, gone once this one is hit.
func _draw_dots(canvas: CanvasItem, a: Dictionary, b: Dictionary, now: float, preempt: float, r: float) -> void:
	if a.group != b.group or a.state == "done" or now < b.t - preempt:
		return
	var from: Vector2 = a.end if a.kind == "drag" else a.pos
	var to: Vector2 = b.pos
	var length := from.distance_to(to)
	if length <= r * 2.0 + 4.0:
		return
	var dir := (to - from) / length
	var fade := clampf((now - (b.t - preempt)) / (preempt / 3.0), 0.0, 1.0)
	var d := r + 3.0
	while d < length - r - 2.0:
		canvas.draw_rect(Rect2((from + dir * d).floor(), Vector2.ONE), Color(1, 1, 1, 0.95 * fade))
		d += 4.0


## The hits-in-a-row counter, in the pad's top corner once there are two.
func _draw_streak(canvas: CanvasItem) -> void:
	if streak < 2:
		return
	text(canvas, Vector2(14.0, 8.0), "×%d" % streak, Color(GOLD, 0.95))


## The touch standard (#333): the circles coming due, soonest first, and the
## ball of a drag being followed.
func targets() -> Array:
	var now := _now()
	var r := num("radius", 10.0)
	var out := []
	var due := notes.filter(func(n): return n.state == "wait" and now >= n.t - num("preempt", 1.2))
	due.sort_custom(func(a, b): return a.t < b.t)
	for n in due.slice(0, 2):
		out.append({"at": n.pos, "radius": r})
	for n in notes:
		if n.state == "held":
			out.push_front({"at": _path(n, clampf((now - n.t) / n.dur, 0.0, 1.0)), "radius": num("follow", 16.0)})
	return out


## A good player (issue #333): taps each circle on its beat and follows a
## drag's ball to its end.
var _bot_at := Vector2.INF
var _bot_up := 0.0


func has_autoplay() -> bool:
	return true


func autoplay(_delta: float) -> Dictionary:
	var now := _now()
	for n in notes:
		if n.state == "held":
			var u: float = (now - n.t) / n.dur
			if u >= 1.0:
				_bot_at = Vector2.INF
				return {"touches": [[n.finger, n.end, false]]}
			return {"fingers": {n.finger: _path(n, clampf(u, 0.0, 1.0))}}
	if _bot_at != Vector2.INF:
		if now >= _bot_up:
			var at := _bot_at
			_bot_at = Vector2.INF
			return {"touches": [[0, at, false]]}
		return {"fingers": {0: _bot_at}}
	for n in notes:
		if n.state == "wait" and now >= n.t - 0.01:
			_bot_at = n.pos
			_bot_up = now + (n.dur + 1.0 if n.kind == "drag" else 0.08)
			return {"touches": [[0, n.pos, true]]}
	return {}
