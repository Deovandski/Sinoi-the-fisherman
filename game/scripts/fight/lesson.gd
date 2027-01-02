class_name Lesson
extends RefCounted
## A mini-game's lesson (issue #1064, white paper chapter 14): the real game,
## played by the CPU player on an easy round, slowed down and cut to the part
## that teaches: a lead-in, the presses, a success. No drawing here:
## ModePreview draws the picture and LessonHands who plays it.
##
##   var lesson := Lesson.new(stage.mode, side)     # a copy of the mode, on a pad of `side` pixels
##   # each frame:
##   lesson.tick(delta)                             # rehearses first, a little a frame, then plays, over and over
##   lesson.mode.draw_pad(canvas, true)             # what it looks like now
##   lesson.hands()                                 # and the fingers on it
##
## **It rehearses first.** The copy plays ahead, unseen, a few milliseconds a
## frame (BUDGET), writing down every press and every success. From that it
## picks the stretch to show (_choose()): data/lessons.json has the rules and
## the games picked by hand. The same seed plays the same way every time, so
## the lesson then plays that stretch again for the eyes, knowing what comes:
## the hand is already on its way to the next press, time slows down before
## it, and a press the CPU makes in one frame stays on the picture for
## 'press_shown' seconds. It also gets the next round's copy ready while the
## success is showing, so a loop never stops the game for a moment.
##
## The plan is kept for the session, so a game met again starts at once.

const PATH := "res://data/lessons.json"
const H := 1.0 / 60.0
## The most a frame spends rehearsing (microseconds).
const BUDGET := 4000
## A finger the CPU lets go for less than this many steps never left (Leap
## Run holds its height with a flutter no person could follow).
const FLUTTER := 6

static var _data := {}
static var _plans := {}   # _key() -> plan

var mode: FightMode       # what's showing; null while the first rehearsal runs
var plan := {}            # {"from", "to", "presses", "acts", "wins", "steady"} in steps
var loops := 0            # times it has played through
var good := 0.0           # seconds left of the success's border
var finished := false     # at the end: the tick stays
var fade := 0.0           # 1 dark .. 0 clear

var _source: FightMode
var _side := 92.0
var _entry := {}
var _run := {}            # the copy playing: {"mode", "cpu", "n"}
var _next := {}           # the next round's, being got ready
var _scout := {}          # the rehearsal
var _at := 0.0            # where it is, in steps
var _act := 0             # the next act to come
var _shown := {}          # press -> seconds it has been on the picture
var _lifted := {}         # press -> seconds since it was let go
var _lead := 0.0          # seconds left of a first press that was already down
var _hold := 0.0          # seconds left of the end
var _played := 0.0        # real seconds into this time through


static func data() -> Dictionary:
	if _data.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		_data = parsed if typeof(parsed) == TYPE_DICTIONARY else {}
	return _data


static func rule(key: String) -> float:
	return float(data().get("rules", {}).get(key, 0.0))


## What's picked by hand for `id` ({} for most); a land copy follows its original.
static func entry(id: String) -> Dictionary:
	var games: Dictionary = data().get("games", {})
	return games.get(id, games.get(FightCatalog.base(id), {}))


func _init(source: FightMode, side: float) -> void:
	_source = source
	_side = maxf(floorf(side), 8.0)
	if source == null or not source.has_autoplay():
		loops = 1   # nothing to teach: nobody waits for it
		_source = null
		return
	_entry = entry(source.id)
	if _plans.has(_key()):
		_start_plan(_plans[_key()])


## The same game, size and settings give the same plan.
func _key() -> String:
	return "%s|%d|%d|%s%s|%s%s%s%s" % [_source.id, int(_side), hash(_source.tuning), _source.hero != null, _source.prize != null, AccessSettings.generous, AccessSettings.left_handed, "%s%s" % [AccessSettings.one_hand, ReelView.way_now()], _source.strip_part() > 0.0 and _source.strip_left()]


func ready() -> bool:
	return mode != null


## Real seconds one time through takes.
func length() -> float:
	return float(plan.get("length", 0.0))


