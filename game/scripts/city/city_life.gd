class_name CityLife
extends Control
## Everybody in the streets of a town, between its picture and its pins (white
## paper chapter 9, "The streets"; Deovandski, 2026-12-31: "add wagons and
## people in the streets plus wingas to make it more lively too"). They're Vraki
## Atlas's (data/city_life.json, tools/city_life.py), and move as they do on its
## town maps (its src/atlas/strolls.ts):
##
## - people walk the streets and stop here and there: more of them in a larger
##   town, and at night most are at home;
## - traders come in by the ways out of town, by wagon on a road and by boat on
##   the water, stop for a while and leave by any of them; none sets out at night;
## - a ferry (Deltacross's) always has a boat loading at each of its stops, and more
##   of them crossing in the early morning than at any other time (World Lore Q&A,
##   Town Life, TL1);
## - Wingas with mail land at an embassy and leave it, most of them at Sunnulow,
##   and a guard on a Big Winga circles over it; a town on a road without an
##   embassy sees one fly over now and then.
##
## Only for looks: nobody here can be talked to, and nothing is saved. Scenery is
## live (CLAUDE.md, "The same rolls in every game"). Inside an embassy or a
## castle there's nobody, and under a mountain nothing flies. With Reduce flashing
## and motion they all stand still, and no Winga flies by.
##
##   var life := CityLife.new()
##   life.show_view("Sanbi", "Sanbi", night, sunnulow, hunk)   # a view of a place, at a half timehunk (TimeKeeper.index_at)
##   life.seen = Rect2(…)                                # the part of it on the screen

const PATH := "res://data/city_life.json"
const SHEETS := "res://assets/placeholder/characters/street_%s.png"
const PEOPLE := 6                          # of them on the sheet, two steps each
const FRAME := 1.0 / 30.0                  # they move this often: a phone's battery matters
const NIGHT := Color(0.42, 0.5, 0.74)      # as dark as the picture around them (city_night.gdshader), and a little more readable
const FOOT := {"s": 1.0, "p": 1.0, "f": 2.5, "o": 4.0}   # what a step costs; nothing else can be crossed
const KEEL := {"w": 1.0}
const ROOM := 24                           # so many street cells for each one walking there
const TRADERS := 3
const APART := 9.0                         # so many cells between two wagons, or two boats
const GATE := 8                            # a way out of town is this near its ground, in cells
const CROSSING := [[2, 3], [6, 2], [16, 1]]   # up to this half timehunk from sunrise, so many ferries are under way
const LOADS := [2.0, 6.0]                  # seconds from one ferry's arrival to the next one's leaving
const FADE := 14.0                         # a trader comes into sight over so many pixels
const FAR := 420.0                         # how far a Winga is seen
const HIGH := 60.0
const FLIGHT := 11.0                       # seconds, in or out
const OVER := 30.0                         # pixels a second, passing over
const WINGA_WAITS := {"sunnulow": [3.0, 9.0], "embassy": [14.0, 34.0], "road": [30.0, 80.0]}

static var _data := {}

var seen := Rect2()                        # what of the view shows: nobody else is drawn
var folk: Array[Dictionary] = []           # walkers and traders
var ferries: Array[Dictionary] = []        # the ferry's boats on the water between two stops
var landings: Array[Dictionary] = []       # its stops, in the line's order, a boat at each: {"cell", "left"}
var flights: Array[Dictionary] = []        # the Wingas in the air
var embassy := Vector2.INF                 # where they land in this view

var _place := ""
var _view := ""
var _night := false
var _sunnulow := false
var _hunk := 0
var _now := 0.0
var _tick := 0.0
var _next_winga := 0.0
var _waits := ""                           # how often one comes: a key of WINGA_WAITS, "" for never
var _streets: Array[Vector2i] = []
var _moorings: Array[Vector2i] = []
var _gates: Array[Dictionary] = []         # {"cell", "boat", "part"}
var _stops := {}                           # a part of town (a gate's "part") -> where traders stop there
var _foot: AStarGrid2D
var _keel: AStarGrid2D
var _sheets := {}
var _roll := RandomNumberGenerator.new()


static func data() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return _data


## How many people are out by day in a place, streets allowing.
static func walkers(place: String) -> int:
	var town: Dictionary = data().town
	return roundi(clampf(float(data().people.get(place, 0)) / float(town.a_walker_per), float(town.walkers[0]), float(town.walkers[1])))


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_roll.randomize()


