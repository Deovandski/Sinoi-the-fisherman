extends FightMode
## The new fishing fight (Deovandski, 2027-01-02, approved; white paper
## chapter 18; numbers in data/line_fight.json). The fish
## drags a bar along a line and Sinoi keeps his hook inside it, as in Stardew
## Valley. Stronger fish turn onto more lines: up and down, then left and
## right, then the diagonals. The rod decides which of them he can follow, the
## bobber how wide the bar is, the reel how fast it runs.
##
## - The hook follows the hand with a little weight, the same with a finger, a
##   mouse (no press needed), a stick and the arrow keys.
## - The gauge has a mark for each line past the first. It waits there until
##   the fish has turned onto a line it hasn't used, so a rod always meets
##   every line a fish has. A line it can't follow snaps, and you see why.
## - A legend swims any way: the bar is a square, in open water.
## - The other hand has the reel, on the strip beside the box (LineReel): spin
##   it down to pull the fish in, up to give it line, hold it still, slowly or
##   fast, as the fish asks. An easy fish asks for nothing: pull at will.
## - It's drawn in the scene's own water, never in a tailor's look.
##
## Where the fish is, where the hook is and every length here are in units of
## a box 120 wide, from its middle; _u() turns them into pixels. The fight box
## runs at 80% for the older games; this one was tuned in real seconds, so it
## takes that back.

const MID := 60.0
const ANY_FISH := {"ways": 1, "swim": "wanderer"}
const OK_BAR := GREEN
const OFF_BAR := Color("3f9c86")
const LOST_BAR := RED
const RAIL := Color("bee8fa")
const NIGHT := Color("181425")
const HOOK := ["..ooo..", ".owwwo.", "owwwwwo", "orrrrro", "orrrrro", ".orrro.", "..ooo.."]
const HOOK_INK := {"o": Color("181425"), "w": Color.WHITE, "r": Color("e43b44")}

## "play", then "caught", "lost" (the gauge ran out) or "snapped" (the fish
## ran where the rod can't follow).
var state := "play"
## 0 to 1, the whole fight; segments() cuts it at the marks.
var meter := 0.25
var fish := {}
var gear := {}
var line := 0                 # the fish's line (LineRules.LINES), -1 in open water
var next_line := -1           # the one it's about to turn onto, or -1
var at := 0.0                 # the bar's middle along its line
var hook := 0.0               # the hook along its line
var at_open := Vector2.ZERO   # the same two in open water
var hook_open := Vector2.ZERO
var half := 12.0              # half the bar
var inside := false
var middle := false           # in the bar's middle third
var missing := false          # the rod can't follow this line
var perfect := true           # never outside the bar
var turns := 0
var seconds := 0.0            # real seconds, at full game speed
var _marks: Array = []
var _mark := 0
var _seen: Array = [0]
var _swim := {}
var _reach := 40.0
var _wait := 0.6
var _goal := 0.0
var _goal_open := Vector2.ZERO
var _vel := 0.0
var _vel_open := Vector2.ZERO
var _turn_in := 6.0
var _warn := 0.0
var _swing := 0.0
var _burst := 0.0
var _strain := 0.0
var _hook_line := 0           # the line the hook is on (the old one when it's missing)
var _from := Vector2(0, 1)    # the bar's way before the turn, for the swing
var _in_time := 0.0
var _judged_time := 0.0
var _was_inside := true
var _flip := false
var _hand := Vector2.ZERO     # where the hand is, in units from the middle
var _stick := Vector2.ZERO
var _by_arrows := false       # the arrows moved the hand last: it stays put
var _glide := false           # Hold to play, on a controller
var _ending := 0.0
var reel := LineReel.new()
var _thumbs := {}             # the fingers on the reel: index -> how high it was
var _second := Vector2.ZERO   # the second stick
var _second_keys := false
var _second_fast := false
var _bot_at := 0.0            # the autoplay's thumb: seconds into its stroke
var _bot_seen := 0.0


