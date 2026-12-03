extends FightMode
## Leaping Catch (issue #168, the last part of Ridiculous Fishing; chapter
## 11): the fish breaks the surface and flips into the air. Tap it at the
## top of its jump to grab it: the closer to the top, the more it fills.
## Grabbing at nothing drains a little, and a fish that splashes back in
## drains too. Touches count right under the finger.

const FISH_R := 6.0

var p := Vector2(-20, -20)
var v := Vector2.ZERO
var v0 := 1.0
var in_air := false
var _wait := 0.6
var _grabbed := 0.0


func _jump() -> void:
	var height := rng.randf_range(side * 0.4, side * 0.8)
	v0 = sqrt(2.0 * num("gravity", 200.0) * height)
	p = Vector2(rng.randf_range(side * 0.2, side * 0.8), side + 4.0)
	v = Vector2(rng.randf_range(-1.0, 1.0) * num("drift", 15.0), -v0)
	in_air = true


func _step(delta: float, _fingers: Dictionary) -> float:
	_grabbed = maxf(_grabbed - delta, 0.0)
	if not in_air:
		_wait -= delta
		if _wait <= 0.0:
			_jump()
		return 0.0
	v.y += num("gravity", 200.0) * delta
	p += v * delta
	if v.y > 0.0 and p.y > side + 6.0:
		in_air = false
		_wait = num("spacing", 0.8)
		judge(0.0)
		pop(Vector2(p.x, side - 8.0), tr("Splash! It got back in"), RED)
		sfx("miss")
		return -num("drain", 0.07)
	return 0.0


func touch(_index: int, at: Vector2, pressed: bool) -> float:
	if not pressed:
		return 0.0
	if in_air and at.distance_to(p) <= FISH_R + num("reach", 6.0):
		# 1 at the very top, 0 at the surface.
		var top := 1.0 - absf(v.y) / v0
		in_air = false
		_wait = num("spacing", 0.8)
		_grabbed = 0.5
		judge(top)
		pop(p + Vector2(0, -10), tr("Perfect grab!") if top > 0.8 else tr("Grabbed"), GREEN)
		sfx("hit")
		return num("fill", 0.12) * (0.3 + top)
	judge(0.0)
	sfx("miss")
	return -num("drain", 0.07) * 0.4


func has_autoplay() -> bool:
	return true


## Taps the fish right at the top of its jump.
func autoplay(_delta: float) -> Dictionary:
	if in_air and v.y > -v0 * 0.08:
		return {"touches": [[0, p, true], [0, p, false]]}
	return {}


func _draw_pad(canvas: CanvasItem, _shadow: bool) -> void:
	canvas.draw_line(Vector2(0, side - 1), Vector2(side, side - 1), Color(WHITE, 0.3), 1.0)
	if in_air:
		var a := v.angle() + PI / 2.0
		var d := Vector2(cos(a - PI / 2.0), sin(a - PI / 2.0))
		canvas.draw_circle(p, FISH_R, Color("c0cbdc"))
		canvas.draw_circle(p + d * 4.0, FISH_R * 0.7, Color("c0cbdc"))
		canvas.draw_colored_polygon(PackedVector2Array([p - d * FISH_R, p - d * (FISH_R + 5.0) + d.orthogonal() * 4.0, p - d * (FISH_R + 5.0) - d.orthogonal() * 4.0]), Color("8b9bb4"))
		# The top of the jump glows a little: that's the moment.
		var top := 1.0 - absf(v.y) / v0
		if top > 0.7:
			ring(canvas, p, FISH_R + 3.0, Color(GOLD, (top - 0.7) / 0.3))
	if _grabbed > 0.0:
		ring(canvas, p, FISH_R + (0.5 - _grabbed) * 20.0, Color(GREEN, _grabbed * 2.0))