## The people of `view`, one of `place`'s. The same one again only changes the hour.
func show_view(place: String, view: String, night: bool, sunnulow := false, hunk := 4) -> void:
	_night = night
	_sunnulow = sunnulow
	_hunk = hunk
	modulate = NIGHT if night else Color.WHITE
	if view != _view or place != _place:
		_place = place
		_view = view
		_settle()
	queue_redraw()


# --- Who's there -----------------------------------------------------------------------------

func _settle() -> void:
	folk = []
	ferries = []
	landings = []
	flights = []
	_streets = []
	_moorings = []
	_gates = []
	_stops = {}
	_foot = null
	_keel = null
	_waits = ""
	embassy = Vector2.INF
	var v := CityViews.of(_view)
	if v.is_empty() or str(v.get("side", "")) in ["embassy", "floor"]:
		return
	var rows := CityViews.rows(_view)
	_foot = CityViews.lay(_view, FOOT)
	var fields: Array[Vector2i] = []
	for y in rows.size():
		for x in rows[y].length():
			match rows[y][x]:
				"s":
					_streets.append(Vector2i(x, y))
				"f":
					fields.append(Vector2i(x, y))
				"w":
					if _beside(rows, x, y, "p"):
						_moorings.append(Vector2i(x, y))
	# Outside Gandew's mountain there are no streets, only fields; Cruro has
	# neither, and nobody walks there.
	if _streets.size() < ROOM:
		_streets.append_array(fields)
	if _streets.size() >= ROOM:
		for i in mini(walkers(_place), _streets.size() / ROOM):
			folk.append(_somebody("people", _street()))
		_gather_traders(v)
	_gather_ferry()
	_find_sky(v)
	_next_winga = _roll.randf_range(0.0, 4.0)   # the first one soon
	_depart()


func _beside(rows: PackedStringArray, x: int, y: int, what: String) -> bool:
	for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		var at := Vector2i(x, y) + d
		if at.y >= 0 and at.y < rows.size() and at.x >= 0 and at.x < rows[at.y].length() and rows[at.y][at.x] == what:
			return true
	return false


## A wagon on every other road into town and a boat on every other way over the
## water, never more than TRADERS of each; a harbour has two boats at least.
## Half of them are in town already.
func _gather_traders(v: Dictionary) -> void:
	for e in v.get("exits", []):
		var boat := str(e.kind) == "boat"
		if not boat and str(e.kind) != "road" or boat and _moorings.is_empty():
			continue
		if boat and _keel == null:
			_keel = CityViews.lay(_view, KEEL)
		var cell := _near(CityViews.vec(e.at), _keel if boat else _foot)
		if cell.x >= 0:
			_gates.append({"cell": cell, "boat": boat, "part": -1})
	_find_parts()
	for look in ["wagon", "boat"]:
		var ways := _gates.filter(func(g): return g.boat == (look == "boat"))
		if ways.is_empty():
			continue
		for i in clampi(ceili(ways.size() / 2.0), 2 if look == "boat" else 1, TRADERS):
			var way: Dictionary = ways[i * 2 % ways.size()]
			var who := _somebody(look, way.cell)
			who.part = way.part
			if i == 0 or _roll.randf() < 0.5:   # the first always, so there's something to see at once
				who.cell = _stop(who)
				who.path = PackedVector2Array([CityViews.spot(who.cell)])
				who.inside = true
				who.end = _roll.randf_range(1.0, 9.0)
			folk.append(who)


## What each way out of town leads to: a pier in a pond, or a street over the
## river, is no stop for a trader who can't get there or away again. A way that
## leads to no stop isn't used.
func _find_parts() -> void:
	for i in _gates.size():
		var gate := _gates[i]
		if int(gate.part) >= 0:
			continue   # on the same water or ground as one before it
		var grid := _keel if gate.boat else _foot
		var wide := grid.region.size.x
		var reach := _reach(gate.cell, grid)
		for g in _gates.slice(i):
			if g.boat == gate.boat and reach[g.cell.y * wide + g.cell.x] == 1:
				g.part = i
		_stops[i] = (_moorings if gate.boat else _streets).filter(func(c): return reach[c.y * wide + c.x] == 1)
	_gates = _gates.filter(func(g): return not _stops[g.part].is_empty())