func _start() -> void:
	fish = tuning.get("fish", ANY_FISH)
	gear = tuning.get("gear", {"ways": LineRules.OPEN, "level": 0})
	_swim = LineRules.data().swims.get(str(fish.get("swim", "wanderer")), {"wait": [0.9, 0.25], "pace": 1.0})
	half = LineRules.bar(gear) / 2.0 * AccessSettings.widen(id, "bar")
	_reach = MID - half - 2.0
	_marks = LineRules.data().marks.get(str(int(fish.get("ways", 1))), [])
	meter = LineRules.num("start")
	_turn_in = _n("turn") * rng.randf_range(0.8, 1.1)
	reel.setup(gear, difficulty, rng)
	if is_open():
		line = -1
	cue = ""


## The fish swims any way: a legend.
func is_open() -> bool:
	return int(fish.get("ways", 1)) == LineRules.OPEN


## The fish's strength is the fight's difficulty.
func _n(key: String) -> float:
	return LineRules.num(key, difficulty)


## The gauge, a segment for each line the fish has, cut at the marks.
func segments() -> Array[float]:
	var out: Array[float] = []
	var from := 0.0
	for m: float in _marks + [1.0]:
		out.append(clampf((meter - from) / (m - from), 0.0, 1.0))
		from = m
	return out


func segment() -> int:
	return _mark


## Where the meter started, in the first segment.
func segment_start() -> float:
	return LineRules.num("start") / (float(_marks[0]) if not _marks.is_empty() else 1.0) if _mark == 0 else 0.0


## The share of the fight he kept the hook in the bar.
func kept() -> float:
	return _in_time / _judged_time if _judged_time > 0.0 else 0.0


# --- The hand -------------------------------------------------------------------------

func max_fingers() -> int:
	return 2


func hovers() -> bool:
	return true


func pad_stick_only() -> bool:
	return true


## Hold to play on a controller: A held, the hook finds the bar by itself (a
## finger and a mouse have HoldToPlay's own way).
func pad_buttons() -> Array:
	return [JOY_BUTTON_A] if HoldToPlay.kind_for(id) == "follow" else []


func pad_button(_button: int, pressed: bool) -> void:
	_glide = pressed


func pad_axis(stick: Vector2) -> void:
	_stick = stick


func pad_lesson(hands: Array) -> Dictionary:
	var out := {"stick": Vector2.ZERO, "second": Vector2.ZERO}
	for h: Dictionary in hands:
		if not on_strip(h.at):
			out.stick = ((h.at - center()) / _u(MID)).limit_length(1.0)
	out.second = Vector2(0.0, _push_shown())
	return out


## How far a stick would lean to turn the reel as it turns now.
func _push_shown() -> float:
	var v := reel.speed / reel.num("good_fast")
	return 0.0 if absf(reel.speed) < reel.num("still") else clampf(v, -1.0, 1.0)


func _move_hand(dt: float, fingers: Dictionary) -> void:
	var on_box := fingers.keys().filter(func(i): return not _thumbs.has(i))
	if not on_box.is_empty():
		_hand = (fingers[on_box[0]] - center()) / _u(1.0)
		_by_arrows = false
	elif on_mouse and not by_cpu and not _thumbs.is_empty():
		pass   # the mouse drags the reel: the hook stays where it was
	elif on_mouse and not by_cpu and hover_at != Vector2(-1.0, -1.0):
		_hand = (hover_at - center()) / _u(1.0)
	elif on_buttons and not by_cpu:
		if _glide:
			_hand = _hand.move_toward(_bar_at(), HoldToPlay.pull() * 2.0 * MID * dt)
		elif pad_arrows != Vector2.ZERO:
			_hand += pad_arrows * float(LineRules.data().hook.keys) * dt
			_by_arrows = true
		elif _stick != Vector2.ZERO or not _by_arrows:
			# The stick is where the hand is. PadInput makes a small push smaller
			# for the cursors; here half a push is half the way.
			_hand = _stick.normalized() * sqrt(_stick.length()) * MID
			_by_arrows = false
	_hand = _hand.clamp(Vector2(-MID + 4.0, -MID + 4.0), Vector2(MID - 4.0, MID - 4.0))


