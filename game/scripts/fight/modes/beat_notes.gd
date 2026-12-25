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


## On a controller the circles are face buttons (issue #590; Deovandski: "if
## on a controller, the 'Numbers' becomes Keypad actions. Closer to Project
## Diva"): each circle's number picks A, B, X or Y in turn, drawn in it;
## press that button as its ring closes, wherever the circle is, and hold it
## through a drag while the ball follows its path. Touch plays as before.
func face_buttons() -> bool:
	return true


## The lesson on a controller (#1064): the button of the circle each hand is
## on, remembered once its note is hit.
func pad_lesson(hands: Array) -> Dictionary:
	var lit := []
	for h in hands:
		if not h.down:
			continue
		if not _lesson_buttons.has(h.start):
			var best: Dictionary = {}
			for n in notes:
				if best.is_empty() or (n.pos as Vector2).distance_to(h.start) < (best.pos as Vector2).distance_to(h.start):
					best = n
			_lesson_buttons[h.start] = button_for(int(best.number)) if not best.is_empty() else -1
		lit.append(_lesson_buttons[h.start])
	return {"lit": lit}


var _lesson_buttons := {}


## The face button for a circle numbered `number`.
static func button_for(number: int) -> int:
	return PadInput.FACE[posmod(number - 1, PadInput.FACE.size())]


func face_spot(button: int, index: int) -> Vector2:
	var now := _now()
	for n in notes:
		if n.state == "held" and n.finger == index:
			return _path(n, clampf((now - n.t) / n.dur, 0.0, 1.0))
	var best: Dictionary = {}
	for n in notes:
		if n.state != "wait" or button_for(int(n.number)) != button or absf(now - n.t) > num("early", 0.35):
			continue
		if best.is_empty() or absf(now - n.t) < absf(now - best.t):
			best = n
	return best.pos if not best.is_empty() else Vector2.INF


## The next note still waiting to be hit (tests use it).
func next_note() -> Dictionary:
	for n in notes:
		if n.state == "wait":
			return n
	return {}


func _now() -> float:
	return time - num("offset_ms", 0.0) / 1000.0


## The clock a tap is judged on: the player's Timing offset earlier (#941).
## Drawing keeps _now(), so a late device's circles still close on the beat.
func _tap_now() -> float:
	return _now() - late()


func _step(delta: float, fingers: Dictionary) -> float:
	_generate()
	var change := 0.0
	var now := _tap_now()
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
		pop(ball, tr("OK", "a hit"), GREEN)
		sfx("hit")
		change += num("gain", 0.05) * 0.6
	return change


func touch(index: int, at: Vector2, pressed: bool) -> float:
	var now := _tap_now()
	if not pressed:
		for n in notes:
			if n.state == "held" and n.finger == index:
				n.state = "done"
				var u: float = (now - n.t) / n.dur
				if u < 0.85:
					return -_miss(_path(n, clampf(u, 0.0, 1.0)), tr("Break"), num("break", 0.06))
				judge(1.0)
				pop(n.end, tr("OK", "a hit"), GREEN)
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
			label = tr("OK", "a hit")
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
			var note := _make_note(t, t - last_t, item, number)
			if note.is_empty():
				continue  # no free spot on the pad: a rest instead (issue #369)
			notes.append(note)
			last_t = t + note.dur
			number += 1
		_generated_until += _beat * 4.0


func _make_note(t: float, gap: float, item: Array, number: int) -> Dictionary:
	var r := num("radius", 10.0)
	var margin := r + 4.0
	var dur := float(item[2]) * _beat if item[1] == "drag" else 0.0
	var taken := _taken(t, dur)
	var distance := clampf(14.0 + 24.0 * gap / _beat, 16.0, 48.0)
	# Follow the walk (a step from the last note), but only onto a free spot.
	var pos := Vector2.INF
	for _i in 16:
		_last_dir += rng.randf_range(-1.1, 1.1)
		var p := _last_pos + Vector2.from_angle(_last_dir) * distance
		if p == clamp_in_pad(p, margin) and _clearance(PackedVector2Array([p]), taken) >= _room(r):
			pos = p
			break
		_last_dir += PI
	if pos == Vector2.INF:
		pos = _freest(taken, margin, _last_pos, distance)
		if pos == Vector2.INF:
			return {}
		_last_dir = (pos - _last_pos).angle() if pos != _last_pos else _last_dir
	var note := {"t": t, "kind": item[1], "pos": pos, "end": pos, "ctrl": pos, "dur": dur,
		"number": number, "group": _group, "state": "wait", "finger": -1, "ticks": 0, "off": 0.0}
	if item[1] == "drag" and not _shape_drag(note, taken, margin, r, float(item[2])):
		note.kind = "tap"  # no room for its path: a plain circle instead
		note.dur = 0.0
	if note.kind == "drag":
		_last_dir = (note.end - pos).angle() if note.end != pos else _last_dir
		pos = note.end
	_last_pos = pos
	return note