## Real seconds left of this time through (about).
func left() -> float:
	return maxf(length() - _played, 0.0)


# --- Playing the copy -------------------------------------------------------------

func _copy() -> Dictionary:
	var tuning: Dictionary = _source.tuning.duplicate()
	tuning.merge(_entry.get("tuning", {}), true)
	var seed := int(_entry.get("seed", rule("seed")))
	tuning["seed"] = seed
	var m: FightMode = (_source.get_script() as GDScript).new()
	m.hero = _source.hero
	m.prize = _source.prize
	m.fish_art = _source.fish_art
	m.setup(_source.id, tuning, _side, float(_entry.get("difficulty", rule("difficulty"))))
	m.look = _source.look
	return {"mode": m, "cpu": CpuPlayer.new(m, 10.0, seed), "n": 0}


## One step of a copy. What happened: {"touches", "gain", "judged", "sounds"}.
static func _step(run: Dictionary) -> Dictionary:
	var m: FightMode = run.mode
	var cpu: CpuPlayer = run.cpu
	var input := m.autoplay(H)
	var gain := cpu.play_input(H, input) + m.step(H, cpu.fingers)
	var heard := m.sounds.duplicate()
	m.sounds.clear()
	m.groove = ""
	run.n += 1
	return {"touches": input.get("touches", []), "gain": gain, "judged": m.take_judgement(), "sounds": heard}


# --- The rehearsal ------------------------------------------------------------------

## Plays ahead for up to `budget` microseconds; true once there's a plan.
func rehearse(budget := BUDGET) -> bool:
	if not plan.is_empty() or _source == null:
		return true
	if _scout.is_empty():
		_scout = _copy()
		_scout.merge({"presses": [], "open": {}, "good": [], "bad": [], "gains": []})
	var last := int(rule("rehearse") / H)
	if _entry.has("to"):
		last = int(float(_entry.to) / H) + 1
	var until := Time.get_ticks_usec() + budget
	while _scout.n < last:
		_watch(_step(_scout))
		if not _entry.has("to") and not _entry.get("steady", false) and _scout.n % 30 == 0:
			var early := _choose(false)
			if not early.is_empty():
				_plan(early)
				return true
		if Time.get_ticks_usec() > until:
			return false
	# A pick by hand is for the game as it's tuned in the catalogue. Where a
	# land game's or a setting's own numbers left it without anything going
	# well, the lesson looks for itself.
	if _entry.has("to") and not _pick_works():
		_entry = _entry.duplicate()
		_entry.erase("from")
		_entry.erase("to")
		return false
	_plan(_choose(true))
	return true


func _pick_works() -> bool:
	var from := int(float(_entry.get("from", 0.0)) / H)
	var sum := 0.0
	for k in range(from, (_scout.gains as Array).size()):
		sum += float(_scout.gains[k])
	return sum > 0.0 or _wins().any(func(w): return w > from)


## Writes down what the step just played did: presses with the finger's way,
## and what was good or bad.
func _watch(did: Dictionary) -> void:
	var k: int = _scout.n - 1
	var m: FightMode = _scout.mode
	var open: Dictionary = _scout.open
	var presses: Array = _scout.presses
	for t in did.touches:
		var index := int(t[0])
		if t[2]:
			if open.has(index):
				_close(index, k)
			open[index] = presses.size()
			presses.append({"index": index, "start": k, "end": k, "path": [t[1]], "touch": true, "lift": false})
		elif open.has(index):
			var p: Dictionary = presses[open[index]]
			(p.path as Array).append(t[1])
			p.lift = k - int(p.start) > 8   # held, then let go: a move of its own
			_close(index, k)
	var held: Dictionary = (_scout.cpu as CpuPlayer).fingers
	for index in held:
		var at: Vector2 = held[index]
		if open.has(index) and m.dpad() and m.dpad_at(at, FightCatalog.box_gap()) != m.dpad_at((presses[open[index]].path as Array).back(), FightCatalog.box_gap()):
			_close(index, k)   # from one arrow to another is another press
		if open.has(index):
			if int(presses[open[index]].start) < k:
				(presses[open[index]].path as Array).append(at)
			continue
		var again := _fluttered(index, at, k, m)
		if again >= 0:
			var p: Dictionary = presses[again]
			while (p.path as Array).size() < k - int(p.start):
				(p.path as Array).append((p.path as Array).back())
			(p.path as Array).append(at)
			open[index] = again
		else:
			open[index] = presses.size()
			presses.append({"index": index, "start": k, "end": k, "path": [at], "touch": false, "lift": false})
	for index in open.keys():
		if not held.has(index):
			_close(index, k)
	var judged: Vector2 = did.judged
	if did.gain > 0.03:
		_scout.good.append([k, 3])
	elif judged.y >= 0.3 and judged.x / judged.y >= 0.6:
		_scout.good.append([k, 2])
	elif (did.sounds as Array).has("hit"):
		_scout.good.append([k, 1])
	if did.gain < -0.015 or (did.sounds as Array).has("miss"):
		_scout.bad.append(k)
	_scout.gains.append(did.gain)


