extends FightMode
## Territory Snipping (issue #746; Deovandski approved it on 2026-12-13): the
## World Lore's dart game (Sports, Games and Passtime.md, and Hiromi's rules
## in Vol 2), on the board HusbandOutWorld's Playground plays it on (its
## content/territory-snipping.json and site/js/iso-darts.js): a round board
## of coloured territories, the tiny yellow centre worth 10, the ring round it
## 5, then 3, the big outer ones 1. Everyone throws at once, 10 darts each in
## 25 seconds. A dart claims its territory; a dart where the other player's
## dart is cancels both. The smaller the territory, the more it's worth.
##
## Tap where to throw: the dart lands near the tap. The rival throws on his
## own, and each rival has a habit to learn (`habit`: 0 goes for the centre,
## 1 sticks to the big outer ground, 2 works one side of the board); the
## tavern gives each town its own regular, the same every night. A sharp
## rival keeps his last darts to snipe Sinoi's best territory at the end
## (`rival_saves`). The round is the land game's 25-second clock: when it
## runs out, or every dart is thrown, more points wins (a draw loses: the
## house keeps the pot). The meter shows who's ahead.
##
## A controller or the keyboard moves a cursor and throws with A (the stage's
## usual cursor for a Tap game).

const RINGS := [
	{"r0": 0.0, "r1": 0.11, "n": 1, "colors": ["f2c12e"], "value": 10},
	{"r0": 0.11, "r1": 0.32, "n": 4, "colors": ["e8833a", "8e4fc7", "e8833a", "8e4fc7"], "value": 5},
	{"r0": 0.32, "r1": 0.62, "n": 8, "colors": ["3f9e4a", "3a7bd5", "3f9e4a", "c8443a", "3f9e4a", "3a7bd5", "3f9e4a", "c8443a"], "value": 3},
	{"r0": 0.62, "r1": 1.0, "n": 8, "colors": ["8e4fc7", "3f9e4a", "e8833a", "3f9e4a", "8e4fc7", "3f9e4a", "e8833a", "3f9e4a"], "value": 1},
]

var zones: Array = []      # {id, color, value, r0, r1, a0, a1} (radii as fractions of the board)
var darts: Array = []      # {at, who, zone}
var left := {"you": 10, "rival": 10}
var over := false
var _rival_next := 1.0
var _cool := 0.0
var _shown := 0.5           # the meter's share shown so far
var _rival_hits := {}  # zone id -> rival darts that landed there (the autoplay reads his habit)
var _rrng := RandomNumberGenerator.new()  # the rival's own hand, whatever Sinoi does


func _start() -> void:
	for ring in RINGS:
		var n := int(ring.n)
		var step := TAU / n
		var off := -PI / 4.0 if n == 4 else -PI / 2.0
		for i in n:
			zones.append({"id": zones.size(), "color": Color(str(ring.colors[i])), "value": int(ring.value), "r0": float(ring.r0), "r1": float(ring.r1), "a0": off + i * step, "a1": off + (i + 1) * step})
	var darts_each := int(num("darts", 10.0))
	left = {"you": darts_each, "rival": darts_each}
	_rrng.seed = hash("rival|%d" % rng.seed)
	_rival_next = num("rival_pace", 1.4) * _rrng.randf_range(0.4, 0.8)


func radius() -> float:
	return side * 0.44


## The territory at a point, or {} off the board.
func zone_at(at: Vector2) -> Dictionary:
	var off := (at - center()) / radius()
	var r := off.length()
	if r >= 1.0:
		return {}
	var a := off.angle()
	for z in zones:
		if r < float(z.r0) or r >= float(z.r1):
			continue
		if float(z.r0) == 0.0:
			return z
		var aa := a
		while aa < float(z.a0):
			aa += TAU
		while aa >= float(z.a0) + TAU:
			aa -= TAU
		if aa < float(z.a1):
			return z
	return {}


## A territory's middle.
func zone_centre(z: Dictionary) -> Vector2:
	if float(z.r0) == 0.0:
		return center()
	var r := (float(z.r0) + float(z.r1)) / 2.0
	return center() + Vector2.from_angle((float(z.a0) + float(z.a1)) / 2.0) * r * radius()


## The points each holds: a territory is its owner's.
func scores() -> Dictionary:
	var s := {"you": 0, "rival": 0}
	var owned := {}
	for d in darts:
		owned[int(d.zone)] = str(d.who)
	for id in owned:
		s[owned[id]] += int(zones[id].value)
	return s