## A ferry's stops, each on the open water nearest its building, and its boats
## already under way.
func _gather_ferry() -> void:
	var line: Array = (data().get("ferries", {}) as Dictionary).get(_place, [])
	var water := _gates.filter(func(g): return g.boat)
	if line.is_empty() or water.is_empty():
		return
	var points: Array = CityViews.of(_view).get("points", [])
	var reach := _reach(water[0].cell, _keel)
	var wide := _keel.region.size.x
	for id in line:
		var i := points.find_custom(func(p): return str(p.id) == str(id))
		if i < 0:
			landings = []   # another view of the place, without the crossing
			return
		var door := CityViews.vec(points[i].at) / CityViews.CELL
		var best := Vector2i(-1, -1)
		var least := INF
		for at in reach.size():
			if reach[at] == 0:
				continue
			var c := Vector2i(at % wide, at / wide)
			var far := Vector2(c).distance_to(door)
			if far >= least or not _open_water(c):
				continue
			if landings.any(func(l): return Vector2(l.cell - c).length() < APART):
				continue
			least = far
			best = c
		if best.x < 0:
			landings = []
			return
		landings.append({"cell": best, "left": landings.size() % 2 == 1})
	for i in _crossing():
		var from := _roll.randi_range(0, landings.size() - 1)
		_cast_off(from, 1 if _roll.randf() < 0.5 else -1, 0.0)
		var boat := ferries[-1]
		var gone := _roll.randf() * (float(boat.end) - float(boat.start))
		boat.start -= gone
		boat.end -= gone


## Room for a boat to lie at a cell without its bow on the bank.
func _open_water(c: Vector2i) -> bool:
	for d: Vector2i in [Vector2i(-2, 0), Vector2i(2, 0), Vector2i(-2, -1), Vector2i(2, -1)]:
		if not _keel.is_in_boundsv(c + d) or _keel.is_point_solid(c + d):
			return false
	return true


## How many ferries are under way at this hour.
func _crossing() -> int:
	for c in CROSSING:
		if _hunk < int(c[0]):
			return int(c[1])
	return int(CROSSING[-1][1])


## A ferry sets out from a stop to the next one that way along the line, or back
## at its end. Another boat takes its place at the stop at once.
func _cast_off(from: int, way: int, waits: float) -> void:
	if from + way < 0 or from + way >= landings.size():
		way = -way
	var path := PackedVector2Array()
	var far := PackedFloat32Array()
	for c in _keel.get_id_path(landings[from].cell, landings[from + way].cell):
		path.append(CityViews.spot(c))
		far.append(0.0 if far.is_empty() else far[-1] + path[-2].distance_to(path[-1]))
	var pace := float(data().town.speed) * 1.15
	ferries.append({"look": "boat", "ferry": true, "to": from + way, "way": way, "path": path, "far": far, "pace": pace,
		"start": _now + waits, "end": _now + waits + far[-1] / pace, "inside": true, "left": path[-1].x < path[0].x})


## Whoever has arrived lies at the stop, and the boat that was loading there
## goes on. There are fewer as the day goes by, and more again in the morning.
func _run_ferry() -> void:
	if landings.is_empty():
		return
	var came := ferries.filter(func(f): return _now >= float(f.end))
	ferries = ferries.filter(func(f): return _now < float(f.end))
	for f in came:
		landings[f.to].left = f.left
		if ferries.size() < _crossing():
			_cast_off(f.to, f.way, _roll.randf_range(LOADS[0], LOADS[1]))
	if ferries.size() < _crossing():
		_cast_off(_roll.randi_range(0, landings.size() - 1), 1 if _roll.randf() < 0.5 else -1, _roll.randf_range(LOADS[0], LOADS[1]))


