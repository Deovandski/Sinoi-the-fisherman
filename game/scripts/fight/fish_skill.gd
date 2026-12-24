class_name FishSkill
extends RefCounted
## A fish's lore skill as a short twist over whatever game its section plays
## (issue #741; proposals doc F10, approved by Deovandski with no changes).
## The skills and their numbers are in data/fish_skills.json; a section names
## one with "skill" in fish.json. FishFight hands it to the mode it makes
## (FightMode.fish_skill), and FightStage steps it and draws it over the box,
## so no game's own code changes and the controls are the host game's.
##
## - stillwater (Luchuka): the box goes still and hides the game for a moment.
## - flash_school (Sabala): silver decoy flashes across the box.
## - heat_bloom (Salauo): a boiling zone drifts about; a finger in it drains
##   the meter.
## - tremor (Bagnazu): the box shakes for a moment. Off with Generous timing
##   and with Reduce flashing and motion.
## - shock (Fihi): the box crackles, then the shock lands: a finger still on
##   the box takes it, a lifted one doesn't.
## - stun (Ptaina): its hum freezes the game for a moment (freezes()). Off with
##   Generous timing.
##
## Fog (the Gufajira's Sea Steam, on foggy weather) isn't a fish's: it's
## FightStage.fog, drawn with draw_fog() below. Off with Generous timing.
## The bursts are live, like the rest of a fight (the line's rolls, #636).

const PATH := "res://data/fish_skills.json"
const SILVER := Color("eef6fa")    # FightMode.WHITE
const RED := Color("ef476f")       # FightMode.RED
const GOLD := Color("ffd166")      # FightMode.GOLD
const CYAN := Color("4cc9f0")      # FightMode.CYAN

static var _data := {}

var id := ""
var rules := {}
var rng := RandomNumberGenerator.new()
var time := 0.0
var burst := 0.0          # seconds left of the burst (0: none)
var _wait := -1.0         # seconds to the next burst (-1: roll it)
var _flashes: Array = []  # [Vector2 (0..1), angle] for this burst
var zone := Vector2(0.5, 0.5)   # heat_bloom: the boil's middle, 0..1
var _zone_way := Vector2.RIGHT
var announced := false    # the first burst says the skill's name
var _shake_at := Vector2.ZERO
var _jump := 0.0
var shocked := false      # shock: a finger took this one


static func data() -> Dictionary:
	if _data.is_empty():
		var f := FileAccess.open(PATH, FileAccess.READ)
		if f != null:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary:
				_data = parsed
	return _data


static func exists(skill_id: String) -> bool:
	return data().get("skills", {}).has(skill_id)


## A skill by its id, or null for "" or an unknown one.
static func make(skill_id: String) -> FishSkill:
	if not exists(skill_id):
		return null
	var s := FishSkill.new()
	s.id = skill_id
	s.rules = data().skills[skill_id]
	s.rng.randomize()
	s.zone = Vector2(s.rng.randf_range(0.3, 0.7), s.rng.randf_range(0.3, 0.7))
	s._zone_way = Vector2.from_angle(s.rng.randf_range(0.0, TAU))
	return s


## The lore's name, for the banner.
func title() -> String:
	return str(rules.get("name", id))


## Whether it's on now: the section's difficulty has reached its `from`, and
## the accessibility settings allow it.
func active(difficulty: float) -> bool:
	if difficulty < float(rules.get("from", 0.0)) - 0.0001:
		return false
	if id == "tremor" and (AccessSettings.generous or AccessSettings.calm):
		return false
	if id == "stun" and AccessSettings.generous:
		return false
	return true


## Whether the game stands still right now (stun): FightStage skips its step.
func freezes() -> bool:
	return id == "stun" and burst > 0.0


## Whether the shock is on the box right now (shock), its warning over.
func shocks() -> bool:
	return id == "shock" and burst > 0.0 and burst <= _shock_time()