func _move_hook(dt: float) -> void:
	var h: Dictionary = LineRules.data().hook
	var ease := minf(1.0, dt * float(h.ease))
	var top := float(h.top) * dt
	if missing:
		return
	if line < 0:
		var d := (_hand - hook_open) * ease
		hook_open += d.clamp(Vector2(-top, -top), Vector2(top, top))
	else:
		hook += clampf((clampf(_hand.dot(LineRules.LINES[line]), -MID + 4.0, MID - 4.0) - hook) * ease, -top, top)


# --- The reel -------------------------------------------------------------------------

func strip_part() -> float:
	return 0.24


func strip_finger(index: int) -> bool:
	return _thumbs.has(index)


func wheel(notches: float) -> void:
	if state == "play" and not reel_plays_itself():
		reel.push(notches * reel.num("wheel"))


func pad_second(stick: Vector2, keys := false, fast := false) -> void:
	_second = stick
	_second_keys = keys
	_second_fast = fast


## Settings › Accessibility › Automatic reel, and One-hand play on touch.
func reel_plays_itself() -> bool:
	return AccessSettings.auto_reel or AccessSettings.one_hand and not on_mouse and not on_buttons


## The spool follows a thumb, the second stick or its keys, and coasts alone.
func _turn_reel(dt: float, fingers: Dictionary) -> void:
	for i in _thumbs.keys():
		if not fingers.has(i):
			_thumbs.erase(i)
	var moved := INF
	for i in fingers:
		if _thumbs.has(i):
			moved = (fingers[i].y - float(_thumbs[i])) / _u(1.0)
			_thumbs[i] = fingers[i].y
		elif _thumbs.is_empty() and on_strip(fingers[i]):
			_thumbs[i] = fingers[i].y
			moved = 0.0
	if missing:
		reel.coast(dt)
	elif reel_plays_itself():
		if reel.age > 0.25:
			reel.turn(reel.wanted(), dt)
	elif moved != INF:
		reel.turn(moved / maxf(dt, 0.001), dt)
	elif (on_buttons or on_mouse) and _second.y != 0.0:
		var key := reel.num("key_fast" if _second_fast else "key")
		reel.turn(signf(_second.y) * key if _second_keys else _second.y * reel.num("stick"), dt)
	else:
		reel.coast(dt)


# --- The fight ------------------------------------------------------------------------

func _step(delta: float, fingers: Dictionary) -> float:
	var dt := delta / FightCatalog.speed()
	if state != "play":
		_ending += dt
		return 0.0
	seconds += dt
	_turn_reel(dt, fingers)
	_move_hand(dt, fingers)
	if line < 0:
		_swim_open(dt)
	elif _swing > 0.0:
		_swing -= dt
		at *= maxf(0.0, 1.0 - dt * 8.0)
		_vel = 0.0
	else:
		_swim_line(dt)
	_move_hook(dt)
	var was := meter
	if missing:
		_strain_line(dt)
	elif _swing <= 0.0:
		_judge_hook(dt)
	if not missing:
		_play_reel(dt)
	_say_cue()
	return meter - was


## How fast the bar runs, units a second.
func speed() -> float:
	return _n("speed") * float(_swim.pace) * (1.0 - float(gear.get("brake", 0.0)))


func _wait_time() -> float:
	return LineRules.blend(_swim.wait, difficulty) * rng.randf_range(0.6, 1.4)


func _swim_open(dt: float) -> void:
	if not missing and int(gear.get("ways", 1)) < LineRules.OPEN and seconds > LineRules.num("open"):
		missing = true   # a lesser rod on a legend: it's off into open water
		sfx("miss")
	_wait -= dt
	if _wait <= 0.0:
		_wait = _wait_time() + 0.35
		var to := Vector2.from_angle(rng.randf_range(0.0, TAU)) * sqrt(rng.randf()) * _reach * 1.15
		_goal_open = to.clamp(Vector2(-_reach, -_reach), Vector2(_reach, _reach))
	var d := _goal_open - at_open
	_vel_open += (d.normalized() * minf(speed(), d.length() * 4.0) - _vel_open) * minf(1.0, dt * 5.0)
	at_open = (at_open + _vel_open * dt).clamp(Vector2(-_reach, -_reach), Vector2(_reach, _reach))


