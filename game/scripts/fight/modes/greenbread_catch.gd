extends FightMode
## Greenbread Catch (issue #761; Deovandski approved it on 2026-12-13): an
## overripe Greenbread bursts high in its tree (the World Lore's Flora.md:
## a fruit the size of a person on a 15 m tree, that covers everything in
## golden goo and seeds when it bursts). Slide the basket along the slider at
## the bottom to catch the falling beans, and keep the heavy chunks of fruit
## out of it. A bean caught fills the meter, a chunk in the basket drains it,
## a bean dropped drains a little. Harder: faster falls, more fruit, a
## smaller basket. On a controller, L1 and R1 (held) or the stick move the
## basket, like Deep Drop (#592); the keyboard's arrows are the stick.
##
## A land game's own engine (land_only, #733): Sinoi stands behind the
## basket (his marker, `hero`), and nothing here is a fish.

const BASKET_H := 6.0
const BEAN_R := 1.5

var basket_x := 60.0
var drops: Array = []   # {x, y, vy, fruit, r, sway}
var slider: PadSlider
var _spawn := 0.6
var _hurt := 0.0
var _pad_held := {}       # button -> held
var _pad_stick := 0.0


func _start() -> void:
	basket_x = side / 2.0
	slider = PadSlider.new(Rect2(4.0, side - 15.0, side - 8.0, 12.0))


## Where the basket's rim is.
func basket_y() -> float:
	return side - 24.0


## The basket's width (Generous timing widens it: access.json).
func basket_w() -> float:
	return num("basket", 22.0)


## Where the beans start: the bursting fruit up in the tree.
func fruit_at() -> Vector2:
	return Vector2(side / 2.0 + sin(time * 0.7) * side * 0.18, 12.0)


## The lesson on a controller (#1064).
func pad_lesson(hands: Array) -> Dictionary:
	var way: float = hands[0].tilt.x
	return {"lit": [] if absf(way) < 0.2 else [JOY_BUTTON_LEFT_SHOULDER if way < 0.0 else JOY_BUTTON_RIGHT_SHOULDER]}


## A controller (#592): L1 and R1 (held) or the stick left and right.
func pad_buttons() -> Array:
	return [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]


func pad_button(button: int, pressed: bool) -> void:
	_pad_held[button] = pressed


func pad_axis(stick: Vector2) -> void:
	_pad_stick = stick.x if absf(stick.x) > 0.2 else 0.0


func _pad_way() -> float:
	var way := _pad_stick
	if _pad_held.get(JOY_BUTTON_LEFT_SHOULDER, false):
		way -= 1.0
	if _pad_held.get(JOY_BUTTON_RIGHT_SHOULDER, false):
		way += 1.0
	return clampf(way, -1.0, 1.0)


func touch(index: int, at: Vector2, pressed: bool) -> float:
	slider.touch(index, at, pressed)
	return 0.0


## Beans are what to catch: they are GOLD, the colour that
## counts in high contrast (#610).
func contrast_match() -> Color:
	return GOLD


func _step(delta: float, fingers: Dictionary) -> float:
	var out := 0.0
	var way := _pad_way()
	if way != 0.0:
		slider.value = clampf(slider.value + way * 1.25 * delta, 0.0, 1.0)
	if slider.step(fingers) or way != 0.0:
		basket_x = move_toward(basket_x, clampf(slider.x(), basket_w() / 2.0, side - basket_w() / 2.0), delta * num("steer", 160.0))
	_spawn -= delta
	if _spawn <= 0.0:
		var fruit := rng.randf() < num("fruit", 0.25)
		var from := fruit_at()
		drops.append({
			"x": clampf(from.x + rng.randf_range(-side * 0.35, side * 0.35), 6.0, side - 6.0),
			"y": from.y,
			"vy": num("fall", 45.0) * (1.25 if fruit else rng.randf_range(0.8, 1.1)),
			"fruit": fruit,
			"r": rng.randf_range(4.5, 6.5) if fruit else BEAN_R,
			"sway": rng.randf_range(0.0, TAU),
		})
		_spawn = num("spacing", 0.45) * rng.randf_range(0.8, 1.2)
	_hurt = maxf(_hurt - delta, 0.0)
	var rim := basket_y()
	var half := basket_w() / 2.0
	for d in drops:
		var was: float = d.y
		d.y += d.vy * delta
		if not d.fruit:
			d.x += sin(time * 3.0 + d.sway) * 6.0 * delta   # a bean drifts a little as it falls
		if was < rim and d.y >= rim and absf(d.x - basket_x) <= half + d.r * 0.5:
			d.done = true
			if d.fruit:
				_hurt = 0.6
				out -= num("drain", 0.12)
				judge(0.0)
				pop(Vector2(basket_x, rim - 8.0), tr("Splat!"), RED)
				sfx("miss")
			else:
				out += num("fill", 0.06)
				judge(1.0)
				sfx("hit")
		elif d.y > side - 16.0 and not d.get("done", false):
			d.done = true
			if not d.fruit:
				out -= num("miss", 0.01)   # a bean dropped
	drops = drops.filter(func(d): return not d.get("done", false))
	return out


