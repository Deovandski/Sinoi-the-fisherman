class_name TouchHelper
extends RefCounted
## The touch standard's pictures (issue #333, white paper chapter 14), drawn
## in code in one place: the finger (code only, never art: Deovandski,
## 2026-12-06), the looping helper for each kind of touch on the intro card
## and the section banner, and the marks the fight box puts on fingers and
## targets (arrows, ticks, corner arrows).
##
##   TouchHelper.draw(canvas, Rect2(0, 0, 40, 60), "tap", time)   # the helper, looping
##   TouchHelper.finger(canvas, tip, pressed)                      # a finger pointing up
##   TouchHelper.corner_arrows(canvas, spot, radius, color)        # a spot to tap

const SKIN := Color("e8b796")
const SKIN_DARK := Color("b86f50")
const NAIL := Color("f6d6bd")
const LINE := Color("3e2731")
const GOLD := Color("ffd166")
const GREEN := Color("06d6a0")
const RED := Color("ef476f")
const WHITE := Color("eef6fa")
## One loop of a helper (seconds).
const LOOP := 1.6


## A pixel finger pointing up with its tip at `tip`, the hand below it.
## `pressed` adds a ring round the tip; `left` draws the other hand (Left-handed
## layout, #1064).
static func finger(canvas: CanvasItem, tip: Vector2, pressed := false, alpha := 1.0, left := false) -> void:
	tip = tip.round()
	var w := 7.0
	var body := Rect2(tip + Vector2(-w / 2.0, 0.0), Vector2(w, 16.0))
	var palm := Rect2(tip + Vector2(-w / 2.0 - (6.0 if left else 3.0), 15.0), Vector2(w + 9.0, 8.0))
	canvas.draw_rect(body.grow(1.0), Color(LINE, alpha))
	canvas.draw_rect(palm.grow(1.0), Color(LINE, alpha))
	canvas.draw_rect(body, Color(SKIN, alpha))
	canvas.draw_rect(palm, Color(SKIN, alpha))
	canvas.draw_rect(Rect2(body.position + Vector2(1.0, 1.0), Vector2(w - 2.0, 4.0)), Color(NAIL, alpha))
	canvas.draw_rect(Rect2(body.position + Vector2(0.0, 9.0), Vector2(w, 1.0)), Color(SKIN_DARK, alpha))
	canvas.draw_rect(Rect2(palm.position + Vector2(5.0 if left else w + 3.0, 0.0), Vector2(1.0, 5.0)), Color(SKIN_DARK, alpha))
	if pressed:
		FightMode.ring(canvas, tip, 4.0, Color(WHITE, 0.8 * alpha), 1.0)


## The helper for a kind of touch, looping, centred in `rect`: the same
## picture for every mode of that kind. `t` is the time in seconds.
static func draw(canvas: CanvasItem, rect: Rect2, kind: String, t: float) -> void:
	var c := rect.get_center() + Vector2(0.0, -8.0)
	var loop := fmod(t, LOOP) / LOOP
	match kind:
		"follow":
			# A cursor above the finger, on its target, the line between them.
			var p := c + Vector2(sin(loop * TAU) * 9.0, -12.0 + cos(loop * TAU) * 4.0)
			FightMode.ring(canvas, p, 6.0, GOLD, 1.0)
			canvas.draw_line(p + Vector2(0.0, 5.0), p + Vector2(0.0, 24.0), Color(GREEN, 0.9), 3.0)
			FightMode.ring(canvas, p, 3.5, GREEN, 2.0)
			finger(canvas, p + Vector2(0.0, 24.0))
		"slide":
			var x := sin(loop * TAU) * 11.0
			canvas.draw_line(c + Vector2(-16.0, 0.0), c + Vector2(16.0, 0.0), Color(1, 1, 1, 0.25), 1.0)
			for s in [-1.0, 1.0]:
				arrow_head(canvas, c + Vector2(s * 18.0, 0.0), Vector2(s, 0.0), Color(GOLD, 0.8))
			FightMode.ring(canvas, c + Vector2(x, 0.0), 9.0, Color(WHITE, 0.7), 2.0)
			finger(canvas, c + Vector2(x, 0.0), true)
		"tap":
			FightMode.ring(canvas, c, 7.0, Color(WHITE, 0.8), 1.0)
			corner_arrows(canvas, c, 7.0, GOLD)
			var down := loop > 0.4 and loop < 0.6
			if down:
				FightMode.ring(canvas, c, 10.0 + (loop - 0.4) * 30.0, Color(GOLD, 0.6), 1.0)
			finger(canvas, c + Vector2(0.0, 0.0 if down else 6.0), down)
		"timing":
			# Press and hold anywhere, let go when it's time: the ring fills.
			var held := loop < 0.75
			FightMode.ring(canvas, c, 9.0, Color(WHITE, 0.3), 1.0)
			if held:
				FightMode.progress_arc(canvas, c, 9.0, loop / 0.75, GOLD, 2.0)
			finger(canvas, c + Vector2(0.0, 0.0 if held else 6.0), held)
		"swipe":
			var u := clampf(loop * 1.6, 0.0, 1.0)
			var from := c + Vector2(-14.0, 0.0)
			var to := c + Vector2(14.0, 0.0)
			for k in 5:
				canvas.draw_circle(from.lerp(to, maxf(0.0, u - k * 0.08)), 2.5 - k * 0.4, Color(GOLD, 0.6 - k * 0.1))
			arrow_head(canvas, to + Vector2(5.0, 0.0), Vector2.RIGHT, GOLD)
			finger(canvas, from.lerp(to, u), u < 1.0)
		"shake":
			# The phone, shaking.
			var a := sin(loop * TAU * 3.0) * 0.35
			var phone := PackedVector2Array()
			for corner in [Vector2(-6, -10), Vector2(6, -10), Vector2(6, 10), Vector2(-6, 10)]:
				phone.append(c + (corner as Vector2).rotated(a))
			canvas.draw_colored_polygon(phone, Color("3d6680"))
			phone.append(phone[0])
			canvas.draw_polyline(phone, WHITE, 1.0)
			for s in [-1.0, 1.0]:
				canvas.draw_arc(c, 14.0, PI / 2.0 - s * PI / 2.0 - 0.5, PI / 2.0 - s * PI / 2.0 + 0.5, 6, Color(GOLD, 0.7), 1.0)


