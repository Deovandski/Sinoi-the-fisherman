extends FightMode
## Fog Navigation (issue #768; Deovandski approved it on 2026-12-13): the
## boat in the fog, or with a Ptaina near (Fauna.md: its ultrasonic
## vibrations disrupt compasses and the sense of orientation), and the
## compass no help: its needle wanders. Steer by the lighthouse flashes and
## the surf instead.
##
## The boat sails up the box along a safe lane between the rocks. The sea's
## current keeps turning its bow (`drift`); slide a finger left or right of
## the middle to turn it back (the stick, or the arrow keys). Off the lane it
## drifts towards rocks; past the edge it hits them (the meter drops `crash`
## and the boat backs off). On the lane the meter fills (`fill`).
##
## What tells the way:
## - **The lighthouse** flashes every `flash_every` seconds for `flash`
##   seconds, ahead of the bow when the course is right, to the side it's
##   off by. The fog (`fog`) hides it more or less.
## - **The surf** on rocks near the boat: a sound ("surf", captioned) and,
##   for a player with the sound off, breakers drawn on that side.
## - **The compass** wanders (`wander`): no help, as the ticket asks.

var offset := 0.0        # across the lane: 0 the middle, ±1 the rocks
var heading := 0.0       # the bow's turn off the true course, in radians
var hits := 0
var _steer := 0.0        # -1..1 from the finger or the stick
var _pad := 0.0
var _flash_left := 0.0
var _next_flash := 0.0
var _needle := 0.0
var _scroll := 0.0
var _surf_wait := 0.0
var _bang := 0.0         # seconds the boat shakes after the rocks
var _drng := RandomNumberGenerator.new()   # the sea, whatever Sinoi does


func _start() -> void:
	_drng.seed = hash("sea|%d" % rng.seed)
	heading = _drng.randf_range(-0.3, 0.3)
	_next_flash = 0.6


## The lesson on a controller (#1064).
func pad_lesson(hands: Array) -> Dictionary:
	return {"stick": Vector2(clampf((hands[0].at.x - side / 2.0) / (side * 0.35), -1.0, 1.0), 0.0)}


func pad_stick_only() -> bool:
	return true


func pad_axis(stick: Vector2) -> void:
	_pad = stick.x if absf(stick.x) > 0.2 else 0.0


## Where the lighthouse shows across the top of the box, -1..1: where the
## lane's far end lies from the bow.
func light_bearing() -> float:
	return clampf((-heading - offset * 0.35) / 0.6, -1.0, 1.0)


func lane() -> float:
	return num("lane", 0.45)


func _step(delta: float, fingers: Dictionary) -> float:
	_steer = 0.0
	for f in fingers.values():
		_steer = clampf(((f as Vector2).x - side / 2.0) / (side * 0.35), -1.0, 1.0)
		break
	if on_mouse and fingers.is_empty() and hover_at.x >= 0.0 and hover_at.y >= 0.0 and hover_at.y <= side:
		_steer = clampf((hover_at.x - side / 2.0) / (side * 0.35), -1.0, 1.0)
	if _pad != 0.0:
		_steer = _pad
	# The current turns the bow; the rudder turns it back.
	heading += (_drng.randf_range(-1.0, 1.0) * num("drift", 0.9) + _steer * num("turn", 1.6)) * delta
	heading = clampf(heading, -0.9, 0.9)
	offset += sin(heading) * num("speed", 0.55) * delta
	_scroll += num("speed", 0.55) * side * 0.6 * delta
	_needle += _drng.randf_range(-1.0, 1.0) * num("wander", 6.0) * delta
	_bang = maxf(_bang - delta, 0.0)
	# The lighthouse.
	_flash_left = maxf(_flash_left - delta, 0.0)
	if time >= _next_flash:
		_flash_left = num("flash", 0.45)
		_next_flash = time + num("flash_every", 2.0)
	# The surf, louder the closer the rocks.
	_surf_wait = maxf(_surf_wait - delta, 0.0)
	if absf(offset) > 0.55 and _surf_wait <= 0.0:
		sfx("surf")
		_surf_wait = lerpf(1.2, 0.5, clampf((absf(offset) - 0.55) / 0.45, 0.0, 1.0))
	if absf(offset) >= 1.0:
		hits += 1
		_bang = 0.5
		pop(Vector2(side / 2.0, side * 0.6), tr("Rocks!"), RED)
		sfx("miss")
		judge(0.0)
		offset = signf(offset) * 0.6
		heading = -signf(offset) * 0.25   # pushed off, bow away from them
		return -num("crash", 0.18)
	var on := absf(offset) <= lane()
	judge(1.0 if on else 0.4, delta)
	if on:
		cue = tr("Steady: on course")
		return num("fill", 0.045) * delta
	cue = tr("Surf to the left!") if offset < 0.0 else tr("Surf to the right!")
	return -num("drain", 0.01) * delta


