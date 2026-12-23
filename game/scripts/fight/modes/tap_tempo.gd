extends FightMode
## Tap Tempo: a drum, like Taiko no Tatsujin (Deovandski, 2026-12-02).
## Notes scroll along a lane at the top of the box towards the hit circle
## on its left. Hit the drum as each one arrives:
## - cyan note (L): the L circle (it was the drum's centre);
## - black note (R): the R circle (it was the drum's edge);
## - big note, cyan with a black ring (harder levels): L and R at once,
##   one finger on each;
## - yellow drumroll: tap as fast as you can until it ends (the old
##   "Faster!" phase).
## A tap on the wrong part is a miss; a tap with no note near costs nothing.
## The rhythm is made bar by bar: quarter notes when easy; eighths,
## sixteenth pairs and both-at-once notes join as the difficulty rises.
## Played right under the finger (no gap): the lane is above the drum, so
## the hand never covers what's coming.
## The drum is a Venn diagram (issue #682; Deovandski, first for the mouse:
## "we need have a ven diagram instead. and have a "L" and "R" on them and the
## the incoming beats above it", then "have this mouse interface apply for all
## modes. It makes more sense than the original idea from Taiko drums"): two
## overlapping circles under the lane, L in the centre notes' cyan and R in the
## edge notes' black. Tap L or R (a finger on each for a big note); a mouse's
## left click plays L and its right click R; each note carries its letter.
##
## Call and response (tuning "call" 1; the Safe Fishing Prayer, #752): the
## village drums a phrase of "phrase" bars first, its notes faint, playing by
## themselves on the drum; then the same phrase comes again for Sinoi to
## answer. Only the answer counts.
##
## A beat (tuning "beat"; issue #1063): the bars come from one of
## data/prayer_beats.json's three beats instead of chance, over a groove made
## for it, with drums of their own: the village's are many and deep, Sinoi's
## is one and bright. Every circle is a hit of the beat. A bar of the groove
## alone counts him in.

enum Kind { CENTER, EDGE, BOTH, ROLL }

const LANE_TOP := 4.0
const LANE_HEIGHT := 26.0
const HIT_X := 18.0
const NOTE_RADIUS := 7.0
const FLASH := 0.12

## The notes, in time order: {"t", "kind", "end" (rolls), "done",
## "center" / "edge" (when a big note's parts were hit)}.
var notes: Array = []
var _beat := 0.5
var _next_bar := 0.0
var _bars := 0
const EDGE := Color("0a0d12")
## The edge while lit: the dark edge with the old white flash (0.35) over it.
const EDGE_LIT := Color(0.3755, 0.3831, 0.3959)
## The beat being played (a "beats" entry of prayer_beats.json), or {}.
var beat := {}
var _groove_bar := 0        # the groove's next bar
var _last_bar := ""         # the bar written last, so the next differs
## How early a sound the game plays by itself may be, half a frame, so on
## average it's on the beat.
const SOUND_EARLY := 0.007
var _flash := {Kind.CENTER: -1.0, Kind.EDGE: -1.0}


func _start() -> void:
	_beat = 60.0 / num("bpm", 110.0)
	_next_bar = num("preempt", 1.4) + 0.6
	if tuning.has("beat"):
		beat = PrayerBeats.pick(str(tuning.beat), rng)
	if not beat.is_empty():
		# Its bpm is what's heard; the box's clock runs at the box's speed.
		_beat = 60.0 / float(beat.bpm) * FightCatalog.speed()
		_next_bar = _beat * 4.0
	_fill_chart()


func max_fingers() -> int:
	return 2


# --- The drum ---------------------------------------------------------------------

func drum_center() -> Vector2:
	var below := LANE_TOP + LANE_HEIGHT
	return Vector2(side / 2.0, below + (side - below) / 2.0 + 1.0)


func outer_radius() -> float:
	return minf(side / 2.0 - 6.0, (side - LANE_TOP - LANE_HEIGHT) / 2.0 - 5.0)


func inner_radius() -> float:
	return outer_radius() * 0.55


## The mouse's two circles (issue #682): L's and R's middles and radius.
func venn_left() -> Vector2:
	return drum_center() - Vector2(venn_offset(), 0.0)


func venn_right() -> Vector2:
	return drum_center() + Vector2(venn_offset(), 0.0)