func _land(who: String, at: Vector2) -> void:
	var z := zone_at(at)
	if who == "rival" and not z.is_empty():
		_rival_hits[int(z.id)] = int(_rival_hits.get(int(z.id), 0)) + 1
	if z.is_empty():
		if who == "you":
			pop(at, tr("Off the board"), RED)
		return
	for d in darts:
		if int(d.zone) == int(z.id) and str(d.who) != who:
			darts.erase(d)
			pop(at, tr("Cancelled!"), WHITE)
			sfx("tock")
			return
	darts.append({"at": at, "who": who, "zone": int(z.id)})
	if who == "you":
		pop(at, "+%d" % int(z.value), GREEN)
		sfx("hit")
	else:
		sfx("tick")


func touch(_index: int, at: Vector2, pressed: bool) -> float:
	if not pressed or over or int(left.you) <= 0 or _cool > 0.0:
		return 0.0
	left.you = int(left.you) - 1
	_cool = num("cool", 0.35)
	var spread := num("scatter", 5.0)
	_land("you", at + Vector2(rng.randfn(0.0, spread), rng.randfn(0.0, spread)))
	return 0.0


func _step(delta: float, _fingers: Dictionary) -> float:
	if over:
		return 0.0
	_cool = maxf(_cool - delta, 0.0)
	var s := scores()
	cue = tr("You %d · Rival %d") % [int(s.you), int(s.rival)]
	# A sharp rival keeps his last darts for the end, to snipe Sinoi's best.
	var saved := int(round(num("rival_saves", 0.0)))
	if int(left.rival) > 0 and time >= _rival_next and (int(left.rival) > saved or _late(2.5)):
		_rival_throw()
	var out := _meter_to(s)
	if int(left.you) <= 0 and int(left.rival) <= 0:
		over = true
		s = scores()
		if int(s.you) > int(s.rival):
			pop(center() + Vector2(0, -radius() - 6.0), tr("You win the board!"), GOLD)
			return out + 1.0
		pop(center() + Vector2(0, -radius() - 6.0), tr("The rival takes it") if int(s.you) < int(s.rival) else tr("A draw: the house keeps the pot"), RED)
		return out - 1.0
	return out


## The board's clock is the land game's (25 seconds, the lore's rule):
## when it runs out, more points wins.
func won_at_time_up() -> bool:
	var s := scores()
	return int(s.you) > int(s.rival)


## Under `seconds` left on the clock (always, with no clock).
func _late(seconds: float) -> bool:
	return clock_left >= 0.0 and clock_left <= seconds


## The meter shows who's ahead: half full when even.
func _meter_to(s: Dictionary) -> float:
	var target := 0.5 + clampf(float(int(s.you) - int(s.rival)) / 40.0, -0.45, 0.45)
	var step := target - _shown
	_shown = target
	return step


## The rival's dart, by his habit, a little off by his hand.
func _rival_throw() -> void:
	left.rival = int(left.rival) - 1
	# At the end he throws what he kept, quickly.
	var pace := 0.5 if _late(2.5) else num("rival_pace", 1.4)
	_rival_next = time + pace * _rrng.randf_range(0.7, 1.3)
	var mine := darts.filter(func(d): return str(d.who) == "rival").map(func(d): return int(d.zone))
	var options := zones.filter(func(z): return not mine.has(int(z.id)))
	if options.is_empty():
		options = zones
	if int(left.rival) < int(round(num("rival_saves", 0.0))):
		var snipe := _best_of("you")
		if not snipe.is_empty():
			options = [snipe]
	var habit := int(num("habit", 0.0)) % 3
	var weights := []
	for z in options:
		var w := 1.0
		match habit:
			0:
				w = float(z.value) * float(z.value)                 # the centre and the ring round it
			1:
				w = 6.0 if int(z.value) <= 1 else 1.0               # the big outer ground
			2:
				var c := zone_centre(z)
				w = 6.0 if c.x <= center().x + 2.0 else 0.5          # his side of the board
		weights.append(w)
	var total := 0.0
	for w in weights:
		total += w
	var pick := _rrng.randf() * total
	var chosen: Dictionary = options[0]
	for i in options.size():
		pick -= float(weights[i])
		if pick <= 0.0:
			chosen = options[i]
			break
	var spread := num("rival_scatter", 7.0)
	_land("rival", zone_centre(chosen) + Vector2(_rrng.randfn(0.0, spread), _rrng.randfn(0.0, spread)))