## How long a shock stays on the box, after its warning.
func _shock_time() -> float:
	return maxf(float(rules.get("lasts", 1.2)) - float(rules.get("warn", 0.8)), 0.05)


## One frame. `fingers` are in pad space; returns the meter change (the boil).
func step(delta: float, difficulty: float, fingers: Dictionary, side: float) -> float:
	time += delta
	if not active(difficulty):
		burst = 0.0
		return 0.0
	if id == "heat_bloom":
		return _boil(delta, fingers, side)
	if burst > 0.0:
		burst = maxf(burst - delta, 0.0)
		if id == "tremor":
			_jump -= delta
			if _jump <= 0.0:
				_jump = 0.06
				var p := int(rules.get("pixels", 2))
				_shake_at = Vector2(rng.randi_range(-p, p), rng.randi_range(-p, p))
		if shocks() and not shocked and not fingers.is_empty():
			shocked = true
			return -float(rules.get("hit", 0.05))
		return 0.0
	if _wait < 0.0:
		_wait = _roll_wait()
	_wait -= delta
	if _wait <= 0.0:
		_wait = _roll_wait()
		burst = float(rules.get("lasts", 0.6))
		if id == "shock":
			shocked = false
			if AccessSettings.generous:
				burst += float(rules.get("generous_warn", 0.5))
		if id == "flash_school":
			_flashes.clear()
			for i in int(rules.get("decoys", 5)):
				_flashes.append([Vector2(rng.randf_range(0.1, 0.9), rng.randf_range(0.1, 0.9)), rng.randf_range(-0.6, 0.6)])
	return 0.0


func _roll_wait() -> float:
	var every: Array = rules.get("every", [3.0, 5.0])
	return rng.randf_range(float(every[0]), float(every[1]))


## The boil drifts about; a finger in it drains the meter.
func _boil(delta: float, fingers: Dictionary, side: float) -> float:
	burst = 1.0
	_zone_way = _zone_way.rotated(rng.randf_range(-0.8, 0.8) * delta)
	var next := zone + _zone_way * 0.06 * delta
	if next.x < 0.2 or next.x > 0.8:
		_zone_way.x = -_zone_way.x
	if next.y < 0.2 or next.y > 0.8:
		_zone_way.y = -_zone_way.y
	zone = next.clamp(Vector2(0.2, 0.2), Vector2(0.8, 0.8))
	var r := float(rules.get("radius", 0.17)) * side
	for f in fingers.values():
		if (f as Vector2).distance_to(zone * side) <= r:
			return -float(rules.get("drain", 0.06)) * delta
	return 0.0


## The box's shake right now (tremor), in pixels.
func offset() -> Vector2:
	if id != "tremor" or burst <= 0.0:
		return Vector2.ZERO
	return _shake_at


