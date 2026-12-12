extends FightMode
## Spinning Snag (issue #168, Knife Hit style; chapter 11): a whirlpool
## spins a knot of kelp. Tap to throw a hook into it; it sticks where it
## lands and spins round with the knot. Never throw into a hook already
## there: a clash drains the meter. Set enough hooks and the knot is tied:
## a bonus, and a new knot (with a few old hooks already in it).

const KNOT_Y := 0.38
const THROW_TIME := 0.12

var angle := 0.0                 # the knot's spin
var hooks: Array[float] = []     # angles on the knot (knot space)
var thrown := 0.0                # >0 while a hook flies
var _wait := 0.0
var _spin := 1.0
var _turn_at := 0.0


func knot() -> Vector2:
	return Vector2(side / 2.0, side * KNOT_Y)


func radius() -> float:
	return side * 0.17


func _start() -> void:
	_new_knot()


## How many hooks are already in a new knot: none when easy, more as it
## gets harder (#180). They count towards the hooks a knot needs.
func _new_knot() -> void:
	hooks.clear()
	var stuck := int(num("stuck", 1.0))
	# Spread evenly, then nudged, so they never start on top of each other.
	var start := rng.randf() * TAU
	for k in stuck:
		hooks.append(fposmod(start + k * TAU / maxf(stuck, 1) + rng.randf_range(-0.3, 0.3), TAU))
	_spin = 1.0 if rng.randf() < 0.5 else -1.0
	_turn_at = rng.randf_range(2.0, 4.0)


## How fast the knot turns now (it reverses now and then at higher levels).
func spin_speed() -> float:
	return num("spin", 2.0) * _spin


## The knot angle that's at the bottom (where a hook lands) at `t` seconds from now.
func landing_angle(after := 0.0) -> float:
	return fposmod(PI / 2.0 - (angle + spin_speed() * after), TAU)


func clashes(at: float) -> bool:
	for h in hooks:
		if absf(angle_difference(h, at)) < num("space", 0.35):
			return true
	return false


func touch(_index: int, _at: Vector2, pressed: bool) -> float:
	if pressed and thrown <= 0.0:
		thrown = THROW_TIME
		_wait = 0.0
		sfx("tick")
	return 0.0


func _step(delta: float, _fingers: Dictionary) -> float:
	var out := 0.0
	angle = fposmod(angle + spin_speed() * delta, TAU)
	_turn_at -= delta
	if _turn_at <= 0.0:
		_turn_at = rng.randf_range(1.5, 4.0)
		if rng.randf() < num("reverse", 0.0):
			_spin = -_spin
	if thrown > 0.0:
		thrown -= delta
		if thrown <= 0.0:
			var at := landing_angle()
			if clashes(at):
				out -= num("drain", 0.1)
				judge(0.0)
				pop(knot() + Vector2(0, radius() + 8), tr("Clash!"), RED)
				sfx("miss")
			else:
				hooks.append(at)
				out += num("fill", 0.06)
				judge(1.0)
				sfx("hit")
				if hooks.size() >= int(num("needed", 6.0)):
					out += num("fill", 0.06) * 2.0
					judge(1.0, 2.0)
					pop(knot(), tr("Tied!"), GOLD)
					_new_knot()
	else:
		_wait += delta
		if _wait > num("patience", 4.0):
			_wait = 0.0
			judge(0.0)
			pop(knot(), tr("It's loosening"), RED)
			sfx("miss")
			out -= num("drain", 0.1) * 0.5
	return out


func has_autoplay() -> bool:
	return true


## Throws when the spot it would land on stays clear of every hook.
func autoplay(delta: float) -> Dictionary:
	if thrown > 0.0:
		return {}
	var at := landing_angle(THROW_TIME + delta)
	for h in hooks:
		if absf(angle_difference(h, at)) < num("space", 0.35) + 0.12:
			return {}
	return {"touches": [[0, center(), true], [0, center(), false]]}


## A controller's A and a mouse's click throw from the hook waiting at the
## bottom (#600).
func fixed_spot() -> Vector2:
	return Vector2(knot().x, side - 8.0)


func _draw_pad(canvas: CanvasItem, _shadow: bool) -> void:
	var c := knot()
	var r := radius()
	# The whirlpool.
	for k in 3:
		canvas.draw_arc(c, r + 6.0 + k * 5.0, angle * (1.0 + k * 0.3), angle * (1.0 + k * 0.3) + PI * 1.2, 20, Color(WHITE, 0.12), 1.0)
	# The kelp knot.
	canvas.draw_circle(c, r, Color("3e8948"))
	for k in 6:
		var a := angle + k * TAU / 6.0
		canvas.draw_line(c + Vector2(cos(a), sin(a)) * r * 0.3, c + Vector2(cos(a), sin(a)) * r * 0.9, Color("265c42"), 2.0)
	# Hooks in it.
	for h in hooks:
		var a := h + angle
		var d := Vector2(cos(a), sin(a))
		canvas.draw_line(c + d * (r - 2.0), c + d * (r + 9.0), Color("c0cbdc"), 1.0)
		canvas.draw_circle(c + d * (r + 9.0), 1.5, Color("c0cbdc"))
	# The hook in the air, and the next one waiting at the bottom.
	var base := Vector2(c.x, side - 8.0)
	var top := c + Vector2(0, r + 9.0)
	var p := base if thrown <= 0.0 else base.lerp(top, 1.0 - thrown / THROW_TIME)
	canvas.draw_line(p, p + Vector2(0, 9), Color("c0cbdc"), 1.0)
	canvas.draw_circle(p, 1.5, GOLD)
	# Hooks still to set.
	var left := int(num("needed", 6.0)) - hooks.size()
	for k in left:
		canvas.draw_circle(Vector2(6.0 + k * 5.0, side - 6.0), 1.5, GOLD)