func _close(index: int, k: int) -> void:
	var p: Dictionary = _scout.presses[_scout.open[index]]
	p.end = k
	if k < _scout.n:
		# Letting go is half of the game: of a hold, or where the entry says so.
		p.lift = _entry.get("lifts", false) or not p.touch and FightCatalog.kind(_source.id) == "timing" and k - int(p.start) > 8
	_scout.open.erase(index)


## The press finger `index` only fluttered from, or -1.
func _fluttered(index: int, at: Vector2, k: int, m: FightMode) -> int:
	if m.dpad():
		return -1
	for i in range(_scout.presses.size() - 1, -1, -1):
		var p: Dictionary = _scout.presses[i]
		if int(p.index) == index:
			return i if not p.touch and k - int(p.end) <= FLUTTER and ((p.path as Array).back() as Vector2).distance_to(at) < 12.0 else -1
	return -1


## The stretch to show, {"from", "to", "wins"} in steps; {} when there's none
## yet (`last` says there's nothing more to come, so it takes what there is).
func _choose(last: bool) -> Dictionary:
	if _entry.has("to"):
		var a := int(float(_entry.get("from", 0.0)) / H)
		var b := int(float(_entry.to) / H)
		var in_it := _wins().filter(func(w): return w > a and w <= b)
		return {"from": a, "to": b, "wins": in_it, "steady": in_it.is_empty()}
	var wins := _wins()
	if _entry.get("steady", false) or (last and wins.is_empty()):
		return _choose_steady() if last else {}
	var before := 0
	var spare := {}
	for w: int in wins:
		var acts := _acts(before, w)
		var back := before
		before = w
		if w < 25:
			continue
		var from := maxi(back + 1, w - 100)
		if not acts.is_empty():
			var first: Dictionary = acts[maxi(0, acts.size() - 3)]
			from = maxi(0, int(_scout.presses[first.press].start) - 40)
		var out := {"from": from, "to": w + 10, "wins": [w]}
		if _bad_in(from, w + 10):
			continue
		var long := _length(out)
		if long > rule("longest") or acts.is_empty() and _travel(from, w) < _side * 0.25:
			if spare.is_empty() or long < float(spare.long):
				spare = out.merged({"long": long})
			continue
		# Further successes while it stays short: once more, so it's seen twice.
		if not last and _scout.n * H < w * H + rule("good_length") * rule("speed"):
			return {}   # play on first, to see whether there are any
		for more: int in wins:
			if more <= w:
				continue
			var longer := {"from": from, "to": more + 10, "wins": (out.wins as Array) + [more]}
			if _length(longer) > rule("good_length") or _bad_in(from, more + 10) or more + 10 > _scout.n:
				break
			out = longer
		return out
	if not last:
		return {}
	return spare if not spare.is_empty() else _choose_steady()


## The steps where something went well: the clearest kind there is in this
## game (the meter jumps, else a good judgement, else its sound).
func _wins() -> Array:
	var best := 0
	for g in _scout.good:
		best = maxi(best, int(g[1]))
	var out := []
	for g in _scout.good:
		if int(g[1]) == best and (out.is_empty() or int(g[0]) - int(out.back()) > 6):
			out.append(int(g[0]))
	return out