func venn_radius() -> float:
	return minf(outer_radius() * 0.72, (side - 8.0) / 3.4)


## How far each circle sits from the middle: they overlap by about a third.
func venn_offset() -> float:
	return venn_radius() * 0.62


## Where a part is played: the outer side of L or R (never the overlap).
func spot(kind: int) -> Vector2:
	return venn_left() - Vector2(venn_radius() * 0.45, 0.0) if kind == Kind.CENTER else venn_right() + Vector2(venn_radius() * 0.45, 0.0)


## Which part a point is on: L (CENTER), R (EDGE), or -1 (off both). The
## overlap counts as the nearer one.
func region(p: Vector2) -> int:
	var dl := p.distance_to(venn_left())
	var dr := p.distance_to(venn_right())
	if minf(dl, dr) > venn_radius() + 6.0:
		return -1
	return Kind.CENTER if dl <= dr else Kind.EDGE


# --- The chart ----------------------------------------------------------------------

## Writes bars ahead until the lane is full.
func _fill_chart() -> void:
	while _next_bar < time + num("preempt", 1.4) + _beat * 8.0:
		if calls():
			_write_phrase(_next_bar)
			continue
		_write_bar(_next_bar)
		_next_bar += _beat * 4.0
		_bars += 1


## True in call and response (#752).
func calls() -> bool:
	return num("call", 0.0) > 0.0


## Call and response (#752): the village's phrase, then the same notes again
## for Sinoi, one phrase later.
func _write_phrase(start: float) -> void:
	var bars := maxi(int(roundf(num("phrase", 1.0))), 1)
	var bar := _beat * 4.0
	var first := notes.size()
	for i in bars:
		if beat.is_empty():
			_write_bar(start + i * bar)
		else:
			_write_beat_bar(start + i * bar, bars > 1 and i == bars - 1)
		_bars += 1
	var answers := []
	for n in notes.slice(first):
		n["call"] = true
		var a: Dictionary = n.duplicate()
		a.erase("call")
		a.t = float(n.t) + bars * bar
		if a.has("end"):
			a.end = float(n.end) + bars * bar
		answers.append(a)
	notes.append_array(answers)
	_next_bar = start + bars * bar * 2.0


## One bar of the beat (#1063): one of its easy bars or, more often the harder
## it gets, its hard ones; never the same twice running. `last` closes a call.
func _write_beat_bar(start: float, last: bool) -> void:
	var from: Array = beat.end if last else (beat.hard if rng.randf() < difficulty else beat.easy)
	var choices := from.filter(func(b): return str(b) != _last_bar)
	_last_bar = str(choices[rng.randi_range(0, choices.size() - 1)])
	for hit in PrayerBeats.hits(_last_bar):
		_note(start + float(hit[0]) * _beat, {"L": Kind.CENTER, "R": Kind.EDGE, "B": Kind.BOTH}[hit[1]])


## The groove's next bar as it comes round (#1063), told to the host.
func _play_groove() -> void:
	if beat.is_empty():
		return
	var bar := _beat * 4.0
	if time >= _groove_bar * bar - SOUND_EARLY:
		groove = str(beat.groove)
		groove_at = maxf(time - _groove_bar * bar, 0.0)
		_groove_bar += 1


## The sound of a part of the drum: a beat has drums of its own.
func _drum_sound(part: int, village := false) -> String:
	if beat.is_empty():
		return "tick" if part == Kind.CENTER else "tock"
	return ("village_" if village else "drum_") + ("low" if part == Kind.CENTER else "high")


## One bar of four beats. Chances come from the tuning, so harder levels
## get busier bars; a chance below 0 means "not at this level yet".
func _write_bar(start: float) -> void:
	if _bars >= 2 and rng.randf() < num("roll", 0.1):
		notes.append({"t": start, "kind": Kind.ROLL, "end": start + _beat * 2.0, "done": false})
		_note(start + _beat * 3.0, Kind.CENTER)
		return
	var placed := 0
	for b in 4:
		var t := start + b * _beat
		var split := 1
		if rng.randf() < num("sixteenth", 0.0):
			split = 4
		elif rng.randf() < num("eighth", 0.3):
			split = 2
		for k in split:
			var on_beat := k == 0
			if on_beat and rng.randf() < num("rest", 0.25) and not (b == 3 and placed == 0):
				continue
			if split == 4 and k == 3:
				continue  # sixteenths come in threes at most: "da-da-da", then a breath
			if not on_beat and split == 2 and rng.randf() < 0.3:
				continue
			var kind := Kind.EDGE if rng.randf() < num("edge", 0.35) else Kind.CENTER
			if on_beat and rng.randf() < num("both", 0.0):
				kind = Kind.BOTH
			_note(t + k * _beat / split, kind)
			placed += 1


