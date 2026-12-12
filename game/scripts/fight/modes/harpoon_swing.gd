extends FightMode
## Harpoon Swing (issue #168, the swaying aim of Deo's IsoDarts and
## PerfectEgg's "stop the swing"; chapter 11): the aim sways back and forth
## over a big fish circling below. Tap to throw when it's over the fish:
## the middle of the fish fills more. A throw that misses drains, and the
## fish dives if you take too long.

var aim := Vector2(60, 60)
var fish := Vector2(60, 60)
var _reload := 0.0
var _wait := 0.0
var _splash := Vector2(-1, -1)
var _splash_time := 0.0
var _phase := 0.0


func fish_radius() -> float:
	return num("fish", 10.0)


func _start() -> void:
	_phase = rng.randf() * TAU
	_update(0.0)


func _update(_delta: float) -> void:
	var c := num("circle", 0.6)
	fish = Vector2(side / 2.0 + cos(time * c) * side * 0.25, side / 2.0 + sin(time * c * 1.3) * side * 0.22)
	# The aim swings side to side across the fish's line; at higher levels
	# it also bobs up and down off it.
	var s := num("sway", 1.6)
	aim = Vector2(side / 2.0 + sin(time * s + _phase) * side * 0.42, fish.y + sin(time * s * 1.9) * fish_radius() * num("bob", 0.0) * 1.6)


## A controller's A and a mouse's click throw where the aim is, so the
## button rides along with it (#600; Deovandski: "For harpoon swing, the A
## will follow the moving target").
func fixed_spot() -> Vector2:
	return aim


func touch(_index: int, _at: Vector2, pressed: bool) -> float:
	if not pressed or _reload > 0.0:
		return 0.0
	_reload = num("reload", 0.6)
	_wait = 0.0
	_splash = aim
	_splash_time = 0.5
	var off := aim.distance_to(fish)
	if off <= fish_radius():
		var closeness := 1.0 - off / fish_radius()
		judge(0.5 + 0.5 * closeness)
		pop(fish + Vector2(0, -12), tr("Bullseye!") if closeness > 0.6 else tr("Hit!"), GREEN)
		sfx("hit")
		return num("fill", 0.12) * (0.6 + 0.8 * closeness)
	judge(0.0)
	pop(aim + Vector2(0, -8), tr("Missed"), RED)
	sfx("miss")
	return -num("drain", 0.08)


func _step(delta: float, _fingers: Dictionary) -> float:
	_update(delta)
	_reload = maxf(_reload - delta, 0.0)
	_splash_time = maxf(_splash_time - delta, 0.0)
	_wait += delta
	if _wait > num("patience", 5.0):
		_wait = 0.0
		judge(0.0)
		pop(fish, tr("It dove!"), RED)
		sfx("miss")
		return -num("drain", 0.08) * 0.5
	return 0.0


func has_autoplay() -> bool:
	return true


## Throws when the aim is close to the fish's middle.
func autoplay(_delta: float) -> Dictionary:
	if _reload > 0.0:
		return {}
	# Waits for the middle, but takes any hit before the fish dives (issue
	# #338: on hard, with the aim bobbing, the middle seldom came in time).
	var picky := 0.45 if _wait < num("patience", 5.0) * 0.5 else 0.85
	if aim.distance_to(fish) < fish_radius() * picky:
		return {"touches": [[0, center(), true], [0, center(), false]]}
	return {}


func _draw_pad(canvas: CanvasItem, _shadow: bool) -> void:
	# The fish: a long shadow, nose the way it swims.
	var dir := Vector2(-sin(time * num("circle", 0.6)), cos(time * num("circle", 0.6) * 1.3)).normalized()
	var r := fish_radius()
	for k in 5:
		canvas.draw_circle(fish - dir * (k - 2) * r * 0.35, r * (0.55 - absf(k - 2) * 0.12), Color(0, 0, 0, 0.35))
	canvas.draw_circle(fish, 1.5, Color(0, 0, 0, 0.5))
	# The aim.
	var ready := _reload <= 0.0
	var col := GOLD if ready else Color(GOLD, 0.35)
	ring(canvas, aim, 5.0, col)
	canvas.draw_line(aim - Vector2(8, 0), aim - Vector2(3, 0), col, 1.0)
	canvas.draw_line(aim + Vector2(3, 0), aim + Vector2(8, 0), col, 1.0)
	canvas.draw_line(aim - Vector2(0, 8), aim - Vector2(0, 3), col, 1.0)
	canvas.draw_line(aim + Vector2(0, 3), aim + Vector2(0, 8), col, 1.0)
	if _splash_time > 0.0:
		ring(canvas, _splash, 3.0 + (0.5 - _splash_time) * 16.0, Color(WHITE, _splash_time * 2.0))
