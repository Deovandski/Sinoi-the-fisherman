extends FightMode
## Night Watch (issue #754; Deovandski approved it on 2026-12-13): night at
## Sinoi's camp. Wozens hunt at night and are near impossible to see or hear
## (the World Lore's Fauna.md), so they show only as patches darker than the
## dark, creeping in from the edges. Sinoi's lantern throws a cone of light
## from the fire: drag a finger round the fire to point it. A Wozen held in
## the light a moment flees (the meter fills, a whole pack's worth once all
## of it ran); one that reaches the camp snatches a bite (the meter drains).
## Harder: bigger packs coming from all round at once, faster, and a narrower
## cone. The road's bandits creep the same way (the Blue Wozens at
## night): the land game's `hero` is what the light shows.
##
## Touch: drag round the fire, right under the finger. A controller or the
## keyboard's arrows point the light where the stick points (`pad_direct`,
## like Reel Spin). High contrast (#610): the light is the colour that
## counts, and every dark patch gets a faint outline so it can still be
## found.

const CAMP_R := 11.0
const LIT := Color(1.0, 0.82, 0.4, 0.22)   # the cone's light
const SHADE := Color("05070c")              # darker than the dark

var aim := -PI / 2.0                         # where the light points
var prowlers: Array = []                     # {a, d, lit, fled, snatched}
var _spawn := 1.0
var _hurt := 0.0


func _start() -> void:
	_spawn = 0.8


## The camp's fire, in the middle of the box.
func camp() -> Vector2:
	return center()


## Half the cone's width, in radians.
func half_width() -> float:
	return deg_to_rad(num("cone", 30.0)) / 2.0


## How far the light reaches.
func reach() -> float:
	return side * 0.5


func pad_direct() -> bool:
	return true


func pad_spot(stick: Vector2, _band: float) -> Vector2:
	return camp() + stick.normalized() * side * 0.3


func contrast_match() -> Color:
	return GOLD


## Where a prowler is.
func where(p: Dictionary) -> Vector2:
	return camp() + Vector2.from_angle(float(p.a)) * float(p.d)


func touch(_index: int, at: Vector2, pressed: bool) -> float:
	if pressed:
		_point(at)
	return 0.0


func _point(at: Vector2) -> void:
	if at.distance_to(camp()) > 3.0:
		aim = (at - camp()).angle()


## True when a point is in the light.
func in_light(at: Vector2) -> bool:
	var off := at - camp()
	return off.length() <= reach() and absf(angle_difference(aim, off.angle())) <= half_width()


func _step(delta: float, fingers: Dictionary) -> float:
	for i in fingers:
		_point(fingers[i])
	var out := 0.0
	_hurt = maxf(_hurt - delta, 0.0)
	_spawn -= delta
	if _spawn <= 0.0:
		# A pack comes from all round at once, so the light can't hold them all.
		var first := rng.randf_range(-PI, PI)
		var count := int(roundf(num("pack", 1.0)))
		for k in count:
			prowlers.append({"a": first + TAU * k / count + rng.randf_range(-0.4, 0.4), "d": side * 0.5 + 6.0 + rng.randf_range(0.0, 10.0), "lit": 0.0, "fled": false, "snatched": false, "share": 1.0 / count})
		_spawn = num("spacing", 2.0) * rng.randf_range(0.75, 1.25)
	for p in prowlers:
		if p.fled:
			p.d += num("speed", 14.0) * 4.0 * delta   # away, fast
			continue
		if in_light(where(p)):
			p.lit += delta
			if p.lit >= num("scare", 0.35):
				p.fled = true
				out += num("fill", 0.12) * float(p.get("share", 1.0))   # a whole pack sent off fills "fill"
				judge(1.0)
				pop(where(p), tr("Scared off!"), GREEN)
				sfx("hit")
			continue
		p.lit = maxf(p.lit - delta * 0.5, 0.0)
		p.d -= num("speed", 14.0) * delta
		# They weave a little as they creep.
		p.a += sin(time * 1.3 + p.d * 0.2) * 0.25 * delta
		if p.d <= CAMP_R:
			p.snatched = true
			_hurt = 0.6
			out -= num("drain", 0.14)
			judge(0.0)
			pop(camp() + Vector2(0, -12), tr("Snatched!"), RED)
			sfx("miss")
	prowlers = prowlers.filter(func(p): return not p.snatched and p.d < side * 0.5 + 20.0)
	return out


func has_autoplay() -> bool:
	return true


## Point the light at the nearest prowler still coming.
func autoplay(_delta: float) -> Dictionary:
	var next := _nearest()
	if next.is_empty():
		return {}
	var at := camp() + Vector2.from_angle(float(next.a)) * side * 0.3
	return {"fingers": {0: at}}


func _nearest() -> Dictionary:
	var best: Dictionary = {}
	for p in prowlers:
		if not p.fled and (best.is_empty() or p.d < best.d):
			best = p
	return best


## The touch standard (#333): the finger goes the way of the nearest one.
func targets() -> Array:
	var next := _nearest()
	if next.is_empty():
		return []
	return [{"at": camp() + Vector2.from_angle(float(next.a)) * side * 0.3, "radius": 10.0}]


func finger_aim(at: Vector2, _order := 0, _count := 1) -> Dictionary:
	var next := _nearest()
	if next.is_empty():
		return {"ok": true, "to": at}
	var to := camp() + Vector2.from_angle(float(next.a)) * side * 0.3
	var off := at - camp()
	return {"ok": off.length() > 3.0 and absf(angle_difference(off.angle(), float(next.a))) <= half_width(), "to": to}


func _draw_pad(canvas: CanvasItem, _shadow: bool) -> void:
	var c := camp()
	var contrast := AccessSettings.high_contrast
	# The light: a fan from the fire.
	var pts := PackedVector2Array([c])
	for k in 13:
		pts.append(c + Vector2.from_angle(aim - half_width() + half_width() * 2.0 * k / 12.0) * reach())
	canvas.draw_colored_polygon(pts, Color(GOLD, 0.35) if contrast else LIT)
	# The prowlers: a darker patch in the dark, or, in the light, what's there.
	for p in prowlers:
		var at := where(p)
		if p.fled:
			continue
		if in_light(at):
			if not draw_hero(canvas, at):
				canvas.draw_circle(at, 5.0, Color("3a4466"))
			canvas.draw_circle(at + Vector2(-2, -2), 0.8, RED)   # eyes caught in the light
			canvas.draw_circle(at + Vector2(2, -2), 0.8, RED)
			progress_arc(canvas, at, 8.0, p.lit / num("scare", 0.35), GOLD, 1.0)
		else:
			canvas.draw_circle(at, 6.0, SHADE)
			canvas.draw_circle(at + Vector2(3, -1), 3.5, SHADE)
			if contrast:
				ring(canvas, at, 7.0, Color(WHITE, 0.5), 1.0)   # an outline to find them by (#754)
	# The fire and the backpack by it.
	var flick := 0.5 + 0.5 * sin(time * 9.0)
	canvas.draw_circle(c, 5.0 + flick, Color("f77622"))
	canvas.draw_circle(c + Vector2(0, -1), 2.5, Color("fee761"))
	canvas.draw_rect(Rect2(c + Vector2(6, -2), Vector2(5, 6)), Color("b86f50") if _hurt <= 0.0 or fmod(time, 0.15) < 0.08 else RED)
	canvas.draw_rect(Rect2(c + Vector2(6, -2), Vector2(5, 6)), Color("181425"), false, 1.0)