func _note(t: float, kind: int) -> void:
	notes.append({"t": t, "kind": kind, "done": false, "center": false, "edge": false})


# --- Play ---------------------------------------------------------------------------

func _step(_delta: float, _fingers: Dictionary) -> float:
	_fill_chart()
	_play_groove()
	var change := 0.0
	var good := num("good", 0.12)
	var rolling := false
	for n in notes:
		if n.done:
			continue
		if n.get("call", false):
			# The village plays its own notes (#752): the drum lights and sounds.
			if time >= n.t - SOUND_EARLY:
				n.done = true
				if n.kind != Kind.ROLL:
					for part in ([Kind.CENTER, Kind.EDGE] if n.kind == Kind.BOTH else [n.kind]):
						_flash[part] = time
						if not beat.is_empty() or part == Kind.CENTER or n.kind == Kind.EDGE:
							sfx(_drum_sound(part, true))
			continue
		if n.kind == Kind.ROLL:
			if time - late() > n.end:
				n.done = true
			elif time - late() >= n.t - good:
				rolling = true
			continue
		if time - late() > n.t + good:   # the player's Timing offset (#941)
			n.done = true
			if n.kind == Kind.BOTH and (n.center or n.edge):
				# Only one part hit: half marks.
				judge(0.5)
				pop(Vector2(HIT_X, _lane_y()), tr("Half"), GOLD)
				change += num("gain", 0.05) * 0.4
			else:
				judge(0.0)
				pop(Vector2(HIT_X, _lane_y()), tr("Miss"), RED)
				sfx("miss")
				change -= num("miss", 0.06)
	notes = notes.filter(func(n): return not n.done or time - n.get("end", n.t) < 1.0)
	cue = ""
	if calls():
		cue = tr("Listen to the village...") if _village_next() else tr("Your turn: drum it back!")
	if rolling:
		cue = tr("Drumroll! Tap fast!")
	else:
		var next := _next_note()
		if not next.is_empty() and next.kind == Kind.BOTH and next.t - time < num("preempt", 1.4):
			cue = tr("Centre and edge at once!")
	return change


## The next note still to hit (not a roll, not the village's), or {}.
func _next_note() -> Dictionary:
	for n in notes:
		if not n.done and n.kind != Kind.ROLL and not n.get("call", false):
			return n
	return {}


## True while the next note to come is the village's (#752).
func _village_next() -> bool:
	for n in notes:
		if not n.done:
			return n.get("call", false)
	return false


## A mouse (#604): the left click plays L, the right click R, wherever the
## pointer is.
func mouse_spots() -> Dictionary:
	return {MOUSE_BUTTON_LEFT: spot(Kind.CENTER), MOUSE_BUTTON_RIGHT: spot(Kind.EDGE)}


## A controller (#1059): L1 plays L and R1 plays R.
func pad_sides() -> Dictionary:
	return {1: spot(Kind.CENTER), 2: spot(Kind.EDGE)}


func touch(_index: int, at: Vector2, pressed: bool) -> float:
	if not pressed:
		return 0.0
	var part := region(at)
	if part < 0:
		return 0.0
	_flash[part] = time
	sfx(_drum_sound(part))
	var good := num("good", 0.12)
	var now := time - late()   # judged the player's Timing offset earlier (#941)
	# A drumroll takes every tap.
	for n in notes:
		if not n.done and n.kind == Kind.ROLL and not n.get("call", false) and now >= n.t - good and now <= n.end:
			return num("roll_gain", 0.012)
	# Otherwise the nearest unhit note within the window.
	var best: Dictionary = {}
	var best_off := INF
	for n in notes:
		if n.done or n.kind == Kind.ROLL or n.get("call", false):
			continue
		var off := absf(now - n.t)
		if off <= good and off < best_off:
			best = n
			best_off = off
	if best.is_empty():
		return 0.0
	var where := Vector2(HIT_X, _lane_y())
	if best.kind == Kind.BOTH:
		best["center" if part == Kind.CENTER else "edge"] = true
		if not (best.center and best.edge):
			return 0.0  # waiting for the other part
		best.done = true
		return _hit(best_off, where)
	if part != best.kind:
		best.done = true
		judge(0.0)
		pop(where, tr("Wrong"), RED)
		sfx("miss")
		return -num("miss", 0.06)
	best.done = true
	return _hit(best_off, where)


