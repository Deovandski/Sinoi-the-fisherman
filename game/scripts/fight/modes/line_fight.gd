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
## - The other hand has the reel, beside the box or under it (LineReel, drawn by
##   ReelView): reel in, let line out or hold it still, slowly or fast, as the
##   fish asks. An easy fish asks for nothing: pull at will. Reeling in, the
##   bar calms down: one hard thing at a time.
## - Reeled wrong, the line strains, yellow and then red, and snaps.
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
## ran where the rod can't follow: `missing`; or the reel was turned wrong).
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
var _thumbs := {}             # the fingers on the reel: index -> where it was
var _hooks := {}              # the ones with the hook: index -> true
var _spin := SpinReader.new()
var _stick_spin := SpinReader.new()
var _tap := {"way": 0, "down": -9.0, "up": -9.0, "fast": false}   # the two buttons' last press
var _trail: Array[Vector2] = []
var _second := Vector2.ZERO   # the reel's stick
var _second_keys := false
var _second_fast := false
var _triggers := Vector2.ZERO
var _calm := 1.0              # how fast the bar runs now, of its speed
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
	var out := {"stick": Vector2.ZERO}
	for h: Dictionary in hands:
		if not on_strip(h.at):
			out.stick = ((h.at - center()) / _u(MID)).limit_length(1.0)
	var turning := 0 if absf(reel.speed) < reel.num("still") or reel_plays_itself() else int(signf(reel.speed))
	if ReelView.way_now() == "buttons":
		out["triggers"] = turning
	else:
		out["second"] = stick_shown()
	return out


## Where the reel's stick is, as the reel turns now.
func stick_shown() -> Vector2:
	if absf(reel.speed) < reel.num("still"):
		return Vector2.ZERO
	if ReelView.way_now() == "slide":
		return Vector2(0.0, clampf(reel.speed / reel.num("good_fast"), -1.0, 1.0))
	return Vector2.from_angle(reel.angle())


func _move_hand(dt: float, fingers: Dictionary) -> void:
	var on_box := fingers.keys().filter(func(i): return _hooks.has(i))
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
	return 0.44


func strip_least() -> float:
	return 38.0


func own_line() -> bool:
	return true


## Drawing circles, the thumb is anywhere: with a finger on the hook, the next
## one is the reel's wherever it goes down. A reel that turns itself takes none.
func strip_takes(at: Vector2, others: int) -> bool:
	return not reel_plays_itself() and (on_strip(at) or others > 0 and ReelView.way_now() == "circles")


func wheel(notches: float) -> void:
	if state == "play" and not reel_plays_itself():
		reel.push(notches * reel.num("wheel"))


func pad_second(stick: Vector2, keys := false, fast := false) -> void:
	_second = stick
	_second_keys = keys
	_second_fast = fast


func pad_triggers(pulled: Vector2) -> void:
	_triggers = pulled


## Settings › Accessibility › The reel's thumb: Automatic, and One-hand play on touch.
func reel_plays_itself() -> bool:
	return AccessSettings.reel_way == "auto" or AccessSettings.one_hand and not on_mouse and not on_buttons


## The reel's parts where they're drawn, in pad space (ReelView.plan()).
func reel_plan() -> Dictionary:
	return ReelView.plan(strip_rect(), strip_deck.has_area(), strip_left(), not on_mouse and not on_buttons, ReelView.way_now())


## The spool follows a thumb, the wheel, a stick, the triggers or the keys, and
## coasts alone.
func _turn_reel(dt: float, fingers: Dictionary) -> void:
	var by_thumb := _thumb_speed(dt, fingers)
	if missing:
		reel.coast(dt)
	elif reel_plays_itself():
		if reel.age > 0.25:
			reel.turn(reel.wanted(), dt)
	elif by_thumb != INF:
		reel.turn(by_thumb, dt)
	elif (on_buttons or on_mouse) and _second_keys and _second.y != 0.0:
		reel.turn(signf(_second.y) * reel.num("key_fast" if _second_fast else "key"), dt)
	elif not on_buttons or _second_keys:
		reel.coast(dt)
	else:
		_turn_by_pad(dt)