func _swim_line(dt: float) -> void:
	_wait -= dt
	if _wait <= 0.0:
		_goal = _pick_goal()
		_wait = _wait_time() + absf(_goal - at) / speed()
	if int(fish.get("ways", 1)) > 1:
		_turning(dt)
	var d := _goal - at
	var run := 1.35 if d * float(_swim.get("pull", 0)) > 0.0 else 1.0
	_burst = maxf(0.0, _burst - dt)
	if _burst > 0.0:
		run *= LineRules.num("burst_speed")
	_vel += (clampf(d * 4.0, -speed() * run, speed() * run) - _vel) * minf(1.0, dt * (11.0 if _swim.get("quick", false) else 6.0))
	at = clampf(at + _vel * dt, -_reach, _reach)


## Where it swims next, along its line.
func _pick_goal() -> float:
	if next_line >= 0 and _warn < 0.35:
		return 0.0
	var far := rng.randf_range(0.35, 1.0)
	if _swim.get("ends", false):
		far = rng.randf_range(0.55, 1.0)
		return (-far if at > 0.0 else far) * _reach
	if _swim.has("pull") and rng.randf() < 0.62:
		return far * float(_swim.pull) * _reach
	return rng.randf_range(-1.0, 1.0) * _reach


## It turns every few seconds, and at each mark onto a line it hasn't used. The
## next line shows for a moment first, and it swings round near the middle.
func _turning(dt: float) -> void:
	_turn_in -= dt
	var due := _mark < _marks.size() and meter >= float(_marks[_mark]) - 0.0001
	if (_turn_in <= 0.0 or due) and next_line < 0:
		var lines := range(int(fish.ways))
		var others := lines.filter(func(l): return not _seen.has(l)) if due else []
		if others.is_empty():
			others = lines.filter(func(l): return l != line)
		if due:
			_mark += 1
		next_line = others[rng.randi() % others.size()]
		_warn = LineRules.num("warn")
		sfx("tick")
	if next_line < 0:
		return
	_warn -= dt
	if _warn < 0.35:
		_goal = 0.0
	if _warn <= 0.0 and absf(at) < 14.0:
		_from = LineRules.LINES[line]
		_hook_line = line
		line = next_line
		next_line = -1
		if not _seen.has(line):
			_seen.append(line)
		_swing = LineRules.num("swing")
		turns += 1
		_turn_in = _n("turn") * rng.randf_range(0.8, 1.3)
		_wait = 0.0
		_burst = LineRules.num("burst")
		missing = line >= int(gear.get("ways", 1))
		if not missing:
			_hook_line = line
			reel.turned()
		sfx("miss" if missing else "tock")


## The rod can't follow it: the line strains, then snaps.
func _strain_line(dt: float) -> void:
	_strain += dt
	inside = false
	middle = false
	perfect = false
	meter = maxf(0.0, meter - dt * LineRules.num("snap_drain"))
	judge(0.0, dt)
	if _strain > LineRules.num("snap"):
		state = "snapped"


func _judge_hook(dt: float) -> void:
	var off := absf(hook - at)
	if line < 0:
		off = maxf(absf(hook_open.x - at_open.x), absf(hook_open.y - at_open.y))
	inside = off <= half
	middle = off <= half / 3.0
	_judged_time += dt
	judge(1.0 if inside else 0.0, dt)
	if inside:
		_in_time += dt
	elif seconds > LineRules.num("settle") + 0.2:
		perfect = false
		if _was_inside:
			sfx("miss")
	_was_inside = inside
	if seconds < LineRules.num("settle") and not inside:
		return
	if inside:
		meter += dt * _n("fill") * (LineRules.num("gold") if middle else 1.0)
	else:
		meter -= dt * _n("drain") * (1.0 - float(gear.get("hold", 0.0)))
	_settle()


func _play_reel(dt: float) -> void:
	meter += reel.step(dt, next_line < 0 and _swing <= 0.0)
	if reel.changed:
		sfx("tock")
	_settle()


## The gauge stops at the marks, and the fight ends at either end of it.
func _settle() -> void:
	if state != "play":
		return
	if _mark < _marks.size():
		meter = minf(meter, float(_marks[_mark]))
	elif next_line >= 0 and _seen.size() < int(fish.ways):
		meter = minf(meter, 0.99)
	if meter >= 1.0:
		meter = 1.0
		state = "caught"
	elif meter <= 0.0:
		meter = 0.0
		state = "lost"