func _hit(off: float, where: Vector2) -> float:
	if off <= num("perfect", 0.06):
		judge(1.0)
		pop(where, tr("Perfect"), GREEN)
		return num("gain", 0.05)
	judge(0.6)
	pop(where, tr("Good"), GOLD)
	return num("gain", 0.05) * 0.6


# --- Drawing ------------------------------------------------------------------------

func _lane_y() -> float:
	return LANE_TOP + LANE_HEIGHT / 2.0


## Where a note at time `t` sits in the lane.
func note_x(t: float) -> float:
	return HIT_X + (t - time) / num("preempt", 1.4) * (side - 6.0 - HIT_X)


func _draw_pad(canvas: CanvasItem, shadow: bool) -> void:
	var y := _lane_y()
	var lane := Rect2(3, LANE_TOP, side - 6, LANE_HEIGHT)
	if shadow:
		canvas.draw_rect(lane, Color(0, 0, 0, 0.35))
		canvas.draw_rect(lane, Color(1, 1, 1, 0.15), false, 1.0)
		ring(canvas, Vector2(HIT_X, y), NOTE_RADIUS + 2.0, Color(1, 1, 1, 0.7), 1.0)
		# Far notes first, so nearer ones lie on top.
		for i in range(notes.size() - 1, -1, -1):
			var n: Dictionary = notes[i]
			if n.done:
				continue
			if n.kind == Kind.ROLL:
				var x0 := maxf(note_x(n.t), HIT_X)
				var x1 := note_x(n.end)
				if x1 < HIT_X - NOTE_RADIUS or x0 > lane.end.x:
					continue
				x1 = minf(x1, lane.end.x)
				canvas.draw_rect(Rect2(x0, y - 5, maxf(x1 - x0, 1.0), 10), GOLD)
				canvas.draw_circle(Vector2(x0, y), 5.0, GOLD)
				canvas.draw_circle(Vector2(x1, y), 5.0, GOLD)
				continue
			var x := note_x(n.t)
			if x > lane.end.x + NOTE_RADIUS:
				continue
			if n.get("call", false):
				# The village's note (#752): faint, it plays itself.
				_draw_call(canvas, Vector2(x, y), n.kind)
				continue
			_draw_note(canvas, Vector2(x, y), n.kind)
			_draw_letters(canvas, Vector2(x, y), n.kind)
	_draw_venn(canvas)


## The Venn diagram (issue #682): L (the centre's cyan) and R (the
## edge's black), overlapping, each lit when its button is pressed.
func _draw_venn(canvas: CanvasItem) -> void:
	var r := venn_radius()
	var lit_l: bool = time - _flash[Kind.CENTER] < FLASH
	var lit_r: bool = time - _flash[Kind.EDGE] < FLASH
	canvas.draw_circle(venn_right(), r, EDGE_LIT if lit_r else EDGE)
	canvas.draw_circle(venn_left(), r, Color(CYAN.lightened(0.5) if lit_l else CYAN, 0.85))
	ring(canvas, venn_left(), r, Color(1, 1, 1, 0.6), 1.0)
	ring(canvas, venn_right(), r, Color(1, 1, 1, 0.6), 1.0)
	text(canvas, venn_left() - Vector2(r * 0.45, 0.0), "L", WHITE, 14)
	text(canvas, venn_right() + Vector2(r * 0.45, 0.0), "R", WHITE, 14)
	if on_buttons:   # which button plays each (#1059)
		for n in [1, 2]:
			var glyph := ButtonGlyph.for_side(n, ButtonGlyph.box_style())
			if glyph != null:
				var x := -r * 0.45 if n == 1 else r * 0.45
				var mid := (venn_left() if n == 1 else venn_right()) + Vector2(x, 14.0)
				canvas.draw_texture(glyph, (mid - glyph.get_size() / 2.0).round())