## On a controller: the stick on the reel's side goes round, or up and down;
## or a trigger each way, deeper for faster.
func _turn_by_pad(dt: float) -> void:
	match ReelView.way_now():
		"circles":
			_stick_spin.lean(_second if _second.length() > reel.num("edge") else Vector2.ZERO, seconds)
			if _second.length() > reel.num("edge"):
				reel.turn(_stick_spin.rate(seconds) * 100.0, dt)
				return
		"buttons":
			var pull := _triggers.y - _triggers.x
			if absf(pull) > 0.1:
				var deep: Array = LineRules.data().reel.trigger
				reel.turn(signf(pull) * lerpf(deep[0], deep[1], absf(pull)), dt)
				return
		_:
			if _second.y != 0.0:
				reel.turn(_second.y * reel.num("stick"), dt)
				return
	reel.coast(dt)


## How fast the thumb on the reel turns it; INF with none there. A finger has
## the hook or the reel from when it goes down until it lifts.
func _thumb_speed(dt: float, fingers: Dictionary) -> float:
	for i in _hooks.keys():
		if not fingers.has(i):
			_hooks.erase(i)
	for i in _thumbs.keys():
		if not fingers.has(i):
			_thumbs.erase(i)
			_trail.clear()
			_tap.up = seconds
	for i in fingers:
		if not _thumbs.has(i) and not _hooks.has(i):
			if _thumbs.is_empty() and strip_takes(fingers[i], _hooks.size()):
				_thumbs[i] = fingers[i]
				_thumb_down(fingers[i])
			else:
				_hooks[i] = true
	if _thumbs.is_empty():
		return INF
	var finger: Variant = _thumbs.keys()[0]
	var at: Vector2 = fingers[finger]
	var moved := (at.y - (_thumbs[finger] as Vector2).y) / _u(1.0)
	_thumbs[finger] = at
	# A slower game must not make the same hand look faster.
	var pace := AccessSettings.game_speed
	match ReelView.way_now():
		"circles":
			_spin.move(at, seconds, maxf(side / MID / 2.0, 0.5))
			_trail.append(at)
			if _trail.size() > 14:
				_trail.pop_front()
			return _spin.rate(seconds) * 100.0 * pace
		"buttons":
			_tap.way = _button_at(at)
			return float(_tap.way) * reel.num("button_fast" if _tap.fast else "button")
	return moved / maxf(dt, 0.001) * pace


func _thumb_down(at: Vector2) -> void:
	_spin.down(at)
	_trail.clear()
	# A tap and then a hold, on the same button: fast.
	var way := _button_at(at)
	_tap.fast = way == _tap.way and seconds - float(_tap.up) < reel.num("tap") and float(_tap.up) - float(_tap.down) < reel.num("tap")
	_tap.way = way
	_tap.down = seconds


## Which of the two buttons `at` is on: 1 reels in, -1 lets out.
func _button_at(at: Vector2) -> int:
	var plan := reel_plan()
	return 1 if at.x > ((plan["in"] as Rect2).position.x + (plan["out"] as Rect2).end.x) / 2.0 else -1


# --- The fight ------------------------------------------------------------------------

func _step(delta: float, fingers: Dictionary) -> float:
	var dt := delta / FightCatalog.speed()
	if state != "play":
		_ending += dt
		return 0.0
	seconds += dt
	_turn_reel(dt, fingers)
	var easy := reel.reeling_in() and not missing and next_line < 0 and _swing <= 0.0
	_calm += ((reel.num("calm") if easy else 1.0) - _calm) * minf(1.0, dt * 5.0)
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
	return _n("speed") * float(_swim.pace) * (1.0 - float(gear.get("brake", 0.0))) * _calm


func _wait_time() -> float:
	return LineRules.blend(_swim.wait, difficulty) * rng.randf_range(0.6, 1.4)


func _swim_open(dt: float) -> void:
	if not missing and int(gear.get("ways", 1)) < LineRules.OPEN and seconds > LineRules.num("open"):
		missing = true   # a lesser rod on a legend: it's off into open water
		sfx("miss")
	_wait -= dt * _calm
	if _wait <= 0.0:
		_wait = _wait_time() + 0.35
		var to := Vector2.from_angle(rng.randf_range(0.0, TAU)) * sqrt(rng.randf()) * _reach * 1.15
		_goal_open = to.clamp(Vector2(-_reach, -_reach), Vector2(_reach, _reach))
	var d := _goal_open - at_open
	_vel_open += (d.normalized() * minf(speed(), d.length() * 4.0) - _vel_open) * minf(1.0, dt * 5.0)
	at_open = (at_open + _vel_open * dt).clamp(Vector2(-_reach, -_reach), Vector2(_reach, _reach))