## A light turned on behind a part of the pad to touch (issue #411; Deo,
## 2026-12-07: "a highlight of the actual section. Like a light turned on
## behind it"): the whole area glows warm and pulses gently, with a bright
## rim, in place of corner arrows. `zone` is one of
##   {"circle": [centre, radius]}
##   {"ring": [centre, inner radius, outer radius]}
##   {"rect": Rect2}
## A tap mode gives it in a target's "zone" (FightMode.targets()).
const ZONE_LIGHT := Color(1.0, 0.97, 0.82)


static func zone_light(canvas: CanvasItem, zone: Dictionary, time: float) -> void:
	var a := 0.42 + 0.12 * sin(time * TAU * 1.5)
	var fill := Color(ZONE_LIGHT, a)
	var rim := Color(ZONE_LIGHT, 0.85)
	if zone.has("circle"):
		var c: Vector2 = zone.circle[0]
		var r := float(zone.circle[1])
		canvas.draw_circle(c, r, fill)
		FightMode.ring(canvas, c, r, rim, 1.0)
	elif zone.has("ring"):
		var c: Vector2 = zone.ring[0]
		var r0 := float(zone.ring[1])
		var r1 := float(zone.ring[2])
		FightMode.ring(canvas, c, (r0 + r1) / 2.0, fill, r1 - r0)
		FightMode.ring(canvas, c, r0, rim, 1.0)
		FightMode.ring(canvas, c, r1, rim, 1.0)
	elif zone.has("rect"):
		var box: Rect2 = zone.rect
		canvas.draw_rect(box, fill)
		canvas.draw_rect(box, rim, false, 1.0)


## Four arrows at the corners of a spot to tap, pointing in at its centre.
static func corner_arrows(canvas: CanvasItem, at: Vector2, radius: float, color: Color) -> void:
	for d in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		var inward: Vector2 = -(d as Vector2).normalized()
		var tip: Vector2 = at - inward * (radius + 2.0)
		canvas.draw_line(tip - inward * 5.0, tip, color, 1.0)
		arrow_head(canvas, tip, inward, color)


## A small filled arrow head with its tip at `tip`, pointing along `dir`.
static func arrow_head(canvas: CanvasItem, tip: Vector2, dir: Vector2, color: Color, size := 3.0) -> void:
	var d := dir.normalized()
	var side_v := d.orthogonal() * size * 0.8
	canvas.draw_colored_polygon(PackedVector2Array([tip + d, tip - d * size + side_v, tip - d * size - side_v]), color)


## The arrow that says where a finger should go: inside the cursor's ring
## (a gap mode, where the ring is in plain view), or on the edge of the ring
## round the fingertip pointing out (no gap: the finger covers the middle).
static func pointer(canvas: CanvasItem, at: Vector2, dir: Vector2, radius: float, color: Color, inside: bool) -> void:
	if dir.length() < 0.5:
		return
	var d := dir.normalized()
	if inside:
		arrow_head(canvas, at + d * (radius - 2.0), d, color, 3.5)
	else:
		arrow_head(canvas, at + d * (radius + 6.0), d, color, 4.5)


## A tick in the middle of a ring: right where it should be.
static func tick(canvas: CanvasItem, at: Vector2, color: Color) -> void:
	canvas.draw_line(at + Vector2(-2.5, 0.0), at + Vector2(-0.5, 2.0), color, 1.0)
	canvas.draw_line(at + Vector2(-0.5, 2.0), at + Vector2(2.5, -2.0), color, 1.0)