## Picks a drag's end and bend so its whole path stays clear of the notes on
## the pad at the same time (issue #369). Tries the walk's way first, then
## every way round, then shorter paths. False when no path fits.
func _shape_drag(note: Dictionary, taken: PackedVector2Array, margin: float, r: float, beats: float) -> bool:
	var pos: Vector2 = note.pos
	var length := rng.randf_range(30.0, 50.0) * (1.0 + 0.3 * (beats - 1.0))
	for shrink in [1.0, 0.75, 0.5]:
		for k in 16:
			var angle: float = _last_dir + rng.randf_range(-0.8, 0.8) if k < 8 else _last_dir + TAU * float(k - 8) / 8.0
			var end: Vector2 = pos + Vector2.from_angle(angle) * length * float(shrink)
			if end != clamp_in_pad(end, margin):
				continue
			var bend: Vector2 = (end - pos).orthogonal().normalized() * rng.randf_range(-14.0, 14.0)
			var ctrl := clamp_in_pad((pos + end) / 2.0 + bend, margin)
			var shape := {"pos": pos, "end": end, "ctrl": ctrl}
			var score := _clearance(_path_points(shape), taken)
			if score >= _room(r):
				note.end = end
				note.ctrl = ctrl
				return true
	return false


## How far apart two circles' centres must be: a circle's width and a gap.
func _room(r: float) -> float:
	return 2.0 * r + 4.0


## The spots in use while a note due at `t` (and held for `dur`) is on the
## pad: every circle, drag end and drag path that is on the pad then
## (issue #369), so a new circle never spawns inside another one.
func _taken(t: float, dur: float) -> PackedVector2Array:
	var preempt := num("preempt", 1.2)
	var late := num("ok", 0.18)
	var out := PackedVector2Array()
	for n in notes:
		if n.state == "done":
			continue
		var shown_from: float = n.t - preempt
		var shown_to: float = n.t + n.dur + late
		if shown_to < t - preempt or shown_from > t + dur + late:
			continue
		out.append_array(_path_points(n) if n.kind == "drag" else PackedVector2Array([n.pos]))
	return out


## Points along a drag's path, close enough together that a circle can't
## slip between two of them.
func _path_points(n: Dictionary) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in 11:
		out.append(_path(n, k / 10.0))
	return out


## The smallest distance from any of `points` to a spot in use.
func _clearance(points: PackedVector2Array, taken: PackedVector2Array) -> float:
	var best := INF
	for p in points:
		for q in taken:
			best = minf(best, p.distance_to(q))
	return best


## When the walk finds no free spot: the free spot on the pad nearest the
## walk's distance from the last note, or INF when the pad is full.
func _freest(taken: PackedVector2Array, margin: float, from: Vector2, distance: float) -> Vector2:
	var need := _room(num("radius", 10.0))
	var best := Vector2.INF
	var best_fit := INF
	var steps := 12
	for i in steps + 1:
		for j in steps + 1:
			var p := Vector2(lerpf(margin, side - margin, i / float(steps)), lerpf(margin, side - margin, j / float(steps)))
			var fit := absf(p.distance_to(from) - distance)
			if fit < best_fit and _clearance(PackedVector2Array([p]), taken) >= need:
				best = p
				best_fit = fit
	return best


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
			if on_buttons:
				# The face button to press (#590), in the circle.
				var glyph := button_glyph(button_for(int(n.number)))
				canvas.draw_texture(glyph, (n.pos - glyph.get_size() / 2.0).round(), Color(1, 1, 1, fade))
			else:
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
