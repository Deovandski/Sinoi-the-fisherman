extends FightMode
## Harpoon Swing (issue #168, the swaying aim of Deo's IsoDarts and
## PerfectEgg's "stop the swing"; chapter 11): the aim sways back and forth
## over a big fish circling below. Tap to throw when it's over the fish:
## the middle of the fish fills more. A throw that misses drains, and the
## fish dives if you take too long.
##
## #614 (Deovandski): "Add a 'Launch harpoon' button with an icon. Available
## on controller/mouse/touch. That way touch users can use the button and have
## the screen visible": a button along the bottom of the box throws (a tap
## anywhere still does too); a mouse click and a controller's A land on it.
## "Also add an alt mode where the harpoon swings goes off screen and comes
## the other side": each time the game starts it picks the swing that bounces
## from side to side, or ('wrap_chance') one that sweeps one way, off the edge
## and back in from the other side, at the same average speed.

var aim := Vector2(60, 60)
var fish := Vector2(60, 60)
var _reload := 0.0
var _wait := 0.0
var _splash := Vector2(-1, -1)
var _splash_time := 0.0
var _phase := 0.0
## True: the aim sweeps off one side and back in the other (#614).
var wraps := false
var _dir := 1.0
var _pressed := 0.0   # > 0: the button just pressed


func fish_radius() -> float:
	return num("fish", 10.0)


func _start() -> void:
	_phase = rng.randf() * TAU
	wraps = rng.randf() < num("wrap_chance", 0.5)
	_dir = 1.0 if rng.randf() < 0.5 else -1.0
	_update(0.0)


## The Launch harpoon button (#614), along the bottom of the box.
func button() -> Rect2:
	return Rect2(side * 0.2, side - 17.0, side * 0.6, 15.0)


func _update(_delta: float) -> void:
	var c := num("circle", 0.6)
	fish = Vector2(side / 2.0 + cos(time * c) * side * 0.25, side / 2.0 + sin(time * c * 1.3) * side * 0.22)
	# The aim swings side to side across the fish's line; at higher levels
	# it also bobs up and down off it.
	var s := num("sway", 1.6)
	var reach := side * 0.42
	var x := side / 2.0 + sin(time * s + _phase) * reach
	if wraps:
		# One way only, off the edge and back in the other side (#614), as
		# fast on average as the bouncing swing.
		var span := side + 24.0
		x = fposmod(side / 2.0 + _dir * (time * s * reach * 2.0 / PI + _phase * 10.0), span) - 12.0
	aim = Vector2(x, fish.y + sin(time * s * 1.9) * fish_radius() * num("bob", 0.0) * 1.6)


## A controller's A and a mouse's click press the Launch harpoon button
## (#614; until then the A rode with the aim, #600).
func fixed_spot() -> Vector2:
	return button().get_center()


func draws_spot() -> bool:
	return true


func touch(_index: int, at: Vector2, pressed: bool) -> float:
	if pressed and button().grow(3.0).has_point(at):
		_pressed = 0.15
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
	_pressed = maxf(_pressed - delta, 0.0)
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


## Throws as the aim passes closest to the fish's middle (the health pass:
## throwing the moment it came within reach hit the fish's edge, so the best
## player filled less than a late one). Takes any hit before the fish dives
## (issue #338: on hard, with the aim bobbing, the middle seldom came in time).
var _auto_rel := Vector2.INF


func autoplay(delta: float) -> Dictionary:
	var rel := aim - fish
	var last := _auto_rel
	_auto_rel = rel
	if _reload > 0.0 or last == Vector2.INF or delta <= 0.0:
		return {}
	var picky := 0.45 if _wait < num("patience", 5.0) * 0.5 else 0.85
	var r := fish_radius()
	if rel.length() >= r:
		return {}
	# Where it's heading: the closest it will come, and when.
	var v := (rel - last) / delta
	var soon := 0.0 if v.length_squared() < 0.0001 else -rel.dot(v) / v.length_squared()
	var closest := (rel + v * clampf(soon, 0.0, 1.0)).length()
	# Throw now if this is as close as it gets (or close enough to the middle).
	if soon <= delta or rel.length() < r * 0.15 or (closest > r * picky and rel.length() < r * picky):
		if rel.length() < r * picky or soon <= delta and rel.length() < r * 0.85:
			var at := button().get_center()
			return {"touches": [[0, at, true], [0, at, false]]}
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
	_draw_button(canvas)


## The Launch harpoon button (#614): a harpoon icon and the words, gold while
## it's ready, dim while the next harpoon's on its way.
func _draw_button(canvas: CanvasItem) -> void:
	var r := button()
	var ready := _reload <= 0.0
	canvas.draw_rect(r, Color(0, 0, 0, 0.55 if _pressed <= 0.0 else 0.3))
	canvas.draw_rect(r, Color(GOLD if ready else WHITE, 1.0 if ready else 0.35), false, 1.0)
	var ink := Color(GOLD if ready else WHITE, 1.0 if ready else 0.4)
	# On a controller the button's own A, flashing while it's ready;
	# otherwise the harpoon: a shaft with a barbed head, pointing up.
	var glyph := ButtonGlyph.for_action("finger_1", "", ButtonGlyph.box_style()) if on_buttons else null
	if glyph != null:
		var pulse := 0.5 + 0.5 * sin(time * TAU * 1.5) if ready else 0.0
		var g := glyph.get_size()
		canvas.draw_texture_rect(glyph, Rect2((Vector2(r.position.x + 9.0, r.get_center().y) - g / 2.0).round(), g), false, Color(1, 1, 1, 0.45 + 0.55 * pulse if ready else 0.35))
	else:
		var base := Vector2(r.position.x + 9.0, r.end.y - 3.0)
		var tip := base + Vector2(0, -9)
		canvas.draw_line(base, tip, ink, 1.0)
		canvas.draw_colored_polygon(PackedVector2Array([tip + Vector2(0, -2), tip + Vector2(-2, 2), tip + Vector2(2, 2)]), ink)
		canvas.draw_line(base + Vector2(-2, 0), base + Vector2(2, 0), ink, 1.0)
	var words := tr("Launch harpoon")
	var size := 7
	var font := ThemeDB.fallback_font
	while size > 4 and font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, AccessSettings.text_size(size)).x > r.size.x - 20.0:
		size -= 1
	text(canvas, Vector2(r.get_center().x + 5.0, r.get_center().y), words, ink, size)