func _say_cue() -> void:
	if missing:
		cue = tr("Your rod can't follow!")
	elif next_line >= 0:
		cue = tr("It's turning!")
	elif reel.strains():
		cue = reel_words(reel.ask) if reel.speed * signf(reel.ask) <= 0.0 or reel.ask < 0 else tr("Too fast!")
	elif not inside and seconds > LineRules.num("settle") and _swing <= 0.0:
		cue = tr("Back into the bar!")
	elif reel.ask != LineReel.AT_WILL:
		cue = reel_words(reel.ask)
	else:
		cue = tr("Reel in as you like") if seconds < 4.0 and int(fish.get("ways", 1)) < LineRules.OPEN else ""


static func reel_words(ask: int) -> String:
	match ask:
		LineReel.GIVE_FAST:
			return TranslationServer.translate("Give line, fast!")
		LineReel.GIVE:
			return TranslationServer.translate("Give it line")
		LineReel.HOLD:
			return TranslationServer.translate("Hold the reel still")
		LineReel.PULL:
			return TranslationServer.translate("Reel in slowly")
		LineReel.PULL_FAST:
			return TranslationServer.translate("Reel in fast!")
	return ""


# --- For the box ----------------------------------------------------------------------

## The bar's middle, in units from the box's.
func _bar_at() -> Vector2:
	return at_open if line < 0 else LineRules.LINES[line] * at


func _hook_at() -> Vector2:
	return hook_open if line < 0 else LineRules.LINES[_hook_line] * hook


func _u(units: float) -> float:
	return units * side / (MID * 2.0)


func targets() -> Array:
	return [] if missing else [{"at": center() + _bar_at() * _u(1.0), "radius": _u(half)}]


func finger_aim(finger: Vector2, _order := 0, _count := 1) -> Dictionary:
	if missing or state != "play":
		return {}
	var to := center() + _bar_at() * _u(1.0)
	var off := (finger - to) / _u(1.0)
	var away := maxf(absf(off.x), absf(off.y)) if line < 0 else absf(off.dot(LineRules.LINES[line]))
	return {"ok": away <= half, "to": to}


func has_autoplay() -> bool:
	return true


func autoplay(_delta: float) -> Dictionary:
	var out := {0: center() + _bar_at() * _u(1.0)}
	if not reel_plays_itself():
		var thumb := _bot_thumb()
		if thumb != Vector2.INF:
			out[1] = thumb
	return {"fingers": out, "touches": []}


## The autoplay's thumb on the reel: strokes the way it should turn, lifted
## between them; held still, it stays down. INF while it's up.
func _bot_thumb() -> Vector2:
	if reel.age < 0.2 and reel.ask != LineReel.AT_WILL:
		_bot_at = 0.0
		_bot_seen = seconds
		return Vector2.INF   # seeing it change
	var dt := clampf(seconds - _bot_seen, 0.0, 0.1)
	_bot_seen = seconds
	var v := reel.wanted()
	var x := strip_rect().get_center().x
	if v == 0.0:
		return Vector2(x, side * 0.5)
	var long := 78.0 / absf(v)
	_bot_at = fmod(_bot_at + dt, long + 0.14)
	if _bot_at > long:
		return Vector2.INF
	var y := _bot_at / long * 0.65
	return Vector2(x, side * (0.18 + y if v > 0.0 else 0.83 - y))


# --- Drawing --------------------------------------------------------------------------

## It wears no look: the fish and the scene's water in their own colours.
func own_look(_look_id: String) -> bool:
	return true


## The scene shows through, deeper towards the bottom. High contrast takes the
## plain dark box.
func draws_water() -> bool:
	return not AccessSettings.high_contrast


func _draw_pad(canvas: CanvasItem, _shadow: bool) -> void:
	var calm := AccessSettings.calm
	if draws_water():
		_draw_water(canvas, calm)
	var way := _way(calm)
	if line < 0:
		_draw_open(canvas)
	else:
		_draw_line_bar(canvas, way, calm)
	_draw_fish(canvas, way, calm)
	if state == "play":
		_draw_hook(canvas)