func _bad_in(from: int, to: int) -> bool:
	return (_scout.bad as Array).any(func(k): return int(k) >= from and int(k) <= to)


## How far the fingers move between two steps, in pixels, a press or a finger
## let go counting as a third of the box: a stretch where nobody does anything
## teaches nothing.
func _travel(from: int, to: int) -> float:
	var out := _acts(from, to).size() * _side / 3.0
	for p: Dictionary in _scout.presses:
		var path: Array = p.path
		for k in range(maxi(from - int(p.start), 1), mini(to - int(p.start) + 1, path.size())):
			out += (path[k] as Vector2).distance_to(path[k - 1])
	return out


## A game with no single success: of the stretches that go nearly as well as
## any, with nothing going wrong, the one where the fingers do the most.
func _choose_steady() -> Dictionary:
	var gains: Array = _scout.gains
	var size := int(float(_entry.get("length", rule("steady"))) / H)
	var sums := [0.0]
	for g in gains:
		sums.append(float(sums.back()) + float(g))
	var best := -INF
	for k in range(20, maxi(gains.size() - size, 21), 5):
		best = maxf(best, float(sums[mini(k + size, gains.size())]) - float(sums[k]))
	var pick := 20
	var most := -1.0
	for k in range(20, maxi(gains.size() - size, 21), 10):
		if float(sums[mini(k + size, gains.size())]) - float(sums[k]) >= best * 0.8 and not _bad_in(k, k + size):
			var moved := _travel(k, k + size)
			if moved > most * 1.15:   # the earlier of two much the same
				most = moved
				pick = k
	return {"from": pick, "to": mini(pick + size, gains.size()), "wins": [], "steady": true}


## Every press that starts, and every long one let go on purpose, after step
## `from` up to `to`: {"step", "press" (its place), "kind"}.
func _acts(from: int, to: int) -> Array:
	var out := []
	for i in _scout.presses.size():
		var p: Dictionary = _scout.presses[i]
		if int(p.start) > from and int(p.start) <= to:
			out.append({"step": int(p.start), "press": i, "kind": "press"})
		if p.lift and int(p.end) > from and int(p.end) <= to:
			out.append({"step": int(p.end), "press": i, "kind": "lift"})
	out.sort_custom(func(a, b): return a.step < b.step)
	return out


## Turns a choice into the plan: its presses, who plays each, and its acts.
func _plan(choice: Dictionary) -> void:
	for index in (_scout.open as Dictionary).keys():
		_close(index, _scout.n)
	var out := _with_presses(choice)
	out["length"] = _length_of(out)
	_plans[_key()] = out
	_scout = {}
	_start_plan(out)


func _with_presses(choice: Dictionary) -> Dictionary:
	var out := {"from": int(choice.from), "to": int(choice.to), "wins": choice.wins, "steady": choice.get("steady", false), "presses": [], "acts": []}
	var here := []
	var still_down: Array = (_scout.open as Dictionary).values()
	for i in (_scout.presses as Array).size():
		var p: Dictionary = _scout.presses[i]
		var end: int = _scout.n if still_down.has(i) else p.end
		if end >= out.from and int(p.start) <= out.to:
			here.append(p.merged({"end": end}, true))
	here.sort_custom(func(a, b): return a.start < b.start if a.start != b.start else (a.path[0] as Vector2).x < (b.path[0] as Vector2).x)
	# Who plays which: the first hand whenever it's free, the second when the
	# first is busy.
	var busy := [-1, -1]
	for p: Dictionary in here:
		var who := 0 if int(p.start) >= busy[0] else 1
		p["who"] = who
		busy[who] = maxi(busy[who], int(p.end))
		p.path = _smooth(p.path)
	out.presses = here
	for i in here.size():
		if int(here[i].start) > out.from:
			out.acts.append({"step": int(here[i].start), "press": i, "kind": "press"})
		if here[i].lift and int(here[i].end) <= out.to:
			out.acts.append({"step": int(here[i].end), "press": i, "kind": "lift"})
	out.acts.sort_custom(func(a, b): return a.step < b.step)
	return out


