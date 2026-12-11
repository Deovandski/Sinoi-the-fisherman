class_name PadBot
extends RefCounted
## A controller player for the measurement in issue #520: it knows exactly
## what the best player would do (the mode's autoplay, the CPU player at skill 10), but it has to
## get there the way a stick does. Each finger is a cursor that crosses the
## pad in `cursor_time` seconds at most, and it can only touch down once the
## cursor reaches the spot. So the difference between it and the CPU player
## is what a controller costs in each game, before any tuning.
##
##   var bot := PadBot.new(mode, 0.6, 42)
##   change += bot.play(delta)              # its touches go to the mode
##   change += mode.step(delta, bot.fingers)
##
## It plays like FightStage's virtual fingers (#520): at most two cursors,
## finger 1 and finger 2, starting in the middle or a third in from each side.

## Within this many pixels the cursor is on the spot.
const NEAR := 3.0
## A touch it couldn't reach in this many seconds is given up, as a person
## would let a tap go.
const GIVE_UP := 0.8
const INDEX := 300

var mode: FightMode
var cursor_time := 0.6
var fingers := {}             # touch index -> pad position (held fingers)

var _cursor := {}             # slot (1, 2) -> pad position
var _down := {}               # slot -> true while touching
var _slot_of := {}            # the autoplay's finger index -> slot
var _queue := {1: [], 2: []}  # slot -> [[age, pressed, at], ...] touches waiting for the cursor
var _hold := {}               # slot -> where the autoplay holds that finger now
var _by_hold := {}            # slot -> true when it went down for a hold, not a tap


func _init(p_mode: FightMode, p_cursor_time := 0.6, _seed := 0) -> void:
	mode = p_mode
	cursor_time = p_cursor_time
	var count := mini(mode.max_fingers(), 2)
	for n in range(1, count + 1):
		var side := mode.side
		_cursor[n] = Vector2(side / 2.0, side / 2.0) if count < 2 else Vector2(side * (1.0 if n == 1 else 2.0) / 3.0, side / 2.0)


## One frame. Returns the meter change from its touches.
func play(delta: float) -> float:
	var change := 0.0
	if mode == null or not mode.has_autoplay():
		return change
	var input: Dictionary = mode.autoplay(delta)
	for t in input.get("touches", []):
		var slot := _slot(int(t[0]), t[1])
		(_queue[slot] as Array).append([0.0, bool(t[2]), t[1]])
	_hold.clear()
	for index in input.get("fingers", {}):
		_hold[_slot(int(index), input.fingers[index])] = input.fingers[index]
	var speed := mode.side / cursor_time
	for slot in _cursor:
		var q: Array = _queue[slot]
		for item in q:
			item[0] = float(item[0]) + delta
		# Waiting too long: a press is given up with its release.
		while not q.is_empty() and float(q[0][0]) > GIVE_UP and bool(q[0][1]) and not _down.has(slot):
			q.pop_front()
			if not q.is_empty() and not bool(q[0][1]):
				q.pop_front()
		var goal: Vector2 = _cursor[slot]
		if not q.is_empty():
			goal = q[0][2]
		elif _hold.has(slot):
			goal = _hold[slot]
		_cursor[slot] = (_cursor[slot] as Vector2).move_toward(goal, speed * delta)
		var index: int = INDEX + int(slot)
		if not q.is_empty() and (_cursor[slot] as Vector2).distance_to(goal) <= NEAR:
			var pressed: bool = q[0][1]
			q.pop_front()
			if pressed and not _down.has(slot):
				_down[slot] = true
				change += mode.touch(index, _cursor[slot], true)
			elif not pressed and _down.has(slot):
				_down.erase(slot)
				change += mode.touch(index, _cursor[slot], false)
		elif q.is_empty():
			# A finger the autoplay only holds (no tap first): down once the
			# cursor is there, up when it stops holding it.
			if _hold.has(slot) and not _down.has(slot) and (_cursor[slot] as Vector2).distance_to(_hold[slot]) <= NEAR:
				_down[slot] = true
				_by_hold[slot] = true
				change += mode.touch(index, _cursor[slot], true)
			elif not _hold.has(slot) and _by_hold.has(slot) and _down.has(slot):
				_down.erase(slot)
				_by_hold.erase(slot)
				change += mode.touch(index, _cursor[slot], false)
	fingers.clear()
	for slot in _down:
		fingers[INDEX + slot] = _cursor[slot]
	return change


## Which cursor plays the autoplay's finger `index`: the one it already has,
## else the free cursor nearest to where it goes down.
func _slot(index: int, at: Vector2) -> int:
	if _slot_of.has(index):
		return _slot_of[index]
	var best := 1
	var used: Array = _slot_of.values()
	var best_d := INF
	for slot in _cursor:
		var d := (_cursor[slot] as Vector2).distance_to(at) + (1000.0 if used.has(slot) else 0.0)
		if d < best_d:
			best_d = d
			best = slot
	_slot_of[index] = best
	return best