## Every cell of a grid there's a way to from `from`: a 1 for each, row by row.
static func _reach(from: Vector2i, grid: AStarGrid2D) -> PackedByteArray:
	var wide := grid.region.size.x
	var tall := grid.region.size.y
	var out := PackedByteArray()
	out.resize(wide * tall)
	var next := PackedInt32Array([from.y * wide + from.x])
	while not next.is_empty():
		# The whole run of open cells on this row, then the starts of those above
		# and below it.
		var at := next[-1]
		next.remove_at(next.size() - 1)
		if out[at] == 1:
			continue
		var y := at / wide
		var x := at % wide
		while x > 0 and not grid.is_point_solid(Vector2i(x - 1, y)):
			x -= 1
		var above := false
		var below := false
		while x < wide and not grid.is_point_solid(Vector2i(x, y)):
			var i := y * wide + x
			out[i] = 1
			var up := y > 0 and out[i - wide] == 0 and not grid.is_point_solid(Vector2i(x, y - 1))
			if up and not above:
				next.append(i - wide)
			above = up
			var down := y < tall - 1 and out[i + wide] == 0 and not grid.is_point_solid(Vector2i(x, y + 1))
			if down and not below:
				next.append(i + wide)
			below = down
			x += 1
	return out


func _somebody(look: String, cell: Vector2i) -> Dictionary:
	var people := look == "people"
	var off := Vector2(_roll.randf_range(-1.5, 1.5), _roll.randf_range(-1.5, 1.5)) if people else Vector2.ZERO
	return {
		"look": look,
		"who": _roll.randi_range(0, PEOPLE - 1),
		"pace": float(data().town.speed) * (_roll.randf_range(0.7, 1.3) if people else 1.15),
		"off": off,                                        # nobody walks in one line
		"cell": cell,
		"path": PackedVector2Array([CityViews.spot(cell) + off]),
		"far": PackedFloat32Array([0.0]),
		"start": 0.0,
		"end": _roll.randf_range(0.0, 6.0) if people else _roll.randf_range(2.0, 14.0),
		"inside": people,                                  # a trader who isn't is out of town
		"left": _roll.randf() < 0.5,
	}


func _street() -> Vector2i:
	return _streets[_roll.randi_range(0, _streets.size() - 1)]


## Where a trader stops: a pier, or a street in the middle half of town, away
## from where the others stand or are going.
func _stop(w: Dictionary) -> Vector2i:
	var spots: Array = _stops[w.part]
	var others := folk.filter(func(o): return o.look == w.look and not is_same(o, w)).map(func(o): return o.cell)
	var middle := Rect2(Vector2.ZERO, Vector2(_foot.region.size)).grow_individual(-_foot.region.size.x / 4.0, -_foot.region.size.y / 4.0, -_foot.region.size.x / 4.0, -_foot.region.size.y / 4.0)
	var best: Vector2i = spots[0]
	var most := -INF
	for i in 24:
		var c: Vector2i = spots[_roll.randi_range(0, spots.size() - 1)]
		var worth := 0.0 if w.look == "boat" or middle.has_point(Vector2(c)) else -100.0
		for o in others:
			worth += minf(Vector2(c - o).length() - APART, 0.0)
		if worth > most:
			most = worth
			best = c
		if worth >= 0.0:
			break
	return best


## The nearest ground of a grid, within a few steps.
func _near(at: Vector2, grid: AStarGrid2D) -> Vector2i:
	var middle := Vector2i((at / CityViews.CELL).floor())
	var best := Vector2i(-1, -1)
	var least := GATE * GATE + 1
	for y in range(middle.y - GATE, middle.y + GATE + 1):
		for x in range(middle.x - GATE, middle.x + GATE + 1):
			var c := Vector2i(x, y)
			var d := (c - middle).length_squared()
			if d < least and grid.is_in_boundsv(c) and not grid.is_point_solid(c):
				least = d
				best = c
	return best


# --- Where they go ---------------------------------------------------------------------------

## Where `w` goes next. No way there: they wait a little.
func _go_on(w: Dictionary) -> void:
	var grid := _keel if w.look == "boat" else _foot
	var goal: Vector2i = w.cell
	var waits := _roll.randf_range(1.0, 8.0)
	if w.look == "people":
		goal = _nearby(w.cell)
	elif _night:   # they stay where they are until the morning
		w.start = _now
		w.end = _now + _roll.randf_range(1.0, 5.0)
		w.path = PackedVector2Array([w.path[-1]])
		w.far = PackedFloat32Array([0.0])
		return
	elif w.inside:   # out again, by any way there is
		var out := _gates.filter(func(g): return g.part == w.part)
		goal = out[_roll.randi_range(0, out.size() - 1)].cell
		waits = _roll.randf_range(4.0, 16.0)   # the next one takes a while
	else:
		goal = _stop(w)
		waits = _roll.randf_range(8.0, 18.0)
	var cells := grid.get_id_path(w.cell, goal)
	w.start = _now
	if cells.size() < 2:
		w.end = _now + _roll.randf_range(3.0, 8.0)
		w.path = PackedVector2Array([w.path[-1]])
		w.far = PackedFloat32Array([0.0])
		return
	var path := PackedVector2Array([w.path[-1]])
	var far := PackedFloat32Array([0.0])
	for i in range(1, cells.size()):
		path.append(CityViews.spot(cells[i]) + w.off)
		far.append(far[i - 1] + path[i - 1].distance_to(path[i]))
	w.path = path
	w.far = far
	w.cell = cells[-1]
	w.end = _now + far[-1] / float(w.pace) + waits
	if w.look != "people":
		w.inside = not w.inside