## A long hold whose finger jumps glides there instead, as a hand would.
static func _smooth(path: Array) -> Array:
	if path.size() < 24:
		return path
	var out := []
	for k in path.size():
		var a := maxi(k - 4, 0)
		var b := mini(k + 4, path.size() - 1)
		var jumps := false
		var sum := Vector2.ZERO
		for j in range(a, b + 1):
			sum += path[j]
			jumps = jumps or j > a and (path[j] as Vector2).distance_to(path[j - 1]) > 6.0
		out.append(sum / float(b - a + 1) if jumps else path[k])
	return out


# --- The clock ----------------------------------------------------------------------

func _speed() -> float:
	return float(_entry.get("speed", rule("speed")))


## Moves the lesson's clock on by `delta` real seconds. It runs at 'speed',
## slower just before a press, and hardly at all while one is being shown.
func _advance(delta: float) -> void:
	for i in _shown:
		_shown[i] += delta
	for i in _lifted:
		_lifted[i] += delta
	if _lead > 0.0:
		_lead -= delta
		return
	var rate := _speed()
	var showing := false
	for i in _shown:
		var p: Dictionary = plan.presses[i]
		if _shown[i] < rule("press_shown"):
			showing = showing or _shown[i] < rule("press_shown") * 0.85
			rate = minf(rate, maxf((int(p.end) - int(p.start) + 1) * H / rule("press_shown"), 0.1))
	for i in _lifted:
		if _lifted[i] < rule("lift_shown"):
			showing = true
			rate = minf(rate, 0.15)
	var acts: Array = plan.acts
	var ahead := INF
	if _act < acts.size():
		ahead = (float(acts[_act].step) - _at) * H
		if ahead < rule("press_lead"):
			rate = minf(rate, rule("press_speed"))
	var to := _at + delta * rate / H
	if showing and _act < acts.size() and to > float(acts[_act].step) - 0.01:
		to = maxf(_at, float(acts[_act].step) - 0.01)   # one press at a time
	_at = minf(to, float(plan.to))
	while _act < acts.size() and float(acts[_act].step) <= _at:
		var a: Dictionary = acts[_act]
		if a.kind == "press":
			_shown[a.press] = 0.0
		else:
			_lifted[a.press] = 0.0
		_act += 1


func _rewind() -> void:
	_at = float(plan.from)
	_act = 0
	_shown = {}
	_lifted = {}
	_lead = 0.0
	good = 0.0
	finished = false
	# A finger that's already down goes down first, so the lesson starts with it.
	for i in (plan.presses as Array).size():
		var p: Dictionary = plan.presses[i]
		if int(p.start) <= int(plan.from):
			_shown[i] = -rule("press_shown")
			_lead = rule("press_shown") * 1.5


## How long a choice would take, before there's a plan.
func _length(choice: Dictionary) -> float:
	return _length_of(_with_presses(choice))


func _length_of(p: Dictionary) -> float:
	var kept := plan
	plan = p
	_rewind()
	var t := 0.0
	while _at < float(plan.to) and t < 30.0:
		_advance(1.0 / 30.0)
		t += 1.0 / 30.0
	plan = kept
	return t + rule("success") + rule("fade")


# --- Showing it ----------------------------------------------------------------------

func _start_plan(p: Dictionary) -> void:
	plan = p
	_next = {}


## A frame: `delta` real seconds.
func tick(delta: float) -> void:
	if _source == null:
		return
	delta = minf(delta, 0.1)
	if plan.is_empty():
		fade = 1.0
		if not rehearse():
			return
	if mode == null:
		if not _get_ready():
			return
		_show_next()
	good = maxf(good - delta, 0.0)
	_played += delta
	if finished:
		_hold -= delta
		fade = clampf(1.0 - _hold / rule("fade"), 0.0, 1.0)
		if _get_ready() and _hold <= 0.0:
			_show_next()
		return
	fade = maxf(fade - delta / rule("fade"), 0.0)
	_advance(delta)
	while _run.n < int(_at):
		_step(_run)
		if (plan.wins as Array).has(int(_run.n) - 1) and not AccessSettings.calm:
			good = 0.5
	if _at >= float(plan.to):
		finished = true
		loops += 1
		_hold = rule("success") + rule("fade")


