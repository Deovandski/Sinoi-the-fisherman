extends FightMode
## Slingshot Cast (issue #168, Angry Birds style; chapter 11): press, drag
## back and let go. How far and which way you pulled sets where the lure
## lands, and the wind (the arrow on the water) pushes it sideways. Landing
## near the fish fills the meter; a wide miss drains it. Wait too long and
## the fish moves on.
##
## Seen from an isometric camera, like River Run (#598; Deovandski: "The top
## down style makes it hard to gauge how hard or easy it is to pull"): the
## slingshot stands on the near bank at the bottom left and the water runs
## away to the top right. Rings on the water mark a quarter, a half, three
## quarters and all of a full pull's reach, and the tension gauge beside the
## slingshot fills as you pull, with a tick for each ring: pull to the tick
## of the ring the fish is on. The lure flies in an arc over its shadow.
##
## Where the fish rose (#1030, from the jumping fish of Radica's Turbo Fishin'):
## in a fish's fight it leaps where the lure should land and rings spread from
## it, fading as it gets ready to move on. `rise` 0 leaves that out (Crack the
## Cocona, on the same code, has a shell there).
##
## The game still runs on the flat water seen from above (`target`, `anchor`,
## `landing`, in the box's pixels); only the drawing projects it. A drag on
## the screen becomes a pull on the water the way it looks (`to_world` for its
## direction), and as hard as the drag is long, whichever way it goes.

##
## A controller plays it as a slingshot (white paper chapter 16, step 7): pull
## the stick back to load and aim, as far as the stick goes, and A lets fly.
## Letting the stick go without A only eases the band. The d-pad and the arrow
## keys are all or nothing, so they walk the pouch about and it stays there.

const ANCHOR_Y := 0.62
const FLIGHT := 0.7    # seconds in the air
const RISE := 0.7      # seconds the fish's leap takes (#1030)
const RINGS := [0.25, 0.5, 0.75, 1.0]
const ISO := 0.85      # the camera's scale: box pixels per pixel of water

var target := Vector2(60, 30)
var wind := 0.0        # sideways push for this cast (pixels at landing)
var pulling := false
var _puller := 0        # the finger on the band (a controller's isn't number 0)
var pull_from := Vector2.ZERO
var pull := Vector2.ZERO   # on the water (from above), like the landing
var drag := Vector2.ZERO   # the same pull on the screen, from where it was pressed
var flying := false
var _flight := 0.0
var _land := Vector2.ZERO
var _wait := 0.0
var _bot: Array = []
var _bot_rest := 0.0


func anchor() -> Vector2:
	return Vector2(side / 2.0, side * ANCHOR_Y)


func max_pull() -> float:
	return side * 0.4


## Where a pull lands (before the wind): straight out the other way.
func landing(p: Vector2) -> Vector2:
	return anchor() - p * num("reach", 1.6) + Vector2(wind, 0)


func _start() -> void:
	_new_target()


# --- A controller (chapter 16, step 7) -------------------------------------------------------

const PAD_WALK := 0.8      # seconds a d-pad takes to walk the pouch a full pull
const PAD_EASE := 0.12     # seconds the band takes to follow a stick from end to end
const PAD_LEAST := 6.0     # a pull shorter than this doesn't fly (as for a finger)

var _stick := Vector2.ZERO
var _walks := false        # the last push was a d-pad's or a key's
var _on_pad := false       # a controller has the band


func pad_buttons() -> Array:
	return [JOY_BUTTON_A]


func pad_shows_stick() -> bool:
	return true


func pad_axis(stick: Vector2) -> void:
	# A stick passes through the values between; a d-pad jumps to the end, on
	# one of the eight ways.
	if stick != Vector2.ZERO:
		var eighth := stick.angle() / (PI / 4.0)
		var whole := is_equal_approx(stick.length(), 1.0) and absf(eighth - roundf(eighth)) < 0.001
		_walks = whole and (_walks or _stick == Vector2.ZERO)
	_stick = stick


func pad_button(button: int, pressed: bool) -> void:
	if button == JOY_BUTTON_A and pressed and _on_pad and pulling and pull.length() >= PAD_LEAST:
		_let_fly()


## The band under a controller, a frame at a time.
func _pad_pull(delta: float) -> void:
	if flying or (pulling and not _on_pad):
		return   # in the air, or a finger (or the CPU) has it
	if _walks:
		drag = (drag + _stick * max_drag() * delta / PAD_WALK).limit_length(max_drag())
	else:
		drag = drag.move_toward(_stick * max_drag(), max_drag() * delta / PAD_EASE)
	pull = pull_for(drag)
	_on_pad = drag.length() > 1.0
	pulling = _on_pad


