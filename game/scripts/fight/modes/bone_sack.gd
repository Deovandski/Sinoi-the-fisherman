extends FightMode
## Bone Sack (issue #743; Deovandski approved it on 2026-12-13): the World
## Lore's tavern game (Sports, Games and Passtime.md: small pieces of bone are
## thrown from one spot into sacks hung at weird heights, and you take a big
## gulp of your drink every time you miss).
##
## Sacks swing on their ropes. Press and drag from Sinoi's hand the way to
## throw: the further the finger, the harder, and the first few dots of the
## bone's arc show where it's headed. Let go to throw. A bone
## in a sack fills the meter; a miss drains it a little, and the gulp that
## goes with it puts a little sway in his aim, a bit more with every miss (mild,
## and none at all with Generous timing on). Harder: the sacks swing faster
## and hang higher.
##
## A controller's stick (or the keyboard's arrows) aims the throw where it
## points; let the stick go to throw (`pad_direct`).

const GRAVITY := 300.0
const BONE_R := 1.5
const REACH := 75.0     # how far a full throw's aim goes

var sacks: Array = []    # {anchor, rope, phase, speed}
var bones: Array = []    # {at, v, done}
var aim := Vector2.ZERO  # the aim, from the hand (zero: none)
var aiming := false
var misses := 0


func _start() -> void:
	var count := int(roundf(num("sacks", 3.0)))
	for i in count:
		var x := side * (i + 1) / (count + 1.0)
		sacks.append({
			"x": x,
			"rope": side * rng.randf_range(num("high", 0.25), num("high", 0.25) + 0.15),
			"phase": rng.randf_range(0.0, TAU),
			"speed": num("swing", 1.2) * rng.randf_range(0.8, 1.2),
		})


## Where Sinoi throws from.
func hand() -> Vector2:
	return Vector2(side / 2.0, side - 12.0)


## Where a sack's mouth is now.
func sack_at(s: Dictionary, at_time := -1.0) -> Vector2:
	var t := time if at_time < 0.0 else at_time
	var swing := sin(t * float(s.speed) + float(s.phase)) * 0.45
	return Vector2(float(s.x), 0.0) + Vector2(sin(swing), cos(swing)) * float(s.rope)


## How wide a sack's mouth is.
func mouth() -> float:
	return num("mouth", 12.0)


## The gulps' sway on his aim now, in radians (none with Generous timing).
func sway() -> float:
	if AccessSettings.generous:
		return 0.0
	return sin(time * 2.3) * minf(misses * num("gulp", 0.03), 0.2)


## The throw's speed for an aim.
func throw_speed(at: Vector2) -> Vector2:
	return at.rotated(sway()) * num("power", 4.0)


func pad_direct() -> bool:
	return true


func pad_spot(stick: Vector2, _band: float) -> Vector2:
	return hand() + stick.limit_length(1.0) * REACH


func touch(_index: int, at: Vector2, pressed: bool) -> float:
	if pressed:
		aiming = true
		aim = (at - hand()).limit_length(REACH)
		return 0.0
	if aiming:
		aiming = false
		if aim.length() > 6.0:
			bones.append({"at": hand(), "v": throw_speed(aim), "done": false})
			sfx("tick")
		aim = Vector2.ZERO
	return 0.0


func _step(delta: float, fingers: Dictionary) -> float:
	if aiming and not fingers.is_empty():
		aim = ((fingers.values()[0] as Vector2) - hand()).limit_length(REACH)
	elif aiming and fingers.is_empty():
		touch(0, hand() + aim, false)
	var out := 0.0
	for b in bones:
		var before: Vector2 = b.at
		b.v += Vector2(0, GRAVITY) * delta
		b.at += b.v * delta
		# Into a sack: falling through its mouth.
		if b.v.y > 0.0:
			for s in sacks:
				var m := sack_at(s)
				if before.y <= m.y and b.at.y >= m.y and absf(b.at.x - m.x) <= mouth() / 2.0:
					b.done = true
					out += num("fill", 0.14)
					judge(1.0)
					pop(m + Vector2(0, -8), tr("In!"), GREEN)
					sfx("hit")
					break
		if not b.done and (b.at.y > side + 4.0 or b.at.x < -4.0 or b.at.x > side + 4.0):
			b.done = true
			misses += 1
			out -= num("miss", 0.04)
			judge(0.0)
			pop(hand() + Vector2(0, -14), tr("Gulp!"), RED)
			sfx("miss")
	bones = bones.filter(func(b): return not b.done)
	return out


func has_autoplay() -> bool:
	return true


## Aim for the nearest sack where it will be when the bone gets there, hold
## a moment, then let go.
func autoplay(delta: float) -> Dictionary:
	if not bones.is_empty():
		return {}
	var flight := 0.9   # long enough that the bone comes down into the mouth
	var best: Vector2 = Vector2.INF
	for s in sacks:
		var m := sack_at(s, time + flight + 0.2)
		if best == Vector2.INF or absf(m.x - hand().x) < absf(best.x - hand().x):
			best = m
	var d := best - hand()
	var v := Vector2(d.x / flight, (d.y - 0.5 * GRAVITY * flight * flight) / flight)
	var pull := (v / num("power", 4.0)).limit_length(REACH)
	# From his hand, as a person would drag (#1064), in
	# "bot_drag" seconds: a lesson takes its time (lessons.json).
	if not aiming:
		_bot_drag = 0.0
		return {"touches": [[0, hand(), true]]}
	_bot_drag = minf(_bot_drag + delta / maxf(num("bot_drag", 0.0), 0.001), 1.0)
	if _bot_drag >= 1.0 and aim.distance_to(pull) < 3.0:
		return {"touches": [[0, hand() + pull, false]]}
	return {"fingers": {0: hand() + pull * _bot_drag}}


var _bot_drag := 0.0


func targets() -> Array:
	return [{"at": hand(), "radius": REACH}]


func _draw_pad(canvas: CanvasItem, _shadow: bool) -> void:
	# The beam and the sacks on their ropes.
	canvas.draw_line(Vector2(0, 1), Vector2(side, 1), Color("733e39"), 2.0)
	for s in sacks:
		var m := sack_at(s)
		canvas.draw_line(Vector2(float(s.x), 0.0), m, Color("c28569"), 1.0)
		var body := Rect2(m + Vector2(-mouth() / 2.0, 0), Vector2(mouth(), mouth() * 0.9))
		canvas.draw_rect(body, Color("b86f50"))
		canvas.draw_rect(Rect2(body.position, Vector2(body.size.x, 2)), GOLD)   # the mouth, where a bone goes in
		canvas.draw_rect(body, Color("181425"), false, 1.0)
	for b in bones:
		canvas.draw_circle(b.at, BONE_R + 0.5, WHITE)
	# The aim and the first few dots of the throw.
	if aiming and aim.length() > 6.0:
		canvas.draw_line(hand(), hand() + aim, Color(WHITE, 0.5), 1.0)
		var v := throw_speed(aim)
		for k in range(1, 5):
			var t := k * 0.06
			canvas.draw_circle(hand() + v * t + Vector2(0, 0.5 * GRAVITY * t * t), 1.0, Color(GOLD, 1.0 - k * 0.2))
	draw_hero(canvas, hand() + Vector2(10, 2))
	canvas.draw_circle(hand(), BONE_R + 0.5, WHITE)


func contrast_match() -> Color:
	return GOLD