## The spool on the strip (the grooves of Ice Jig's track, turning with it): in
## the middle, arrows the way it should turn, one for slowly and three for
## fast, or two bars to hold it still. On the box's side, how fast it turns now
## and what's right. Green right, red straining the line, gold just changed.
func draw_strip(canvas: CanvasItem, taller := 0.0) -> void:
	var r := strip_rect(taller)
	if r.size.x < 4.0:
		return
	var strong := AccessSettings.high_contrast
	var tint := _reel_tint()
	canvas.draw_rect(r, Color.BLACK if strong else Color("14202e"))
	# The line wound on it: brighter in the middle, like a round spool.
	var step := maxf(_u(7.0), 4.0)
	var y := fposmod(_u(reel.spool), step)
	while y < r.size.y:
		var round := sin(PI * y / r.size.y)
		canvas.draw_rect(Rect2(r.position.x + 1.0, floorf(r.position.y + y), r.size.x - 2.0, 1.0), Color(1, 1, 1, 0.07 + 0.2 * round))
		y += step
	var meter_w := maxf(roundf(r.size.x * 0.14), 2.0)
	_draw_reel_speed(canvas, Rect2(r.end.x - meter_w - 2.0 if strip_left() else r.position.x + 2.0, r.position.y + 2.0, meter_w, r.size.y - 4.0), tint)
	var mid := r.get_center() + Vector2((-1.0 if strip_left() else 1.0) * (meter_w + 1.0) / 2.0, 0.0)
	_draw_reel_ask(canvas, mid, r.size.x, tint)
	_draw_reel_glyph(canvas, mid.x, r)
	canvas.draw_rect(r, tint, false, 2.0 if reel.strains() or reel.in_grace() and reel.ask != LineReel.AT_WILL else 1.0)


func _reel_tint() -> Color:
	var strong := AccessSettings.high_contrast
	if reel.ask == LineReel.AT_WILL:
		return Color.WHITE if strong else Color("6fa3c0")
	if reel.strains():
		return Color("ff8a8a") if strong else RED
	if reel.is_right():
		return Color.WHITE if strong else GREEN
	return GOLD


## How fast the reel turns: still in the middle, down pulling, up giving. What's
## right now is filled in.
func _draw_reel_speed(canvas: CanvasItem, r: Rect2, tint: Color) -> void:
	canvas.draw_rect(r, Color(1, 1, 1, 0.12))
	var band := reel.band()
	var from := _reel_height(band.x)
	var to := _reel_height(band.y)
	canvas.draw_rect(Rect2(r.position.x, r.position.y + r.size.y * from, r.size.x, maxf(r.size.y * (to - from), 1.0)), Color(tint, 0.65))
	var y := roundf(r.position.y + r.size.y * _reel_height(reel.speed))
	canvas.draw_rect(Rect2(r.position.x - 2.0, y - 1.0, r.size.x + 4.0, 3.0), NIGHT)
	canvas.draw_rect(Rect2(r.position.x - 1.0, y, r.size.x + 2.0, 1.0), Color.WHITE)


## 0 at the top of the reel's scale to 1 at its foot. Still, slow and fast get
## room each: a straight scale would squeeze slow and still into a few pixels.
func _reel_height(v: float) -> float:
	var still := reel.num("still")
	var fast := reel.num("fast")
	var a := absf(v)
	var part := a / still * 0.1 if a <= still else (0.1 + (a - still) / (fast - still) * 0.2 if a <= fast else 0.3 + clampf((a - fast) / (reel.num("good_fast") * 1.5 - fast), 0.0, 1.0) * 0.2)
	return 0.5 + part * signf(v)


