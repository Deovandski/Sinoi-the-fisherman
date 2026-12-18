extends FightMode
## Forage the Wilds (issue #760; Deovandski approved it on 2026-12-13): wild
## Steen in a patch of look-alike weeds (Flora.md › Steen: it grows only in
## the wild, and nobody has managed to farm it). Tap a Steen plant to pick
## it; tap a weed and Sinoi wastes a moment. Pick every Steen in the patch and
## a new patch comes; the meter fills a step for each Steen and empties a
## little for each weed.
##
## Every plant is the same green, with a little give either way, so only the
## shape tells: Steen is a fan of seven narrow, toothed leaflets. The easy
## weeds are clover (three round leaves), a fern (pairs of leaflets up a
## stem) and a rosette of round leaves; the close ones are a toothed fan of
## five and a fan of seven broad, smooth leaves. `close` is the share of
## close weeds, higher later in the year (land_games.json "seasons").
##
## A controller or the keyboard moves a cursor and picks with A (the stage's
## usual cursor for a Tap game).

const KINDS_EASY := ["clover", "fern", "rosette"]
const KINDS_CLOSE := ["fan5", "broad7"]

var plants: Array = []   # {kind, at, size, turn, tint, shake}
var picked := 0          # Steen picked in all
var _patch := 0
var _look := 0.0         # the CPU's search time left before its next pick
var _prng := RandomNumberGenerator.new()


func _start() -> void:
	_new_patch()


## A new patch, rolled from the game's seed and the patch number, so how
## Sinoi did in the last one changes nothing.
func _new_patch() -> void:
	_patch += 1
	_prng.seed = hash("%d|%d" % [rng.seed, _patch])
	plants.clear()
	var cols := 4
	var rows := 4
	var cell := side / float(cols)
	var spots := []
	for r in rows:
		for c in cols:
			spots.append(Vector2((c + 0.5) * cell, (r + 0.5) * cell))
	for i in range(spots.size() - 1, 0, -1):   # shuffle
		var j := _prng.randi_range(0, i)
		var t: Vector2 = spots[i]
		spots[i] = spots[j]
		spots[j] = t
	var count := clampi(int(round(num("plants", 12.0))), 4, spots.size())
	var steen := clampi(int(round(num("steen", 3.0))), 1, count - 1)
	var close := clampf(num("close", 0.2), 0.0, 1.0)
	for i in count:
		var kind := "steen"
		if i >= steen:
			kind = str(KINDS_CLOSE[_prng.randi() % KINDS_CLOSE.size()]) if _prng.randf() < close else str(KINDS_EASY[_prng.randi() % KINDS_EASY.size()])
		var jitter := Vector2(_prng.randf_range(-1.0, 1.0), _prng.randf_range(-1.0, 1.0)) * cell * 0.08
		plants.append({"kind": kind, "at": spots[i] + jitter, "size": cell * _prng.randf_range(0.42, 0.5), "turn": _prng.randf_range(-0.35, 0.35), "tint": _prng.randf_range(-0.06, 0.06), "shake": 0.0})


func steen_left() -> int:
	return plants.filter(func(p): return str(p.kind) == "steen").size()


## The plant under a point (its middle within its size), or -1.
func plant_at(at: Vector2) -> int:
	var best := -1
	var near := INF
	for i in plants.size():
		var d: float = (plants[i].at as Vector2).distance_to(at)
		if d <= float(plants[i].size) and d < near:
			best = i
			near = d
	return best


func touch(_index: int, at: Vector2, pressed: bool) -> float:
	if not pressed:
		return 0.0
	var i := plant_at(at)
	if i < 0:
		return 0.0
	var p: Dictionary = plants[i]
	if str(p.kind) == "steen":
		plants.remove_at(i)
		picked += 1
		pop(p.at, tr("Steen!"), GREEN)
		sfx("hit")
		judge(1.0)
		if steen_left() == 0:
			_new_patch()
		return num("fill", 0.15)
	if float(p.shake) > 0.0:
		return 0.0   # the same weed again while it still shakes
	p.shake = 0.5
	pop(p.at, tr("Just a weed"), RED)
	sfx("miss")
	judge(0.0)
	return -num("wrong", 0.1)


func _step(delta: float, _fingers: Dictionary) -> float:
	for p in plants:
		p.shake = maxf(float(p.shake) - delta, 0.0)
	_look = maxf(_look - delta, 0.0)
	cue = tr("Steen picked: %d") % picked
	return 0.0


func has_autoplay() -> bool:
	return true