func _let_fly() -> void:
	pulling = false
	_on_pad = false
	flying = true
	_flight = 0.0
	_land = landing(pull)
	drag = Vector2.ZERO
	sfx("tock")


## What the lesson's drawn controller does: the stick is the pull, and A
## lights as it's let go.
func pad_lesson(hands: Array) -> Dictionary:
	var out := {"stick": Vector2.ZERO, "dpad": Vector2.ZERO, "lit": []}
	if pulling:
		out.stick = drag / max_drag()
	for h in hands:
		if bool(h.get("lifted", false)):
			out.lit = [JOY_BUTTON_A]
	return out


## The farthest a full pull throws.
func max_reach() -> float:
	return max_pull() * num("reach", 1.6)


func _new_target() -> void:
	var w := num("wind", 10.0)
	wind = rng.randf_range(-w, w)
	# Only where a pull can reach, wind included (#180: corner targets were
	# out of reach, so the lure fell short "still on its way").
	for k in 30:
		target = Vector2(rng.randf_range(side * 0.15, side * 0.85), rng.randf_range(side * 0.08, side * 0.4))
		if (target - Vector2(wind, 0)).distance_to(anchor()) <= max_reach() * 0.85:
			break
	_wait = 0.0


# --- The camera (#598) ---------------------------------------------------------------------

## A step on the water (seen from above: x across, y back towards the bank)
## as a step on the screen: away from the bank is up and to the right,
## across to the right is down and to the right (2:1, as in River Run).
func iso(d: Vector2) -> Vector2:
	return Vector2(d.x - d.y, (d.x + d.y) * 0.5) * ISO


## The other way: a step on the screen as a step on the water.
func to_world(s: Vector2) -> Vector2:
	var x := s.x / ISO
	var y := s.y / ISO
	return Vector2((x + 2.0 * y) / 2.0, (2.0 * y - x) / 2.0)


## Where the slingshot stands on the screen.
func anchor_screen() -> Vector2:
	return Vector2(side * 0.19, side * 0.72)


## A point on the water, on the screen; `z` lifts it.
func screen(w: Vector2, z := 0.0) -> Vector2:
	return anchor_screen() + iso(w - anchor()) - Vector2(0.0, z)


## The longest drag on the screen: a full pull.
func max_drag() -> float:
	return max_pull() * ISO


## A drag on the screen as a pull on the water: the way it looks, as hard as
## it is long (a drag down isn't stronger than one across).
func pull_for(s: Vector2) -> Vector2:
	if s.length() < 0.01:
		return Vector2.ZERO
	return to_world(s).normalized() * s.length() / ISO


## 0 to 1: how hard the band is pulled.
func tension() -> float:
	return clampf(pull.length() / max_pull(), 0.0, 1.0) if pulling else 0.0


func touch(index: int, at: Vector2, pressed: bool) -> float:
	if flying:
		return 0.0
	if pressed and not pulling:
		pulling = true
		_puller = index
		pull_from = at
		pull = Vector2.ZERO
		drag = Vector2.ZERO
	elif not pressed and pulling and index == _puller:
		pulling = false
		if pull.length() < PAD_LEAST:
			return 0.0
		_let_fly()
	return 0.0


func _step(delta: float, fingers: Dictionary) -> float:
	if on_buttons:
		_pad_pull(delta)
	if pulling and not _on_pad and fingers.has(_puller):
		drag = ((fingers[_puller] as Vector2) - pull_from).limit_length(max_drag())
		pull = pull_for(drag)
	if flying:
		_flight += delta
		if _flight >= FLIGHT:
			flying = false
			return _score()
		return 0.0
	if not pulling:
		_wait += delta
		if _wait > num("patience", 5.0):
			judge(0.0)
			pop(screen(target), tr("It swam off"), RED)
			sfx("miss")
			_new_target()
			return -num("drain", 0.08) * 0.5
	return 0.0


func _score() -> float:
	var off := _land.distance_to(target)
	var r := num("radius", 12.0)
	var out := 0.0
	if off <= r:
		var closeness := 1.0 - off / r
		out = num("fill", 0.12) * (0.6 + 0.8 * closeness)
		judge(0.5 + 0.5 * closeness)
		pop(screen(target) + Vector2(0, -10), tr("Perfect!") if closeness > 0.7 else tr("In!"), GREEN)
		sfx("hit")
	else:
		out = -num("drain", 0.08)
		judge(0.0)
		pop(screen(_land) + Vector2(0, -8), tr("Missed"), RED)
		sfx("miss")
	_new_target()
	return out


func has_autoplay() -> bool:
	return true