func _swim_line(dt: float) -> void:
	_wait -= dt * _calm
	if _wait <= 0.0:
		_goal = _pick_goal()
		_wait = _wait_time() + absf(_goal - at) / (speed() / _calm)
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
	var was := _strain_step()
	meter += reel.step(dt, next_line < 0 and _swing <= 0.0)
	if reel.changed:
		sfx("tock")
	if _strain_step() > was:
		sfx("creak")
		_buzz("strain")
	if reel.strain >= 1.0 and state == "play":
		state = "snapped"
		perfect = false
		return
	_settle()


## 0 while the line is fine, 1 once it's yellow, 2 once it's red.
func _strain_step() -> int:
	return int(reel.strain >= reel.num("yellow")) + int(reel.strain >= reel.num("red"))


func _buzz(what: String) -> void:
	var pad := LessonHands._pad()
	if pad != null and on_buttons and not by_cpu:
		pad.buzz(what)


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


## Over the box: only what the hook has to do. The reel has its own plate.
func _say_cue() -> void:
	if state == "snapped" and not missing:
		cue = tr("The line snapped!")
	elif missing:
		cue = tr("Your rod can't follow!")
	elif next_line >= 0:
		cue = tr("It's turning!")
	elif not inside and seconds > LineRules.num("settle") and _swing <= 0.0:
		cue = tr("Back into the bar!")
	else:
		cue = tr("Stay in the bar")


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


## The autoplay's thumb on the reel, the way the player's works it: round and
## round, on a button (a tap first for fast), or strokes with a lift between
## them. Held still, a circling one rests where it is. INF while it's up.
func _bot_thumb() -> Vector2:
	if reel.age < 0.2 and reel.ask != LineReel.AT_WILL:
		_bot_at = 0.0
		_bot_seen = seconds
		return Vector2.INF   # seeing it change
	var dt := clampf(seconds - _bot_seen, 0.0, 0.1)
	_bot_seen = seconds
	var v := reel.wanted()
	var plan := reel_plan()
	match ReelView.way_now():
		"circles":
			_bot_at += v / 100.0 * TAU * dt
			var room: Rect2 = plan.thumb
			return room.get_center() + Vector2.from_angle(_bot_at) * clampf(minf(room.size.x, room.size.y) * 0.3, 4.0, 14.0)
		"buttons":
			_bot_at += dt
			if v == 0.0 or absf(v) > reel.num("fast") and _bot_at > 0.08 and _bot_at < 0.18:
				return Vector2.INF
			return (plan["in" if v > 0.0 else "out"] as Rect2).get_center()
	var track: Rect2 = plan.track
	if v == 0.0:
		return track.get_center()
	var tall := track.size.y / _u(1.0)
	var long := tall * 0.65 / absf(v)
	_bot_at = fmod(_bot_at + dt, long + 0.14)
	if _bot_at > long:
		return Vector2.INF
	var y := 0.18 + _bot_at / long * 0.65
	return Vector2(track.get_center().x, track.position.y + track.size.y * (y if v > 0.0 else 1.0 - y))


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
	elif state == "snapped" and not missing:
		_draw_loose_line(canvas)


## The reel, in the hand's place beside the box or under it: the line from it
## to the box, the round arrows the way to turn it, what the fish asks for on
## its plate, and what turns it.
func draw_strip(canvas: CanvasItem) -> void:
	var plan := reel_plan()
	var at: Vector2 = plan.reel
	var tint := _reel_tint()
	if state != "snapped":
		ReelView.draw_line(canvas, at + Vector2(0.0, -plan.radius * 0.6), _line_edge(), reel.strain if not missing else 1.0, seconds)
	ReelView.draw_reel(canvas, at, plan.radius, reel.angle(), meter)
	if state == "play" and not missing:
		ReelView.draw_arrows(canvas, at, plan.radius, reel.ask, seconds, tint, AccessSettings.calm)
	ReelView.draw_wood(canvas, plan.plate, false, tint if reel.ask != LineReel.AT_WILL else ReelView.WOOD_EDGE)
	ReelView.draw_words(canvas, plan.plate, reel_words(), ReelView.CREAM)
	if not reel_plays_itself():
		_draw_how(canvas, plan, tint)