## Plays the next round's copy up to where the lesson starts, a little a frame.
func _get_ready() -> bool:
	if _next.is_empty():
		_next = _copy()
	var until := Time.get_ticks_usec() + BUDGET
	while _next.n < int(plan.from):
		_step(_next)
		if Time.get_ticks_usec() > until:
			return _next.n >= int(plan.from)
	return true


func _show_next() -> void:
	_run = _next
	_next = {}
	mode = _run.mode
	fade = 1.0
	_played = 0.0
	_rewind()


## The hands on the picture now, one or two (FightMode.pad_lesson() lists what
## each holds): where, whether down, how long since it went down.
func hands() -> Array:
	var out := []
	if mode == null:
		return out
	for who in 2:
		var h := _hand(who)
		if not h.is_empty():
			out.append(h)
	return out


func _hand(who: int) -> Dictionary:
	var last := -1    # the press it's on, or was on
	var next := -1
	var presses: Array = plan.presses
	for i in presses.size():
		if int(presses[i].who) != who:
			continue
		if _shown.has(i):
			last = i
		elif next < 0:
			next = i
	if last < 0 and next < 0:
		return {}
	var out := {"at": Vector2.ZERO, "down": false, "tilt": Vector2.ZERO, "age": -1.0, "lifted": false, "start": Vector2.ZERO, "goal": Vector2.ZERO, "who": who, "helper": false}
	if last >= 0:
		var p: Dictionary = presses[last]
		var path: Array = p.path
		out.start = path[0]
		out.goal = path.back()
		var shown: float = _shown[last]
		out.lifted = _lifted.has(last) and _lifted[last] < rule("lift_shown")
		if shown < 0.0:
			out.at = path[clampi(int(plan.from) - int(p.start), 0, path.size() - 1)]   # on its way down
			return out
		if not _lifted.has(last) and (_at <= float(p.end) + 1.0 or shown < rule("press_shown")):
			out.down = true
			out.age = shown
			# A quick move takes as long as the press is shown.
			var k := clampf((_at - float(p.start)) / maxf(path.size() - 1, 1.0), 0.0, 1.0)
			if (int(p.end) - int(p.start)) * H < rule("press_shown") * _speed():
				k = clampf(shown / (rule("press_shown") * 0.8), 0.0, 1.0)
			var f := k * (path.size() - 1)
			out.at = _along(path, f)
			out.tilt = tilt((_along(path, minf(f + 2.0, path.size() - 1)) - _along(path, maxf(f - 2.0, 0.0))) / (4.0 * H), _side)
			return out
		out.at = out.goal
	if next >= 0:
		# On its way to the next press, there a moment before it.
		var to: Vector2 = presses[next].path[0]
		var from: Vector2 = out.at if last >= 0 else to
		var a := float(presses[last].end) if last >= 0 else float(plan.from)
		var b := float(presses[next].start) - 5.0
		var u := smoothstep(0.0, 1.0, clampf((_at - a) / maxf(b - a, 1.0), 0.0, 1.0))
		out.at = from.lerp(to, u)
		if u > 0.0 and u < 1.0:
			out.tilt = tilt((to - from) / (maxf(b - a, 6.0) * H), _side)
	return out


static func _along(path: Array, f: float) -> Vector2:
	var i := clampi(int(f), 0, path.size() - 1)
	return (path[i] as Vector2).lerp(path[mini(i + 1, path.size() - 1)], f - floorf(f))


## How far a stick leans to move a cursor at `speed` pixels a second (the
## stage squares it for fine control, PadInput.stick()).
static func tilt(speed: Vector2, side: float) -> Vector2:
	var part := speed.length() / (side / FightStage.CURSOR_TIME)
	return Vector2.ZERO if part < 0.03 else speed.normalized() * sqrt(clampf(part, 0.0, 1.0))