func _draw_reel_ask(canvas: CanvasItem, mid: Vector2, wide: float, tint: Color) -> void:
	var w := clampf(roundf(wide * 0.2), 2.0, 9.0)
	if reel.ask == LineReel.HOLD:
		for s: float in [-1.0, 1.0]:
			canvas.draw_rect(Rect2(mid + Vector2(-w, s * w * 0.6 - w * 0.25), Vector2(w * 2.0, w * 0.5)).grow(1.0), NIGHT)
			canvas.draw_rect(Rect2(mid + Vector2(-w, s * w * 0.6 - w * 0.25), Vector2(w * 2.0, w * 0.5)), tint)
		return
	var fast := absi(reel.ask) == 2
	var way := -1.0 if reel.ask < 0 else 1.0
	var count := 3 if fast else 1
	# The arrows move the way to spin, quicker for fast; Reduce motion keeps them still.
	var slide := 0.0 if AccessSettings.calm else (fmod(seconds * (2.4 if fast else 1.0), 1.0) - 0.5) * w * 0.9
	for i in count:
		var tip := mid + Vector2(0.0, way * ((i - (count - 1) / 2.0) * w * 1.5 + w * 0.5 + slide))
		var points := PackedVector2Array([tip + Vector2(-w, -way * w), tip, tip + Vector2(w, -way * w)])
		canvas.draw_polyline(points, NIGHT, maxf(w * 0.5, 2.0) + 2.0)
		canvas.draw_polyline(points, tint, maxf(w * 0.5, 2.0))


## What turns it: W at the top and S at the foot of the strip, the one to press
## bright, with Shift beside it for fast; a mouse's wheel or the second stick
## at the foot.
func _draw_reel_glyph(canvas: CanvasItem, x: float, r: Rect2) -> void:
	if side < 110.0 or not (on_buttons or on_mouse) or reel_plays_itself():
		return
	var pad := LessonHands._pad()
	if pad != null and pad.reel_on_keys():
		for up: bool in [true, false]:
			var now := reel.ask != LineReel.HOLD and (reel.ask < 0) == up
			var list := ButtonGlyph.reel_keys(up, now and absi(reel.ask) == 2)
			var y := r.position.y + 4.0 if up else r.end.y - 4.0
			for t: Texture2D in list:
				var at := Vector2(x - t.get_width() / 2.0, y if up else y - t.get_height()).round()
				canvas.draw_texture(t, at, Color.WHITE if now else Color(1, 1, 1, 0.4))
				y += (t.get_height() + 2.0) * (1.0 if up else -1.0)
		return
	var foot := Vector2(x, r.end.y)
	if on_mouse:
		LessonHands.mouse(canvas, foot - Vector2(0.0, 13.0), false, false, 0.8, signf(reel.wanted()))
		return
	var list: Array = ButtonGlyph.reel(reel.ask)
	var y := foot.y - 4.0
	for t: Texture2D in list:
		y -= t.get_height()
		canvas.draw_texture(t, Vector2(foot.x - t.get_width() / 2.0, y).round())
		y -= 2.0


func _draw_water(canvas: CanvasItem, calm: bool) -> void:
	# Beside the scene (a wide screen) the sky is behind the box, so less shows.
	var top := Color("0f74b3", 0.55 if line_in == Vector2.INF or line_in.y < 1.0 else 0.88)
	var deep := Color("10304c", 0.9)
	canvas.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(side, 0), Vector2(side, side), Vector2(0, side)]), PackedColorArray([top, top, deep, deep]))
	var drift := 0.0 if calm else seconds * 2.0
	for i in 22:
		var x := fposmod(i * 53.0 + drift * (1.0 + i % 3), side)
		canvas.draw_rect(Rect2(floorf(x), floorf(fposmod(i * 37.0, side)), 1 + i % 3, 1), Color(1, 1, 1, 0.14))


## The way the bar lies now: its line's, or part of the way round while it
## swings. Reduce flashing and motion turns it at once.
func _way(calm: bool) -> Vector2:
	if line < 0:
		return Vector2.DOWN
	var to: Vector2 = LineRules.LINES[line]
	if _swing <= 0.0 or calm:
		return to
	var near := to if _from.dot(to) >= 0.0 else -to
	return _from.slerp(near, 1.0 - clampf(_swing / LineRules.num("swing"), 0.0, 1.0))