func has_autoplay() -> bool:
	return true


## A sailor who can't trust the compass: steers the bow towards where the
## light last flashed, and away from the surf it hears.
var _bot_light := 0.0
var _bot_seen := false


func autoplay(_delta: float) -> Dictionary:
	if _flash_left > 0.0 and visible_flash() > 0.25:
		_bot_light = light_bearing()
		_bot_seen = true
	var want := 0.0
	if _bot_seen:
		want = clampf(_bot_light * 1.5, -1.0, 1.0)
		_bot_light *= 0.98   # as the bow turns, the remembered light comes ahead
	if absf(offset) > 0.55:
		want = clampf(want - signf(offset) * 0.8, -1.0, 1.0)
	return {"fingers": {0: Vector2(side / 2.0 + want * side * 0.35, side * 0.75)}}


## How plain the flash is through the fog now, 0..1.
func visible_flash() -> float:
	if _flash_left <= 0.0:
		return 0.0
	return clampf(1.0 - num("fog", 0.5) * 0.8, 0.15, 1.0) * clampf(_flash_left / 0.15, 0.0, 1.0)


func targets() -> Array:
	return []


func _draw_pad(canvas: CanvasItem, _shadow: bool) -> void:
	var calm := AccessSettings.calm
	var mid := side / 2.0
	# The sea: wave marks scrolling past, slanted by the bow's turn.
	for i in 7:
		var y := fposmod(i * side / 7.0 + _scroll, side)
		for j in 3:
			var x := fposmod(j * side / 3.0 + i * 13.0 - offset * side * 0.5, side)
			var p := Vector2(x, y)
			canvas.draw_line(p, p + Vector2(6, 0).rotated(-heading * 0.6), Color("2ce8f5", 0.35), 1.0)
	# The rocks either side of the lane, closer as the boat drifts to them.
	for s: float in [-1.0, 1.0]:
		var near: float = clampf(1.0 - absf(s - offset) / 2.0, 0.0, 1.0)
		var edge: float = mid + s * lerpf(side * 0.62, side * 0.42, near)
		for k in 5:
			var ry := fposmod(k * side / 5.0 + _scroll * 0.8, side)
			canvas.draw_circle(Vector2(edge + s * 6.0, ry), 7.0, Color("3a4466"))
		# The surf's visual twin: white breakers along that side, as loud as it sounds.
		var loud: float = clampf((s * offset - 0.4) / 0.6, 0.0, 1.0)
		if loud > 0.0:
			for k in 6:
				var by := fposmod(k * side / 6.0 + _scroll * 0.8 + (0.0 if calm else sin(time * 5.0 + k) * 3.0), side)
				var bx: float = edge - s * 4.0
				canvas.draw_line(Vector2(bx, by), Vector2(bx - s * 6.0 * loud, by + 3.0), Color(WHITE, 0.4 + 0.6 * loud), 2.0)
	# The fog over the sea.
	canvas.draw_rect(Rect2(0, 0, side, side), Color("c0cbdc", clampf(num("fog", 0.5) * 0.55, 0.0, 0.7)))
	# The lighthouse flash across the top: ahead of the bow when on course.
	var seen := visible_flash()
	if seen > 0.0:
		var lx := mid + light_bearing() * side * 0.45
		canvas.draw_circle(Vector2(lx, 8.0), 6.0, Color(GOLD, seen))
		canvas.draw_line(Vector2(lx, 8.0), Vector2(lx, 22.0), Color(GOLD, seen * 0.6), 2.0)
	# The boat, its bow turned by the heading.
	var boat := Vector2(mid, side * 0.72)
	if _bang > 0.0 and not calm:
		boat.x += sin(_bang * 50.0) * 2.0
	var dir := Vector2.UP.rotated(heading)
	var hull := PackedVector2Array([boat + dir * 10.0, boat + dir.orthogonal() * 5.0 - dir * 6.0, boat - dir * 8.0, boat - dir.orthogonal() * 5.0 - dir * 6.0])
	canvas.draw_colored_polygon(hull, Color("b86f50"))
	hull.append(hull[0])
	canvas.draw_polyline(hull, Color("181425"), 1.0)
	# The compass in a corner: its needle wanders, no help.
	var c := Vector2(side - 12.0, side - 12.0)
	canvas.draw_circle(c, 8.0, Color("181425"))
	ring(canvas, c, 8.0, Color("c0cbdc"), 1.0)
	canvas.draw_line(c, c + Vector2.UP.rotated(_needle) * 6.0, RED, 1.0)