## Works out the pull that lands on the fish (wind included), then drags it
## out on the screen over a few frames and lets go.
func autoplay(delta: float) -> Dictionary:
	if not _bot.is_empty():
		var s: Array = _bot.pop_front()
		return {"touches": [s]} if s.size() == 3 else {"fingers": {0: s[0]}}
	if flying or pulling:
		return {}
	_bot_rest += delta
	if _bot_rest < 0.4:
		return {}
	_bot_rest = 0.0
	var pull_want := (anchor() + Vector2(wind, 0) - target) / num("reach", 1.6)
	var want := iso(pull_want).normalized() * pull_want.length() * ISO
	var from := Vector2(side / 2.0, side * 0.4)
	_bot = [[0, from, true]]
	for k in range(1, 7):
		_bot.append([from + want * k / 6.0])
	_bot.append([0, from + want, false])
	return {}


# --- Drawing ------------------------------------------------------------------------------

const SHORE := Color("3e8948")
const SHORE_DARK := Color("265c42")
const SAND := Color("c28569")
const WOOD := Color("8f563b")


## A circle on the water, as the camera sees it.
func _water_circle(at: Vector2, r: float, points := 28) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in points + 1:
		out.append(screen(at + Vector2.from_angle(TAU * i / points) * r))
	return out


func _draw_pad(canvas: CanvasItem, _shadow: bool) -> void:
	var a := anchor()
	# The near bank, behind the slingshot.
	var bank := 0.05 * side
	var big := side * 2.0
	canvas.draw_colored_polygon(PackedVector2Array([screen(a + Vector2(-big, bank)), screen(a + Vector2(big, bank)), screen(a + Vector2(big, big)), screen(a + Vector2(-big, big))]), SAND)
	canvas.draw_colored_polygon(PackedVector2Array([screen(a + Vector2(-big, bank + 8.0)), screen(a + Vector2(big, bank + 8.0)), screen(a + Vector2(big, big)), screen(a + Vector2(-big, big))]), SHORE)
	canvas.draw_line(screen(a + Vector2(-big, bank)), screen(a + Vector2(big, bank)), SAND, 2.0)
	for i in 6:
		var t := screen(a + Vector2(-side * 0.6 + i * side * 0.25, bank + 10.0 + (i % 2) * 8.0))
		canvas.draw_line(t, t - Vector2(0, 3), SHORE_DARK, 1.0)
	# Ripples drifting across with the wind.
	for i in 9:
		var p := Vector2(fposmod(i * 37.0 + time * wind * 0.6, side * 1.4) - side * 0.2, side * (0.05 + 0.06 * i))
		if p.y < a.y - 4.0:
			var s := screen(p)
			canvas.draw_line(s, s + iso(Vector2(5, 0)), Color(WHITE, 0.18), 1.0)
	# How far a pull reaches: a dotted ring for each quarter of a full pull.
	for f in RINGS:
		var pts := _water_circle(a, max_reach() * f, 48)
		for i in range(0, pts.size() - 1, 2):
			var pa := pts[i]
			var pb := pts[i + 1]
			if pa.y < anchor_screen().y + 2.0:
				canvas.draw_line(pa, pb, Color(WHITE, 0.22 if f < 1.0 else 0.32), 1.0)
	# The wind, on the water: an arrow as long as its push.
	var w0 := Vector2(side / 2.0, side * 0.02)
	if absf(wind) > 1.0:
		var tip := screen(w0 + Vector2(wind, 0))
		var tail := screen(w0)
		canvas.draw_line(tail, tip, Color(WHITE, 0.7), 1.0)
		var back := (tail - tip).normalized() * 3.0
		canvas.draw_line(tip, tip + back + back.orthogonal() * 0.7, Color(WHITE, 0.7), 1.0)
		canvas.draw_line(tip, tip + back - back.orthogonal() * 0.7, Color(WHITE, 0.7), 1.0)
	# The fish: its shadow and the ring to land in, and how long it waits.
	var r := num("radius", 12.0)
	var left := clampf(1.0 - _wait / num("patience", 5.0), 0.0, 1.0)
	canvas.draw_colored_polygon(_water_circle(target, 3.5, 12), Color(0, 0, 0, 0.35))
	canvas.draw_polyline(_water_circle(target, r), Color(WHITE, 0.55), 1.0)
	if rises():
		_draw_rise(canvas, r, left)
	var arc := _water_circle(target, r + 3.0, 28)
	var n := int(round((arc.size() - 1) * left))
	if n >= 1:
		canvas.draw_polyline(arc.slice(0, n + 1), FAINT, 1.0)
	_draw_slingshot(canvas)
	_draw_gauge(canvas)
	if flying:
		var t := _flight / FLIGHT
		var on := a.lerp(_land, t)
		var height := sin(t * PI) * (14.0 + a.distance_to(_land) * 0.25)
		var shadow := screen(on)
		canvas.draw_colored_polygon(_water_circle(on, 2.0, 8), Color(0, 0, 0, 0.3))
		canvas.draw_circle(shadow - Vector2(0, height + 10.0), 2.0, GOLD)
		canvas.draw_circle(shadow - Vector2(0.5, height + 10.5), 0.8, WHITE)