## A street not too far, so nobody crosses the whole town each time.
func _nearby(from: Vector2i) -> Vector2i:
	var goal := _street()
	for i in 12:
		var c := _street()
		var d := Vector2(c - from).length()
		var is_at := Vector2(goal - from).length()
		if d < is_at and d > 6.0 or is_at < 6.0:
			goal = c
	return goal


## Where `w` is now: {"at", "moves", "there" (0 to 1: how much of a trader shows)}.
func _spot(w: Dictionary) -> Dictionary:
	var path: PackedVector2Array = w.path
	var far: PackedFloat32Array = w.far
	var gone := (_now - float(w.start)) * float(w.pace)
	var whole := far[-1]
	if gone >= whole or path.size() < 2:
		return {"at": path[-1], "moves": false, "there": 1.0 if w.inside else 0.0}
	var i := clampi(far.bsearch(gone, false), 1, far.size() - 1)
	var a := path[i - 1]
	var b := path[i]
	if absf(b.x - a.x) > 0.5:
		w.left = b.x < a.x
	var there := 1.0
	if w.look != "people" and not w.has("ferry"):   # a ferry never leaves the picture
		there = clampf((gone if w.inside else whole - gone) / FADE, 0.0, 1.0)
	return {"at": a.lerp(b, (gone - far[i - 1]) / maxf(far[i] - far[i - 1], 0.01)), "moves": true, "there": there}


# --- The sky ---------------------------------------------------------------------------------

## Where the Wingas land: at the embassy's door in this view, or the way in to
## it. The sky shows only in the view a town opens on: Sundeath's own is inside
## its mountain.
func _find_sky(v: Dictionary) -> void:
	if str(v.get("seen", "")) == "cut" or _view != CityViews.entry(_place):
		return
	var way := CityViews.way_to(_place, "embassy")
	var trail: Array = way.get("trail", [])
	if not trail.is_empty():
		for d in v.get("doors", []):
			if str(d.get("point", d.id)) == str(trail[0].pin):
				embassy = CityViews.vec(d.at)
	if embassy != Vector2.INF:
		_waits = "embassy"
	elif v.get("exits", []).any(func(e): return str(e.kind) == "road"):
		_waits = "road"   # they follow the main roads and the coast, never the open sea


## The next Winga. At an embassy one lands or leaves, elsewhere one passes over.
func _depart() -> void:
	if _waits == "" or AccessSettings.calm:
		return
	var waits: Array = WINGA_WAITS["sunnulow" if _sunnulow and _waits == "embassy" else _waits]
	var angle := _roll.randf_range(0.0, TAU)
	if _now >= _next_winga:
		_next_winga = _now + _roll.randf_range(waits[0], waits[1])
		if _waits == "embassy":
			flights.append({"start": _now, "lasts": FLIGHT, "comes": _roll.randf() < 0.5, "angle": angle})
		else:
			var all := CityViews.size(_view)
			var middle := all / 2.0 + Vector2(_roll.randf_range(-0.25, 0.25) * all.x, _roll.randf_range(-0.2, 0.2) * all.y)
			var way := Vector2(signf(cos(angle)), 0.35 * sin(angle)).normalized()
			var half := all.x * 0.75
			flights.append({"start": _now, "lasts": half * 2.0 / OVER, "from": middle - way * half, "to": middle + way * half})


