extends FightMode
## Wood People Herding (issue #751; Deovandski approved it on 2026-12-13):
## Wood People are trees, kinda; they map their surroundings with their
## vines and with ground and wind vibrations, and they're drawn to fost
## stones, which root them in place when jammed in their tops (Beasts.md ›
## Wood People: "trick it to follow you like a herd").
##
## A few Wood People amble towards the road along the bottom of the box. A
## tap on the ground sends a vibration that pushes every one near it away
## from the tap (`push`, within `reach`); they also lean towards the fost
## stone (`pull`). One that reaches the stone roots there (the meter fills
## `fill`); one on the road blocks it (the meter drains `drain` a second).
## Root them all to pass. Harder: more of them, rocks in the way, and a
## stone that drifts (`stone_move`).
##
## A controller or the keyboard moves a cursor and taps with A (the stage's
## usual cursor for a Tap game).

var people: Array = []     # {at, vel, rooted}
var rocks: Array = []      # {at, r}
var stone := Vector2.ZERO
var rings: Array = []      # {at, age}: the vibrations, drawn
var _stone_home := Vector2.ZERO
var _cool := 0.0
var _bot_wait := 0.0
var _wrng := RandomNumberGenerator.new()   # where they stand and wander, whatever Sinoi does


func _start() -> void:
	_wrng.seed = hash("wood|%d" % rng.seed)
	_stone_home = Vector2(side * _wrng.randf_range(0.3, 0.7), side * 0.22)
	stone = _stone_home
	var count := int(round(num("count", 3.0)))
	for i in count:
		var x := side * (0.15 + 0.7 * (i + 0.5) / count) + _wrng.randf_range(-6.0, 6.0)
		people.append({"at": Vector2(x, side * _wrng.randf_range(0.45, 0.6)), "vel": Vector2.ZERO, "rooted": false})
	for i in int(round(num("rocks", 0.0))):
		rocks.append({"at": Vector2(side * _wrng.randf_range(0.15, 0.85), side * _wrng.randf_range(0.32, 0.5)), "r": 6.0})


func road_top() -> float:
	return side * 0.82


func left() -> int:
	return people.filter(func(p): return not bool(p.rooted)).size()


func touch(_index: int, at: Vector2, pressed: bool) -> float:
	if not pressed or _cool > 0.0 or at.y < 0.0 or at.y > side:
		return 0.0
	_cool = num("cool", 0.3)
	rings.append({"at": at, "age": 0.0})
	sfx("tock")
	var reach := num("reach", 34.0)
	for p in people:
		if bool(p.rooted):
			continue
		var off: Vector2 = (p.at as Vector2) - at
		var d := off.length()
		if d < reach:
			var dir := off.normalized() if d > 0.5 else Vector2.UP
			p.vel = (p.vel as Vector2) + dir * num("push", 60.0) * (1.0 - d / reach)
	return 0.0


func _step(delta: float, _fingers: Dictionary) -> float:
	_cool = maxf(_cool - delta, 0.0)
	for r in rings:
		r.age = float(r.age) + delta
	rings = rings.filter(func(r): return float(r.age) < 0.5)
	# The stone drifts on harder roads.
	var sway := num("stone_move", 0.0)
	stone = _stone_home + Vector2(sin(time * 0.7) * sway, cos(time * 0.5) * sway * 0.4)
	var out := 0.0
	var on_road := 0
	for p in people:
		if bool(p.rooted):
			p.at = stone + (p.at as Vector2 - stone).limit_length(5.0)
			continue
		var at: Vector2 = p.at
		# An amble towards the road, a lean towards the stone, a little wander.
		var want := Vector2(0.0, num("drift", 6.0))
		var to_stone := stone - at
		if to_stone.length() < num("sense", 40.0):
			want += to_stone.normalized() * num("pull", 8.0)
		want += Vector2(_wrng.randf_range(-1.0, 1.0), _wrng.randf_range(-1.0, 1.0)) * 4.0
		p.vel = (p.vel as Vector2).lerp(Vector2.ZERO, clampf(delta * 2.5, 0.0, 1.0))
		var next: Vector2 = at + (want + (p.vel as Vector2)) * delta
		next.x = clampf(next.x, 4.0, side - 4.0)
		next.y = clampf(next.y, 4.0, side - 4.0)
		for r in rocks:
			if next.distance_to(r.at) < float(r.r) + 4.0:
				next = at   # a rock in the way
				p.vel = (p.vel as Vector2) * -0.3
		p.at = next
		if next.distance_to(stone) <= num("root", 7.0):
			p.rooted = true
			pop(stone + Vector2(0, -10), tr("Rooted!"), GREEN)
			sfx("hit")
			judge(1.0)
			out += num("fill_all", 0.7) / float(maxi(people.size(), 1))
		elif next.y >= road_top():
			on_road += 1
	if on_road > 0:
		judge(0.0, delta)
		out -= num("drain", 0.06) * on_road * delta
		cue = tr("On the road! Tap behind them")
	else:
		cue = tr("Wood People left: %d") % left()
	return out


