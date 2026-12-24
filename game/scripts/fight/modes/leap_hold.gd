extends FightMode
## Leap Run (issue #168, then Deo's playtest in #177; chapter 11; it was
## "Leap Run: Hold", and its id is still leap_hold): a
## wave of current flows in from the right and the hooked fish has to ride
## it. Hold anywhere to swim up, let go to sink: keep the fish inside the
## wave. It's Wave Trail turned round: there the finger follows the wave,
## here the fish does, and you steer it only by holding and letting go.
## (It began as a Flappy Bird style run through gaps in rocks; Deo found
## following a wave felt better, and the tap version was dropped.)
##
## Time inside the wave fills the meter; time outside drains it.

const FISH_X := 0.3     # where the fish swims, as a share of the box width
const RADIUS := 3.5

var fish_y := 60.0
var vy := 0.0
var _holding := false
var _on := false


func _start() -> void:
	fish_y = wave_y(world_x(side * FISH_X))
	vy = 0.0


## The wave's middle at world position `wx` (it scrolls left over time).
## A controller's A and a mouse's click swim from the fish (#600).
func fixed_spot() -> Vector2:
	return Vector2(side * FISH_X, fish_y)


func wave_y(wx: float) -> float:
	var a := side * num("height", 0.3)
	var f := num("bends", 1.0) / scale()
	return side / 2.0 + sin(wx * 0.025 * f) * a * 0.65 + sin(wx * 0.061 * f + 2.0) * a * 0.35


func width() -> float:
	return num("width", 22.0) * scale()


## Speeds and sizes are tuned for a 120 px box; a bigger box scales them,
## so the wave has the same shape and pace on every screen.
func scale() -> float:
	return side / 120.0


func world_x(sx: float) -> float:
	return sx + time * num("speed", 40.0) * scale()


func touch(_index: int, _position: Vector2, pressed: bool) -> float:
	_holding = pressed
	return 0.0


func _step(delta: float, fingers: Dictionary) -> float:
	_holding = not fingers.is_empty()
	vy += (-num("thrust", 380.0) if _holding else num("gravity", 200.0)) * scale() * delta
	var top := num("top_speed", 90.0) * scale()
	vy = clampf(vy, -top, top * 1.2)
	fish_y += vy * delta
	if fish_y < RADIUS:
		fish_y = RADIUS
		vy = 0.0
	elif fish_y > side - RADIUS:
		fish_y = side - RADIUS
		vy = 0.0
	var mid := wave_y(world_x(side * FISH_X))
	_on = absf(fish_y - mid) <= width() / 2.0
	judge(1.0 if _on else 0.0, delta)
	if _on:
		cue = ""
		return num("fill", 0.07) * delta
	cue = tr("Back into the wave!")
	return -num("drain", 0.05) * delta


func has_autoplay() -> bool:
	return true


## Holds while the fish is below where the wave will be in a moment
## (allowing for how fast it's already moving).
func autoplay(_delta: float) -> Dictionary:
	var ahead := wave_y(world_x(side * FISH_X) + num("speed", 40.0) * scale() * 0.12)
	var will_be := fish_y + vy * 0.15
	# It holds and lets go in turns, as a person does, not in a flutter (#1064).
	var slack := width() * 0.22
	if will_be > ahead + (-slack if _bot_holds else slack):
		_bot_holds = true
	else:
		_bot_holds = false
	return {"fingers": {0: center()} if _bot_holds else {}}


var _bot_holds := false


func _draw_pad(canvas: CanvasItem, _shadow: bool) -> void:
	var top := PackedVector2Array()
	var bottom := PackedVector2Array()
	for i in 31:
		var sx := side * i / 30.0
		var cy := wave_y(world_x(sx))
		top.append(Vector2(sx, cy - width() / 2.0))
		bottom.append(Vector2(sx, cy + width() / 2.0))
	var band := top.duplicate()
	var back := bottom.duplicate()
	back.reverse()
	band.append_array(back)
	canvas.draw_colored_polygon(band, Color(CYAN, 0.16))
	canvas.draw_polyline(top, Color(CYAN, 0.55), 1.0)
	canvas.draw_polyline(bottom, Color(CYAN, 0.55), 1.0)
	# Little dashes flowing along the wave, so it reads as current.
	for k in 6:
		var sx := fposmod(k * side / 6.0 - time * num("speed", 40.0) * scale() * 0.5, side)
		var cy := wave_y(world_x(sx))
		canvas.draw_line(Vector2(sx, cy), Vector2(sx - 4.0, wave_y(world_x(sx - 4.0))), Color(WHITE, 0.35), 1.0)
	var p := Vector2(side * FISH_X, fish_y)
	var tilt := clampf(vy / (120.0 * scale()), -0.6, 0.6)
	var d := Vector2(cos(tilt), sin(tilt))
	var colour := GREEN if _on else GOLD
	if draw_hero(canvas, p, false, not _on and fmod(time, 0.3) < 0.15):
		return
	canvas.draw_circle(p, RADIUS, colour)
	canvas.draw_colored_polygon(PackedVector2Array([p - d * RADIUS, p - d * (RADIUS + 4.0) + d.orthogonal() * 3.0, p - d * (RADIUS + 4.0) - d.orthogonal() * 3.0]), colour)
	canvas.draw_circle(p + d * 1.5 - d.orthogonal() * 1.0, 0.8, Color("181425"))