## A good forager looks over the patch for a moment, then picks a Steen;
## now and then a close look-alike fools it, as it would a person
## (`fooled`, only the fan of five and the broad fan of seven).
func autoplay(_delta: float) -> Dictionary:
	if _look > 0.0:
		return {}
	_look = num("look", 1.5)
	var order := range(plants.size())
	for i in range(order.size() - 1, 0, -1):   # shuffled by the game's own dice
		var j := rng.randi_range(0, i)
		var t: int = order[i]
		order[i] = order[j]
		order[j] = t
	for i in order:
		var p: Dictionary = plants[i]
		if str(p.kind) == "steen" or (KINDS_CLOSE.has(str(p.kind)) and float(p.shake) <= 0.0 and rng.randf() < num("fooled", 0.2)):
			return {"touches": [[0, p.at, true], [0, p.at, false]]}
	return {}


## Nothing to point at: telling Steen from the weeds is the game.
func targets() -> Array:
	return []


func _draw_pad(canvas: CanvasItem, _shadow: bool) -> void:
	var calm := AccessSettings.calm
	for p in plants:
		var at: Vector2 = p.at
		if float(p.shake) > 0.0 and not calm:
			at.x += sin(float(p.shake) * 40.0) * 1.5
		var sway := 0.0 if calm else sin(time * 1.3 + at.x * 0.05) * 0.05
		_draw_plant(canvas, str(p.kind), at, float(p.size), float(p.turn) + sway, float(p.tint))


## One plant, rooted at the bottom of its spot, growing up.
func _draw_plant(canvas: CanvasItem, kind: String, at: Vector2, size: float, turn: float, tint: float) -> void:
	var leaf := Color("3e8948").lightened(maxf(tint, 0.0)).darkened(maxf(-tint, 0.0))
	var dark := Color("265c42")
	var root := at + Vector2(0, size * 0.75)
	var up := Vector2.UP.rotated(turn)
	var top := root + up * size * 0.55
	canvas.draw_line(root, top, dark, 1.0)
	match kind:
		"steen":
			_fan(canvas, top, turn, size, 7, 0.16, true, leaf, dark)
		"fan5":
			_fan(canvas, top, turn, size, 5, 0.17, true, leaf, dark)
		"broad7":
			_fan(canvas, top, turn, size, 7, 0.34, false, leaf, dark)
		"clover":
			for k in 3:
				var dir := up.rotated(deg_to_rad(-55.0 + 55.0 * k))
				var c := top + dir * size * 0.32
				canvas.draw_line(top, c, dark, 1.0)
				canvas.draw_circle(c, size * 0.24, leaf)
				canvas.draw_arc(c, size * 0.24, 0, TAU, 12, dark, 1.0)
		"fern":
			var tip := root + up * size * 1.4
			canvas.draw_line(top, tip, dark, 1.0)
			for k in 5:
				var base := top.lerp(tip, 0.1 + 0.2 * k)
				var l := size * (0.5 - 0.07 * k)
				for s in [-1.0, 1.0]:
					_leaf(canvas, base, up.rotated(s * deg_to_rad(70.0)), l, 0.3, false, leaf, dark)
		"rosette":
			for k in 6:
				var dir := up.rotated(TAU * k / 6.0)
				canvas.draw_circle(top + dir * size * 0.3, size * 0.22, leaf)
			for k in 6:
				canvas.draw_arc(top + up.rotated(TAU * k / 6.0) * size * 0.3, size * 0.22, 0, TAU, 12, dark, 1.0)


## A palmate fan of `n` leaflets, the middle one longest.
func _fan(canvas: CanvasItem, top: Vector2, turn: float, size: float, n: int, width: float, toothed: bool, leaf: Color, dark: Color) -> void:
	var spread := deg_to_rad(80.0)
	for k in n:
		var t := -1.0 + 2.0 * k / float(n - 1)
		var dir := Vector2.UP.rotated(turn + t * spread)
		var length := size * lerpf(1.0, 0.45, absf(t))
		_leaf(canvas, top, dir, length, width, toothed, leaf, dark)


## One leaflet from `base` along `dir`: pointed, `width` of its length at the
## widest, with teeth along its edges when `toothed`.
func _leaf(canvas: CanvasItem, base: Vector2, dir: Vector2, length: float, width: float, toothed: bool, leaf: Color, dark: Color) -> void:
	var side_dir := dir.orthogonal()
	var steps := 6
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i in steps + 1:
		var f := float(i) / steps
		var w := sin(f * PI) * length * width * 0.5
		if toothed and i % 2 == 1:
			w *= 1.45
		left.append(base + dir * length * f + side_dir * w)
		right.append(base + dir * length * f - side_dir * w)
	right.reverse()
	var shape := left + right
	canvas.draw_colored_polygon(shape, leaf)
	shape.append(shape[0])
	canvas.draw_polyline(shape, dark, 1.0)
	canvas.draw_line(base, base + dir * length * 0.9, dark, 1.0)