func has_autoplay() -> bool:
	return true


## A herder taps just past a Wood Person on the far side from the stone, so
## the shake sends it stone-wards; the one nearest the road first.
func autoplay(delta: float) -> Dictionary:
	_bot_wait = maxf(_bot_wait - delta, 0.0)
	if _cool > 0.0 or _bot_wait > 0.0:
		return {}
	var pick: Dictionary = {}
	for p in people:
		if bool(p.rooted):
			continue
		if pick.is_empty() or float(p.at.y) > float(pick.at.y):
			pick = p
	if pick.is_empty():
		return {}
	var at: Vector2 = pick.at
	var away := (at - stone).normalized()
	_bot_wait = num("bot_pace", 0.5)
	var tap := at + away * 7.0
	return {"touches": [[0, tap, true], [0, tap, false]]}


func targets() -> Array:
	return []


func contrast_match() -> Color:
	return Color("2ce8f5")   # the fost stone's glow


func _draw_pad(canvas: CanvasItem, _shadow: bool) -> void:
	var calm := AccessSettings.calm
	# The road along the bottom.
	canvas.draw_rect(Rect2(0, road_top(), side, side - road_top()), Color("8f563b"))
	for i in 5:
		canvas.draw_line(Vector2(i * side / 5.0 + 4.0, road_top() + 8.0), Vector2(i * side / 5.0 + 14.0, road_top() + 8.0), Color("e4a672"), 1.0)
	for r in rocks:
		canvas.draw_circle(r.at, float(r.r), Color("5a6988"))
	# The fost stone and its glow.
	var glow := 0.5 if calm else 0.5 + sin(time * 3.0) * 0.15
	canvas.draw_circle(stone, num("root", 7.0) + 3.0, Color("2ce8f5", glow * 0.4))
	canvas.draw_circle(stone, 3.5, Color("2ce8f5"))
	# The vibrations.
	for r in rings:
		var k := float(r.age) / 0.5
		ring(canvas, r.at, lerpf(4.0, num("reach", 34.0), 0.5 if calm else k), Color(WHITE, 1.0 - k), 1.0)
	# The Wood People: a trunk, two arms of vines, a crown of leaves.
	for p in people:
		var at: Vector2 = p.at
		var col := Color("8f563b") if not bool(p.rooted) else Color("5d3a2a")
		canvas.draw_rect(Rect2(at.x - 2.0, at.y - 4.0, 4.0, 9.0), col)
		canvas.draw_line(at + Vector2(-2, -1), at + Vector2(-6, 2), col, 1.0)
		canvas.draw_line(at + Vector2(2, -1), at + Vector2(6, 2), col, 1.0)
		canvas.draw_circle(at + Vector2(0, -7), 5.0, Color("3e8948") if not bool(p.rooted) else Color("265c42"))
		if bool(p.rooted):
			canvas.draw_circle(at + Vector2(0, -11), 1.5, Color("2ce8f5"))