func has_autoplay() -> bool:
	return true


## Move the basket under the next bean it can reach, away from fruit.
func autoplay(_delta: float) -> Dictionary:
	var at := slider.point(_best_x())
	if slider.grabbed < 0:
		return {"touches": [[0, at, true]]}
	return {"fingers": {0: at}}


## Where the basket should go: under the soonest bean, unless fruit lands
## there first.
func _best_x() -> float:
	var rim := basket_y()
	var best := basket_x
	var best_score := -INF
	for i in 17:
		var x := basket_w() / 2.0 + (side - basket_w()) * i / 16.0
		var score := -absf(x - basket_x) * 0.02
		for d in drops:
			if d.y > rim:
				continue
			var eta: float = (rim - d.y) / maxf(d.vy, 1.0)
			if eta > 1.6:
				continue
			var near := absf(d.x - x) <= basket_w() / 2.0
			if near:
				score += (-40.0 if d.fruit else 10.0) / (0.3 + eta)
		if score > best_score:
			best_score = score
			best = x
	return best


func _draw_pad(canvas: CanvasItem, _shadow: bool) -> void:
	# The tree's branch and the bursting Greenbread up top.
	canvas.draw_line(Vector2(0, 4), Vector2(side, 7), Color("733e39"), 3.0)
	var f := fruit_at()
	canvas.draw_circle(f, 9.0, Color("3e8948"))
	canvas.draw_circle(f + Vector2(-3, -2), 3.0, Color("63c74d").darkened(0.2))
	for k in 5:
		var a := time * 2.0 + k * TAU / 5.0
		canvas.draw_circle(f + Vector2(cos(a), sin(a)) * 10.0, 1.2, Color("feae34").darkened(0.3))   # golden goo
	for d in drops:
		var p := Vector2(d.x, d.y)
		if d.fruit:
			canvas.draw_circle(p, d.r, Color("3e8948"))
			canvas.draw_circle(p + Vector2(-1.5, -1.5), d.r * 0.4, Color("265c42"))
			ring(canvas, p, d.r, Color("181425"), 1.0)
		else:
			canvas.draw_circle(p, BEAN_R + 0.5, GOLD)
	# Sinoi behind the basket, then the basket.
	var rim := basket_y()
	var blink := _hurt > 0.0 and fmod(time, 0.15) >= 0.08
	draw_hero(canvas, Vector2(basket_x, rim - 5.0), false, blink)
	var half := basket_w() / 2.0
	var body := Rect2(basket_x - half, rim, half * 2.0, BASKET_H)
	canvas.draw_rect(body, Color("b86f50") if not blink else RED)
	for k in range(1, int(half * 2.0 / 4.0)):
		canvas.draw_line(Vector2(body.position.x + k * 4.0, rim), Vector2(body.position.x + k * 4.0, rim + BASKET_H), Color("733e39"), 1.0)
	canvas.draw_rect(body, Color("181425"), false, 1.0)
	slider.draw(canvas, GOLD)


## The touch standard (#333): first onto the slider; then, when a bean is
## near the basket, towards where it lands.
func finger_aim(at: Vector2, _order := 0, _count := 1) -> Dictionary:
	if slider.grabbed < 0:
		return aim_rect(at, slider.rect)
	var to := slider.point(_best_x())
	return {"ok": absf(at.x - to.x) <= basket_w() / 2.0, "to": to}