## The most valuable territory `who` holds, or {}.
func _best_of(who: String) -> Dictionary:
	var held := {}
	for d in darts:
		held[int(d.zone)] = str(d.who)
	var best: Dictionary = {}
	for id in held:
		if held[id] == who and (best.is_empty() or int(zones[id].value) > int(best.value)):
			best = zones[id]
	return best


func has_autoplay() -> bool:
	return true


## The most a dart can win: a territory nobody holds, the smallest first,
## away from where the rival keeps throwing (his habit); failing that, one
## of his to cancel.
func autoplay(_delta: float) -> Dictionary:
	if over or int(left.you) <= 0 or _cool > 0.0:
		return {}
	# Keep darts in hand to answer his: never throw ahead of him, until the
	# last moment.
	if int(left.you) <= int(left.rival) and not _late(0.8):
		return {}
	var held := {}
	for d in darts:
		held[int(d.zone)] = str(d.who)
	var ring_hits := {}
	for id in _rival_hits:
		var r := float(zones[id].r0)
		ring_hits[r] = int(ring_hits.get(r, 0)) + int(_rival_hits[id])
	var best: Dictionary = {}
	for z in zones:
		if held.get(int(z.id), "") == "you":
			continue
		var value := float(z.value) * (0.6 if held.has(int(z.id)) else 1.0)
		# A small territory is easy to miss: worth less to a shaky hand.
		value *= clampf((float(z.r1) - float(z.r0)) * radius() / (num("scatter", 5.0) * 2.5), 0.3, 1.0)
		# Where he keeps throwing, a claim won't last.
		value /= 1.0 + float(_rival_hits.get(int(z.id), 0)) + 0.3 * float(ring_hits.get(float(z.r0), 0))
		if best.is_empty() or value > float(best.get("_v", 0.0)):
			best = z.duplicate()
			best["_v"] = value
	if best.is_empty():
		return {}
	var at := zone_centre(best)
	return {"touches": [[0, at, true], [0, at, false]]}


func targets() -> Array:
	return [{"at": center(), "radius": radius()}]


func contrast_match() -> Color:
	return GREEN   # his claims stay bright; the rival's go grey


func _draw_pad(canvas: CanvasItem, _shadow: bool) -> void:
	var c := center()
	var big := radius()
	var held := {}
	for d in darts:
		held[int(d.zone)] = str(d.who)
	# The territories, outer ring first, then the lines between them.
	for i in range(zones.size() - 1, -1, -1):
		var z: Dictionary = zones[i]
		var col: Color = z.color
		if float(z.r0) == 0.0:
			canvas.draw_circle(c, float(z.r1) * big, col)
		else:
			var pts := PackedVector2Array()
			var steps := 8
			for k in steps + 1:
				pts.append(c + Vector2.from_angle(lerpf(float(z.a0), float(z.a1), float(k) / steps)) * float(z.r1) * big)
			for k in range(steps, -1, -1):
				pts.append(c + Vector2.from_angle(lerpf(float(z.a0), float(z.a1), float(k) / steps)) * float(z.r0) * big)
			canvas.draw_colored_polygon(pts, col)
		if held.has(int(z.id)):
			ring(canvas, zone_centre(z), 3.0, GREEN if held[int(z.id)] == "you" else RED, 1.0)
	for r in [0.11, 0.32, 0.62, 1.0]:
		ring(canvas, c, r * big, Color("181425"), 1.0)
	for z in zones:
		if float(z.r0) > 0.0:
			canvas.draw_line(c + Vector2.from_angle(float(z.a0)) * float(z.r0) * big, c + Vector2.from_angle(float(z.a0)) * float(z.r1) * big, Color("181425"), 1.0)
	for d in darts:
		var at: Vector2 = d.at
		var mine := str(d.who) == "you"
		canvas.draw_line(at, at + Vector2(4, -4), Color("c0cbdc"), 1.0)
		canvas.draw_circle(at, 1.5, WHITE if mine else RED)
	# Darts left: his along the bottom, the rival's along the top.
	for i in int(left.you):
		canvas.draw_rect(Rect2(4.0 + i * 4.0, side - 4.0, 2, 3), WHITE)
	for i in int(left.rival):
		canvas.draw_rect(Rect2(side - 6.0 - i * 4.0, 1.0, 2, 3), RED)