## Green right, gold just changed (or too little), red straining the line.
func _reel_tint() -> Color:
	var strong := AccessSettings.high_contrast
	if reel.ask == LineReel.AT_WILL:
		return Color.WHITE if strong else ReelView.BLUE
	if reel.strains():
		return Color("ff8a8a") if strong else RED
	if reel.is_right():
		return Color.WHITE if strong else GREEN
	return GOLD


## The words on the plate.
func reel_words() -> String:
	if state == "snapped":
		return tr("Snap!")
	match reel.ask:
		LineReel.GIVE_FAST:
			return tr("Let out, fast!")
		LineReel.GIVE:
			return tr("Let out line")
		LineReel.HOLD:
			return tr("Hold it still")
		LineReel.PULL:
			return tr("Reel in")
		LineReel.PULL_FAST:
			return tr("Reel in, fast!")
	return tr("Reel in as you like")


func _draw_how(canvas: CanvasItem, plan: Dictionary, tint: Color) -> void:
	var way := ReelView.way_now()
	var hint: Rect2 = plan.hint
	if hint.size.y < ReelView.ROOM:
		return
	if on_buttons or on_mouse:
		var pad := LessonHands._pad()
		if pad != null and pad.reel_on_keys():
			ReelView.draw_pair(canvas, hint, reel.ask, tint, ButtonGlyph.reel_keys(true, reel.ask == LineReel.GIVE_FAST), ButtonGlyph.reel_keys(false, reel.ask == LineReel.PULL_FAST))
		elif on_mouse:
			ReelView.draw_wheel(canvas, hint, reel.ask, seconds)
		elif way == "buttons":
			ReelView.draw_pair(canvas, hint, reel.ask, tint, [ButtonGlyph.reel_trigger(true)], [ButtonGlyph.reel_trigger(false)])
		else:
			ReelView.draw_stick(canvas, hint, reel.ask, way, seconds, strip_left())
		return
	match way:
		"circles":
			ReelView.draw_thumb_room(canvas, plan.thumb, reel.ask, seconds, _trail if not _thumbs.is_empty() else [])
		"buttons":
			var down := 0 if _thumbs.is_empty() else int(_tap.way)
			ReelView.draw_button(canvas, plan["out"], tr("Let out"), reel.ask, -1, down == -1, tint)
			ReelView.draw_button(canvas, plan["in"], tr("Reel in"), reel.ask, 1, down == 1, tint)
		_:
			ReelView.draw_track(canvas, plan.track, reel.spool, tint)


## Where the line comes into the box: from the reel's side.
func _line_edge() -> Vector2:
	var at: Vector2 = reel_plan().reel
	if strip_deck.has_area():
		return Vector2(clampf(at.x, 6.0, side - 6.0), side)
	return Vector2(0.0 if strip_left() else side, clampf(at.y - _u(10.0), 6.0, side - 6.0))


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
	var strain := 1.0 if missing else reel.strain
	ReelView.draw_line(canvas, _line_edge() + Vector2(0.0, ReelView.tremble(strain, seconds)), tip, strain, seconds, true)
	if AccessSettings.high_contrast:   # a white hook in a black ring, seen in the white bar and out of it
		canvas.draw_circle(tip, 6.0, Color.BLACK)
		canvas.draw_circle(tip, 3.5, GREEN)
		return
	for y in HOOK.size():
		for x in str(HOOK[y]).length():
			var ink := str(HOOK[y])[x]
			if ink != ".":
				canvas.draw_rect(Rect2(tip + Vector2(x - 3, y - 3), Vector2.ONE), HOOK_INK[ink])


## The line, just snapped: what's left on the reel's side falls back.
func _draw_loose_line(canvas: CanvasItem) -> void:
	var from := _line_edge()
	var to := from.lerp((center() + _hook_at() * _u(1.0)), 0.5 * maxf(0.0, 1.0 - _ending * 2.5)) + Vector2(0.0, minf(_ending * 40.0, 16.0))
	ReelView.draw_line(canvas, from, to, 1.0, 0.0, true)