## Whether a fish shows itself where the lure should land (#1030).
func rises() -> bool:
	return num("rise", 0.0) > 0.0


## The fish's leap at the start of its wait, then the rings it left,
## spreading and fading until it moves on.
func _draw_rise(canvas: CanvasItem, r: float, left: float) -> void:
	for i in 3:
		var u := fposmod(time * 0.55 + i / 3.0, 1.0)
		canvas.draw_polyline(_water_circle(target, r * (0.35 + u * 1.1), 20), Color(WHITE, (1.0 - u) * 0.6 * left), 1.0)
	var t := _wait / RISE
	if t >= 1.0 or flying:
		return
	var at := screen(target, sin(t * PI) * 16.0 + 2.0)
	var tilt := -0.8 + 1.6 * t
	if fish_art != null:
		var s := fish_art.get_size()
		canvas.draw_set_transform(at, tilt)
		canvas.draw_texture_rect(fish_art, Rect2(-s / 2.0, s), false)
		canvas.draw_set_transform(Vector2.ZERO)
	else:
		var pts := PackedVector2Array()
		for i in 12:
			var a := i * TAU / 12.0
			pts.append(at + Vector2(cos(a) * 7.0, sin(a) * 3.0).rotated(tilt))
		canvas.draw_colored_polygon(pts, Color("8fb3c9"))


## The slingshot: two posts with the band between them, pulled back to the
## pouch under the finger.
func _draw_slingshot(canvas: CanvasItem) -> void:
	var base := anchor_screen()
	var left := base + iso(Vector2(0, 4)) + iso(Vector2(-5, 0))
	var right := base + iso(Vector2(0, 4)) + iso(Vector2(5, 0))
	var lift := Vector2(0, 12)
	canvas.draw_line(left, left - lift, WOOD, 2.0)
	canvas.draw_line(right, right - lift, WOOD, 2.0)
	var top := base - Vector2(0, 10)
	if pulling:
		var pouch := top + drag
		var col := _tension_colour(tension())
		canvas.draw_line(left - lift, pouch, col, 1.0)
		canvas.draw_line(right - lift, pouch, col, 1.0)
		canvas.draw_circle(pouch, 2.5, GOLD)
		# Only the start of the way it will go: the rest is the skill.
		var dir := iso(-pull.normalized())
		canvas.draw_line(top, top + dir * minf(pull.length() * ISO, 14.0), FAINT, 1.0)
		if on_buttons and pull.length() >= PAD_LEAST:   # loaded: A lets fly
			var glyph := button_glyph(JOY_BUTTON_A)
			if glyph != null:
				canvas.draw_texture(glyph, (base + Vector2(12, -30) - glyph.get_size() / 2.0).round())
	else:
		canvas.draw_line(left - lift, right - lift, Color(GOLD, 0.6), 1.0)
		if not flying:
			canvas.draw_circle(top, 2.0, GOLD)


## Green while gentle, gold in the middle, red near a full pull.
static func _tension_colour(t: float) -> Color:
	return GREEN.lerp(GOLD, t * 2.0) if t < 0.5 else GOLD.lerp(RED, (t - 0.5) * 2.0)


## The tension gauge (#598), bottom right: fills as the band is pulled, with
## a tick for each ring on the water.
func _draw_gauge(canvas: CanvasItem) -> void:
	var h := roundf(side * 0.42)
	var bar := Rect2(side - 12.0, side - 8.0 - h, 6.0, h)
	canvas.draw_rect(bar.grow(1.0), Color(0, 0, 0, 0.45))
	var t := tension()
	if t > 0.0:
		var fill := roundf(h * t)
		canvas.draw_rect(Rect2(bar.position.x, bar.end.y - fill, bar.size.x, fill), _tension_colour(t))
	for f in RINGS:
		var y := roundf(bar.end.y - h * f)
		canvas.draw_line(Vector2(bar.position.x - 3.0, y), Vector2(bar.position.x, y), Color(WHITE, 0.6), 1.0)
	canvas.draw_rect(bar, Color(WHITE, 0.5), false, 1.0)