## Drawn over the game in the box (pad space, `side` wide).
func draw(canvas: CanvasItem, side: float, water: Color) -> void:
	if burst <= 0.0:
		return
	match id:
		"stillwater":
			# The water goes still and hides what's under it, fading in and out.
			var lasts := maxf(float(rules.get("lasts", 0.9)), 0.01)
			var u := 1.0 - burst / lasts
			var fade := clampf(minf(u, 1.0 - u) / 0.2, 0.0, 1.0)
			canvas.draw_rect(Rect2(0, 0, side, side), Color(water, float(rules.get("cover", 0.85)) * fade))
			for i in 3:
				var y := side * (0.3 + 0.2 * i)
				canvas.draw_line(Vector2(side * 0.15, y), Vector2(side * 0.85, y), Color(SILVER, 0.12 * fade), 1.0)
		"flash_school":
			# The school's stripes flicker at once: decoys everywhere.
			var calm := AccessSettings.calm
			var on := calm or int(time * 20.0) % 2 == 0
			if not on:
				return
			for f in _flashes:
				var at: Vector2 = (f[0] as Vector2) * side
				var dir := Vector2.from_angle(float(f[1]))
				canvas.draw_line(at - dir * 5.0, at + dir * 5.0, Color(SILVER, 0.5 if calm else 0.9), 2.0)
				canvas.draw_line(at - dir * 3.0 + Vector2(0, 2), at + dir * 3.0 + Vector2(0, 2), Color(SILVER, 0.35 if calm else 0.6), 1.0)
		"heat_bloom":
			# The boil: a ring of bubbles, hot at the edge.
			var r := float(rules.get("radius", 0.17)) * side
			var at := zone * side
			canvas.draw_circle(at, r, Color(RED, 0.18))
			canvas.draw_arc(at, r, 0.0, TAU, 24, Color(RED, 0.7), 1.0)
			for i in 6:
				var a := i * TAU / 6.0 + time * 0.7
				var k := fposmod(time * 1.5 + i * 0.37, 1.0)
				canvas.draw_arc(at + Vector2.from_angle(a) * r * k * 0.8, 1.0 + k * 1.5, 0.0, TAU, 8, Color(SILVER, 0.6 * (1.0 - k)), 1.0)
		"shock":
			_draw_shock(canvas, side)
		"stun":
			# The hum: rings from the middle, and the box paler while it's still.
			canvas.draw_rect(Rect2(0, 0, side, side), Color(CYAN, 0.12))
			var middle := Vector2(side, side) / 2.0
			for i in 3:
				var k := (i + 1) / 4.0 if AccessSettings.calm else fposmod(time * 1.6 + i / 3.0, 1.0)
				canvas.draw_arc(middle, side * 0.5 * k, 0.0, TAU, 32, Color(CYAN, 0.8 * (1.0 - k)), 1.0)


## The shock: the box's edge fills in gold as the warning runs, then bolts
## cross it while the shock lands (red where a finger took it). With Reduce
## flashing and motion the bolts stand still.
func _draw_shock(canvas: CanvasItem, side: float) -> void:
	if not shocks():
		var whole := maxf(float(rules.get("warn", 0.8)), 0.01)
		var near := clampf(1.0 - (burst - _shock_time()) / whole, 0.0, 1.0)
		var w := 1.0 + roundf(2.0 * near)
		canvas.draw_rect(Rect2(w / 2.0, w / 2.0, side - w, side - w), Color(GOLD, 0.4 + 0.6 * near), false, w)
		return
	var color := RED if shocked else GOLD
	canvas.draw_rect(Rect2(0, 0, side, side), Color(color, 0.14))
	canvas.draw_rect(Rect2(1.5, 1.5, side - 3.0, side - 3.0), color, false, 3.0)
	var turn := 0 if AccessSettings.calm else int(time * 15.0)
	for i in 3:
		var x := side * (0.2 + 0.3 * i)
		var from := Vector2(x, 3.0)
		for j in 6:
			var to := Vector2(x + side * 0.06 * (1.0 if (i + j + turn) % 2 == 0 else -1.0), 3.0 + (side - 6.0) * (j + 1) / 6.0)
			canvas.draw_line(from, to, color, 1.0)
			from = to


## Fog over the box: its edges dimmed, the middle left clear.
static func draw_fog(canvas: CanvasItem, side: float, water: Color) -> void:
	var fog: Dictionary = data().get("fog", {})
	var dim := float(fog.get("dim", 0.7))
	var clear := float(fog.get("clear", 0.55))
	var steps := 6
	var edge := side * (1.0 - clear) / 2.0
	for i in steps:
		var inset := edge * i / steps
		var band := edge / steps
		var c := Color(water.lerp(SILVER, 0.35), dim * (1.0 - float(i) / steps))
		canvas.draw_rect(Rect2(inset, inset, side - inset * 2.0, band), c)
		canvas.draw_rect(Rect2(inset, side - inset - band, side - inset * 2.0, band), c)
		canvas.draw_rect(Rect2(inset, inset + band, band, side - inset * 2.0 - band * 2.0), c)
		canvas.draw_rect(Rect2(side - inset - band, inset + band, band, side - inset * 2.0 - band * 2.0), c)