## Where a Winga is: {"at" (on the ground under it), "high", "left", "there"}.
func _winga(f: Dictionary) -> Dictionary:
	var t := clampf((_now - float(f.start)) / float(f.lasts), 0.0, 1.0)
	if f.has("from"):
		return {"at": (f.from as Vector2).lerp(f.to, t), "high": HIGH, "left": f.to.x < f.from.x, "there": 1.0}
	var u := 1.0 - t if f.comes else t
	var away := Vector2(cos(f.angle), sin(f.angle) * 0.7)
	return {"at": embassy + away * FAR * u * u, "high": HIGH * minf(1.0, u * 2.2), "left": (away.x > 0.0) == bool(f.comes), "there": minf(1.0, minf((1.0 - u) * 4.0, u * 14.0))}


func _guard() -> Dictionary:
	var turn := 0.6 if AccessSettings.calm else _now * 0.45
	return {"at": embassy + Vector2(cos(turn) * 46.0, sin(turn) * 24.0), "high": 48.0, "left": sin(turn) > 0.0, "there": 1.0}


# --- Every frame -----------------------------------------------------------------------------

func _process(delta: float) -> void:
	if not is_visible_in_tree() or AccessSettings.calm:
		return
	_now += delta
	_tick += delta
	# One way looked up a frame, for whoever has waited longest.
	var idle := {}
	for w in folk:
		if _now >= float(w.end) and (idle.is_empty() or float(w.end) < float(idle.end)):
			idle = w
	if not idle.is_empty():
		_go_on(idle)
	_run_ferry()
	_depart()
	flights = flights.filter(func(f): return _now < float(f.start) + float(f.lasts))
	if _tick >= FRAME:
		_tick = 0.0
		queue_redraw()


func _draw() -> void:
	var out := folk
	if _night:   # most people are at home; a trader stays by the wagon
		var home := float(data().town.home_at_night)
		var n := 0
		var up := ceili(folk.filter(func(w): return w.look == "people").size() * (1.0 - home))
		out = []
		for w in folk:
			if w.look == "people":
				n += 1
			if w.look != "people" or n <= up:
				out.append(w)
	var show: Array = []
	for w in out:
		var s := _spot(w)
		if s.there > 0.0 and (seen.size == Vector2.ZERO or seen.grow(20.0).has_point(s.at)):
			s.w = w
			show.append(s)
	for l in landings:
		show.append({"at": CityViews.spot(l.cell), "moves": false, "there": 1.0, "w": {"look": "boat", "left": l.left}})
	for f in ferries:
		if _now >= float(f.start):   # until then it's the one at the stop
			var s := _spot(f)
			s.w = f
			show.append(s)
	show.sort_custom(func(a, b): return a.at.y < b.at.y)
	for s in show:
		var look: String = s.w.look
		var frame := 0
		if look == "people":
			frame = int(s.w.who) * 2 + ((int(_now * 5.0) + int(s.w.who)) % 2 if s.moves else 0)
		elif s.moves:
			frame = int(_now * 6.0)
		_stamp(look, frame, s.at, 0.0, s.w.left, s.there)
	for f in flights:
		var s := _winga(f)
		_stamp("winga", int(_now * 11.0), s.at, s.high, s.left, s.there)
	if embassy != Vector2.INF:
		var g := _guard()
		_stamp("guard", 1 if AccessSettings.calm else int(_now * 11.0), g.at, g.high, g.left, g.there)


## One of them, with its shadow: standing with its feet at `at`, or flying `high` over it.
func _stamp(look: String, frame: int, at: Vector2, high: float, left: bool, there: float) -> void:
	var s: Dictionary = data().sheets[look]
	if not _sheets.has(look):
		_sheets[look] = Art.tex(SHEETS % look)
	var tex: Texture2D = _sheets[look]
	if tex == null:
		return
	var size := Vector2(float(s.w), float(s.h))
	var foot := at.round()
	if look != "boat":
		var wide := roundf(size.x / (5.0 if high > 0.0 else 2.4)) * 2.0 - 1.0
		draw_rect(Rect2(foot - Vector2(floorf(wide / 2.0), 1.0), Vector2(wide, 1.0 if look == "people" else 2.0)), Color(0, 0, 0, 0.22 * there))
	var corner := foot - Vector2(floorf(size.x / 2.0), size.y if high <= 0.0 else roundf(high + size.y / 2.0))
	draw_texture_rect_region(tex, Rect2(corner, Vector2(-size.x if left else size.x, size.y)), Rect2(Vector2((frame % int(s.frames)) * size.x, 0.0), size), Color(1, 1, 1, there))