func _draw_line_bar(canvas: CanvasItem, way: Vector2, calm: bool) -> void:
	var c := center()
	var end := way * _u(MID - 2.0)
	canvas.draw_line(c - end, c + end, Color(RAIL, 0.35), 4.0)
	for e in [-end, end]:
		canvas.draw_rect(Rect2((c + e - Vector2(1, 1)).round(), Vector2(3, 3)), RAIL)
	if next_line >= 0:
		var to: Vector2 = LineRules.LINES[next_line] * _u(MID - 2.0)
		if calm or int(seconds * 6.0) % 3 != 0:
			canvas.draw_dashed_line(c - to, c + to, GOLD, 2.0, 4.0)
	_draw_slab(canvas, c + way * _u(at), way, _u(half), _u(11.0))


func _draw_open(canvas: CanvasItem) -> void:
	canvas.draw_rect(Rect2(2, 2, side - 4, side - 4), Color(RAIL, 0.4), false, 1.0)
	_draw_slab(canvas, center() + at_open * _u(1.0), Vector2.DOWN, _u(half), _u(half))


## The bar: its middle third fills the gauge faster, so it's gold.
func _draw_slab(canvas: CanvasItem, mid: Vector2, way: Vector2, long: float, wide: float) -> void:
	var strong := AccessSettings.high_contrast
	var body := LOST_BAR if missing else (OK_BAR if inside or strong else OFF_BAR)
	if missing or strong:
		canvas.draw_colored_polygon(_corners(mid, way, long, wide), Color(body, 1.0 if strong else 0.72))
	elif line < 0:
		canvas.draw_colored_polygon(_corners(mid, way, long, wide), Color(body, 0.72))
		canvas.draw_colored_polygon(_corners(mid, way, long / 3.0, long / 3.0), Color(GOLD, 0.6))
	else:
		for end: float in [-2.0 / 3.0, 2.0 / 3.0]:
			canvas.draw_colored_polygon(_corners(mid + way * long * end, way, long / 3.0, wide), Color(body, 0.72))
		canvas.draw_colored_polygon(_corners(mid, way, long / 3.0, wide), Color(GOLD, 0.72))
	var edge := _corners(mid, way, long, wide)
	edge.append(edge[0])
	canvas.draw_polyline(edge, Color("ffd9d2") if missing else (Color("e1ffbe") if inside else Color("96d28c")), 1.0)


static func _corners(mid: Vector2, way: Vector2, long: float, wide: float) -> PackedVector2Array:
	var a := way * long
	var b := way.orthogonal() * wide
	return PackedVector2Array([mid - a - b, mid + a - b, mid + a + b, mid - a + b])


func _draw_fish(canvas: CanvasItem, way: Vector2, calm: bool) -> void:
	var v := _vel_open.x if line < 0 else _vel * way.x
	if absf(v) > 6.0:
		_flip = v < 0.0
	var mid := center() + (at_open if line < 0 else way * at) * _u(1.0)
	if not calm:
		mid.y += sin(seconds * 5.0)
		if missing:
			mid.x += sin(seconds * 50.0) * 2.0
	if state == "lost" or state == "snapped":
		mid += Vector2(-1.0 if _flip else 1.0, 0.5) * _ending * 90.0
	if fish_art == null:
		fish_art = FishCatalog.art("sabala", 32)   # nobody said which
	var size := fish_art.get_size()
	var rect := Rect2((mid - size / 2.0).round(), size)
	if _flip:
		rect.size.x = -size.x
	canvas.draw_texture_rect(fish_art, rect, false)


func _draw_hook(canvas: CanvasItem) -> void:
	var tip := (center() + _hook_at() * _u(1.0)).round()
	var from := line_in if line_in != Vector2.INF else Vector2(side / 2.0, 0.0)
	canvas.draw_line(from, tip - Vector2(0, 3), Color("ff8f8f") if missing or reel.strains() else Color("f4f7fb"), 1.0)
	if AccessSettings.high_contrast:   # a white hook in a black ring, seen in the white bar and out of it
		canvas.draw_circle(tip, 6.0, Color.BLACK)
		canvas.draw_circle(tip, 3.5, GREEN)
		return
	for y in HOOK.size():
		for x in str(HOOK[y]).length():
			var ink := str(HOOK[y])[x]
			if ink != ".":
				canvas.draw_rect(Rect2(tip + Vector2(x - 3, y - 3), Vector2.ONE), HOOK_INK[ink])
