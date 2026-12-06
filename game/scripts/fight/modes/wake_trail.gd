extends FightMode
## Wake Trail: the fish swims ahead and leaves a wake behind it. Keep one
## finger inside the wake and follow it the way the fish went, like a wire
## loop game: stay inside the tube and go forwards. Deovandski's design
## (2026-12-02), replacing Hookset and Hold Hop.
##
## It's Slide Guide "delayed": you don't have to keep up with the fish (the
## head). Anywhere in the wake counts while you go its way, but the wake
## fades from its tail end, so dawdle and it fades out from under you.
## Going back down the wake drains the meter a little; leaving it drains
## more.
##
## The head steers on a smooth random course and turns back from the edges.
## The wake is the head's path over the last `length` seconds, `width`
## pixels either side of it.

const SAMPLE := 0.04       # seconds between wake points
const JUMP := 0.5          # bigger jumps along the wake are a crossing, not a move

var head := Vector2.ZERO
var heading := 0.0
## The wake, oldest first: (x, y, time laid).
var trail: Array[Vector3] = []
var inside := false
## How far along the wake the finger is: the time that part was laid (the
## wake laid before play started has negative times). Only meaningful while
## `inside`.
var along := 0.0
## Smoothed speed along the wake: positive is the fish's way.
var progress := 0.0
var _seeds: Array[float] = []
var _laid := 0.0


func _start() -> void:
	for i in 3:
		_seeds.append(rng.randf_range(0.0, TAU))
	head = Vector2(side * rng.randf_range(0.3, 0.7), side * rng.randf_range(0.3, 0.7))
	heading = rng.randf_range(0.0, TAU)
	# Lay a full wake before play starts, so there's a trail to get into.
	var length := num("length", 2.0)
	var t := -length
	while t < 0.0:
		_swim(SAMPLE, t)
		trail.append(Vector3(head.x, head.y, t))
		t += SAMPLE
	_laid = 0.0


func _step(delta: float, fingers: Dictionary) -> float:
	_swim(delta, time)
	while time - _laid >= SAMPLE:
		_laid += SAMPLE
		trail.append(Vector3(head.x, head.y, time))
	var length := num("length", 2.0)
	while trail.size() > 2 and trail[0].z < time - length:
		trail.pop_front()
	var finger: Variant = null
	for p in fingers.values():
		finger = p
		break
	var was_inside := inside
	var before := along
	_find(finger)
	if inside and was_inside and absf(along - before) < JUMP and delta > 0.0:
		progress = lerpf(progress, (along - before) / delta, 1.0 - exp(-8.0 * delta))
	elif not inside:
		progress = 0.0
	if not inside:
		judge(0.0, delta)
		cue = tr("Follow the wake") if finger == null else tr("Back in the wake!")
		return -num("drain", 0.1) * delta
	if progress < -0.3:
		judge(0.3, delta)
		cue = tr("Wrong way!")
		return -num("back_drain", 0.05) * delta
	judge(1.0, delta)
	cue = tr("Keep up!") if time - along > length * 0.7 else ""
	return num("fill", 0.1) * delta


## Moves the head: a smooth random turn, plus a turn back towards the
## middle near the edges, so it stays `width` + 6 px inside the box.
func _swim(delta: float, at: float) -> void:
	var turn := num("turn", 1.8)
	var wander := sin(at * 0.9 + _seeds[0]) * turn + sin(at * 2.3 + _seeds[1]) * turn * 0.5
	var margin := num("width", 9.0) + 6.0
	var room := minf(minf(head.x, side - head.x), minf(head.y, side - head.y)) - margin
	if room < side * 0.2:
		var home := (center() - head).angle()
		var pull := 1.0 - clampf(room / (side * 0.2), 0.0, 1.0)
		wander += wrapf(home - heading, -PI, PI) * 4.0 * pull
	heading = wrapf(heading + wander * delta, -PI, PI)
	head += Vector2.from_angle(heading) * num("speed", 0.3) * side * delta
	head = clamp_in_pad(head, margin)


## Finds the part of the wake nearest the finger: `inside` if it's within
## `width`, and `along` is when that part was laid.
func _find(finger: Variant) -> void:
	inside = false
	if finger == null or trail.size() < 2:
		return
	var near := _nearest(finger)
	if float(near[0]) <= num("width", 9.0):
		inside = true
		along = near[1]