## A note's letter for a mouse player: L, R, or both for a big note.
static func _draw_letters(canvas: CanvasItem, at: Vector2, kind: int) -> void:
	match kind:
		Kind.CENTER:
			text(canvas, at, "L", WHITE, 8)
		Kind.EDGE:
			text(canvas, at, "R", WHITE, 8)
		Kind.BOTH:
			text(canvas, at, "LR", WHITE, 7)


## The village's note (#752): its colour faint inside a white ring, its letter.
static func _draw_call(canvas: CanvasItem, at: Vector2, kind: int) -> void:
	var col := CYAN if kind == Kind.CENTER else Color("0a0d12")
	canvas.draw_circle(at, NOTE_RADIUS, Color(col, 0.35))
	ring(canvas, at, NOTE_RADIUS, Color(WHITE, 0.45), 1.0)
	if kind == Kind.BOTH:
		ring(canvas, at, NOTE_RADIUS + 3.0, Color(WHITE, 0.45), 1.0)
	_draw_letters(canvas, at, kind)


static func _draw_note(canvas: CanvasItem, at: Vector2, kind: int) -> void:
	match kind:
		Kind.CENTER:
			canvas.draw_circle(at, NOTE_RADIUS, CYAN)
			ring(canvas, at, NOTE_RADIUS, WHITE, 1.0)
		Kind.EDGE:
			canvas.draw_circle(at, NOTE_RADIUS, Color("0a0d12"))
			ring(canvas, at, NOTE_RADIUS, WHITE, 1.0)
		Kind.BOTH:
			# A little drum: centre and edge together.
			canvas.draw_circle(at, NOTE_RADIUS + 3.0, Color("0a0d12"))
			canvas.draw_circle(at, NOTE_RADIUS - 1.0, CYAN)
			ring(canvas, at, NOTE_RADIUS + 3.0, WHITE, 1.0)


## The touch standard (#333): where on the drum the next note is hit, as it
## comes near: the centre, a spot on the rim, or both; the fight box lights
## up the centre or the whole rim (issue #411).
func targets() -> Array:
	var next := _next_note()
	var rolling := false
	for n in notes:
		if not n.done and n.kind == Kind.ROLL and not n.get("call", false) and time >= n.t - num("good", 0.12):
			rolling = true
	# Each target lights its part of the drum (issue #411): the centre, or the
	# whole rim ring, never corner arrows.
	# The circle to tap lights up (issue #682).
	var l := {"at": venn_left(), "radius": venn_radius() * 0.6, "zone": {"circle": [venn_left(), venn_radius()]}}
	var r := {"at": venn_right(), "radius": venn_radius() * 0.6, "zone": {"circle": [venn_right(), venn_radius()]}}
	if rolling:
		return [l]
	if next.is_empty() or next.t - time > num("preempt", 1.4) * 0.5:
		return []
	match next.kind:
		Kind.CENTER:
			return [l]
		Kind.EDGE:
			return [r]
		Kind.BOTH:
			return [l, r]
	return []


## A good player (issue #333): hits each note where it should be, on time,
## and drums fast on a roll.
var _bot_ups: Array = []   # [when, index, where]
var _bot_roll := 0.0


func has_autoplay() -> bool:
	return true


func autoplay(_delta: float) -> Dictionary:
	var touches := []
	for u in _bot_ups.duplicate():
		if time >= float(u[0]):
			touches.append([u[1], u[2], false])
			_bot_ups.erase(u)
	var c := spot(Kind.CENTER)
	var rim := spot(Kind.EDGE)
	for n in notes:
		if not n.done and n.kind == Kind.ROLL and not n.get("call", false) and time >= n.t and time <= n.end and time >= _bot_roll and _bot_ups.is_empty():
			_bot_roll = time + 0.08
			touches.append([0, c, true])
			_bot_ups.append([time + 0.03, 0, c])
	var next := _next_note()
	if not next.is_empty() and time >= next.t - 0.005 and not next.has("bot"):
		next["bot"] = true
		var parts: Array = [c] if next.kind == Kind.CENTER else ([rim] if next.kind == Kind.EDGE else [c, rim])
		for i in parts.size():
			touches.append([i, parts[i], true])
			_bot_ups.append([time + 0.06, i, parts[i]])
	return {"touches": touches} if not touches.is_empty() else {}