## The part of the wake nearest `p`: [distance, when it was laid, the point].
func _nearest(p: Vector2) -> Array:
	var best := INF
	var best_t := 0.0
	var best_p := p
	for i in range(1, trail.size()):
		var a := Vector2(trail[i - 1].x, trail[i - 1].y)
		var b := Vector2(trail[i].x, trail[i].y)
		var ab := b - a
		var u := 0.0 if ab.length_squared() < 0.0001 else clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		var d: float = p.distance_to(a + ab * u)
		if d < best:
			best = d
			best_t = lerpf(trail[i - 1].z, trail[i].z, u)
			best_p = a + ab * u
	return [best, best_t, best_p]


func _draw_pad(canvas: CanvasItem, shadow: bool) -> void:
	if trail.size() < 2:
		return
	var width := num("width", 9.0)
	var length := num("length", 2.0)
	var bg := Color("16324a")
	var wake := Color("2a8fb5")
	if not shadow:
		for i in range(1, trail.size()):
			canvas.draw_line(Vector2(trail[i - 1].x, trail[i - 1].y), Vector2(trail[i].x, trail[i].y), FAINT, 1.0)
		return
	# The tube, oldest first so the newer wake lies on top; it fades into the
	# water towards its tail. Solid colours (not see-through), so the round
	# joins don't stack up into blotches.
	var edge := GREEN if inside else Color("6fc3df")
	for pass_i in 2:
		var r := width if pass_i == 0 else width - 1.0
		for i in range(trail.size()):
			var age := clampf((time - trail[i].z) / length, 0.0, 1.0)
			var fade := 1.0 - age * 0.75
			var color := bg.lerp(edge if pass_i == 0 else wake, fade * (0.9 if pass_i == 0 else 0.55))
			var p := Vector2(trail[i].x, trail[i].y)
			canvas.draw_circle(p, r, color)
			if i > 0:
				canvas.draw_line(Vector2(trail[i - 1].x, trail[i - 1].y), p, color, r * 2.0)
	# Chevrons along the middle show which way to go.
	var step := maxi(1, int(0.35 / SAMPLE))
	for i in range(step, trail.size() - 2, step):
		var p := Vector2(trail[i].x, trail[i].y)
		var dir := (Vector2(trail[i + 1].x, trail[i + 1].y) - Vector2(trail[i - 1].x, trail[i - 1].y)).normalized()
		var side_v := dir.orthogonal() * 2.5
		var tip := p + dir * 2.5
		var color := Color(1, 1, 1, 0.45 * (1.0 - clampf((time - trail[i].z) / length, 0.0, 1.0) * 0.7))
		canvas.draw_line(tip, tip - dir * 3.0 + side_v, color, 1.0)
		canvas.draw_line(tip, tip - dir * 3.0 - side_v, color, 1.0)
	# The fish: the head of the wake.
	var face := Vector2.from_angle(heading)
	canvas.draw_circle(head, width * 0.7, GOLD)
	canvas.draw_colored_polygon(PackedVector2Array([head - face * width * 0.5, head - face * width * 1.2 + face.orthogonal() * width * 0.5, head - face * width * 1.2 - face.orthogonal() * width * 0.5]), GOLD)


## The touch standard (#333): anywhere in the wake is right; off it, the
## arrow points at the nearest part of it.
func finger_aim(at: Vector2, _order := 0, _count := 1) -> Dictionary:
	if trail.size() < 2:
		return {}
	var near := _nearest(at)
	return {"ok": float(near[0]) <= num("width", 9.0), "to": near[2]}


## A good player (issue #333): rides the wake a little behind the fish,
## going its way.
var _bot := Vector2(-1, -1)


func has_autoplay() -> bool:
	return true


func autoplay(delta: float) -> Dictionary:
	var want := head
	for p in trail:
		if p.z >= time - num("length", 2.0) * 0.25:
			want = Vector2(p.x, p.y)
			break
	_bot = want if _bot.x < 0.0 else _bot.move_toward(want, 300.0 * delta)
	return {"fingers": {0: _bot}}
