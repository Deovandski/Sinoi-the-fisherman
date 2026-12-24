class_name CpuPlayer
extends RefCounted
## The CPU player (issue #333, white paper chapter 14): plays a fight-box
## mode (or a land game, on its engine) with the mode's own autoplay, as
## well as a person of `skill` 0 to 10 would. One player for three jobs:
## the intro card's lesson (skill 10, Lesson), the Debug Demo with its skill
## slider, and the stress test (every mode x difficulty x skill).
##
##   var cpu := CpuPlayer.new(mode, 7.0, 42)
##   # each frame:
##   var change := cpu.play(delta)            # its touches go to the mode
##   change += mode.step(delta, cpu.fingers)  # then the mode reads its fingers
##
## Skill is one dial (Deovandski, 2026-12-06): at 10 it plays the autoplay
## exactly; lower, everything it does comes later (reaction time), lands a
## little off (its aim wobbles) and now and then it slips (lets go for a
## moment). All three scale together, so "skill 3" reads as one person.
## Seeded, so a run can be played again the same way.

## At skill 0, the most each of these gets. 0.25 s is about an average
## person's reaction time; over all 28 modes at difficulty 5 (tests/
## test_cpu_player.gd), skill 0 slowly loses the fish, 5 is in the middle
## and 10 plays well.
const SLOWEST := 0.25      # seconds of reaction time
const SHAKIEST := 8.0       # pixels of aim wobble
const SLIPPIEST := 0.4      # slips per second
const SLIP_TIME := 0.3      # seconds a slip lasts

var mode: FightMode
var skill := 10.0
## The fingers it holds now, touch index -> pad position (for mode.step()).
var fingers := {}

## The touches it made in its last frame, [index, where, down]: what the
## Demo shows of a tap too short to be seen in `fingers` (#1064).
var taps: Array = []

## Sharing a two-finger game with a person (the mouse helper, #520;
## Deovandski, 2026-12-11: "have one of them auto play if it is a mouse"):
## `share` "second" plays only the second finger: whenever the game needs two
## fingers at once, the one farther from the person (`person_at`, where their
## pointer is) is this player's, and every other touch is left to the person.
## "first" plays exactly the person's part instead (a stand-in, for the tests),
## and "" plays everything. Who plays which is decided when a finger goes down
## and kept until it lifts. `index_offset` moves its touch indexes clear of
## the person's.
var share := ""
var person_at := Callable()
var index_offset := 0
## Where this player last touched or held (the tests' stand-in person).
var last_at := Vector2(-1.0, -1.0)
var _down := {}        # the autoplay's finger index -> pad position, held now (all of them)
var _role := {}        # the autoplay's finger index -> "second" or "first"

## How it plays the games a person plays ahead in, or at a speed (issue
## #942, data/cpu_play.json).
static var _play_data := {}
var _foresees := false
var _speeds := false
var _reaches := false
var _reach_at := {}   # finger index -> where its finger is (reach games)

var _rng := RandomNumberGenerator.new()
var _clock := 0.0
var _queue: Array = []        # [when to do it, the autoplay's input]
var _pressed_at: Array = []   # [when, where] of recent presses, so a late tap isn't doubled
var _slip_left := 0.0
var _phase := Vector2.ZERO


func _init(p_mode: FightMode, p_skill := 10.0, seed := 0) -> void:
	mode = p_mode
	mode.by_cpu = true   # no Timing offset for the CPU (#941); the mouse helper turns it back off
	skill = clampf(p_skill, 0.0, 10.0)
	_rng.seed = seed
	_phase = Vector2(_rng.randf_range(0.0, TAU), _rng.randf_range(0.0, TAU))
	if mode != null:
		_foresees = (play_data().get("foresee", []) as Array).has(mode.id)
		_speeds = (play_data().get("speed", []) as Array).has(mode.id)
		_reaches = (play_data().get("reach", []) as Array).has(mode.id)


static func play_data() -> Dictionary:
	if _play_data.is_empty():
		var f := FileAccess.open("res://data/cpu_play.json", FileAccess.READ)
		if f != null:
			var parsed = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary:
				_play_data = parsed
	return _play_data


## The lag of this move: the full reaction time, or in a game whose moves
## can be seen coming (issue #942) a shorter, uneven one, as a person who
## plays ahead is never quite on time.
func _lag() -> float:
	var r := reaction()
	if not _foresees or r <= 0.0:
		return r
	var lag: Array = play_data().get("lag", [0.3, 0.8])
	return r * _rng.randf_range(float(lag[0]), float(lag[1]))


## In a reach game (issue #942): a finger slides to where the autoplay wants
## it no faster than a hand can, slower the clumsier.
func _reach(index: int, at: Vector2, delta: float) -> Vector2:
	if not _reaches or not _reach_at.has(index):
		_reach_at[index] = at
		return at
	var best := float(play_data().get("reach_speed", 400.0))
	var most := best * (1.0 - float(play_data().get("reach_slow", 0.6)) * clumsiness()) * delta
	var now: Vector2 = (_reach_at[index] as Vector2).move_toward(at, most)
	_reach_at[index] = now
	return now


## In a speed game (issue #942): the autoplay's clock runs a little fast or
## slow, drifting, so the finger cranks, follows or steers at a speed a
## little off (its path stays the autoplay's).
func _speed(delta: float) -> float:
	if not _speeds or clumsiness() <= 0.0:
		return delta
	var drift := sin(_clock * 0.8 + _phase.x) * float(play_data().get("speed_error", 0.45)) * clumsiness()
	return delta * (1.0 + drift)


## How far below the best it plays, 0 (skill 10) to 1 (skill 0).
func clumsiness() -> float:
	return 1.0 - skill / 10.0


func reaction() -> float:
	return SLOWEST * clumsiness()


func wobble() -> float:
	return SHAKIEST * clumsiness()


## One frame: asks the autoplay what a good player would do now and does it
## as this player would. Returns the meter change from its touches.
func play(delta: float) -> float:
	if mode == null or not mode.has_autoplay():
		_clock += delta
		return 0.0
	return play_input(delta, mode.autoplay(_speed(delta)))


## The same, with the autoplay's input for this frame already asked for (two
## players sharing one game must not both ask: an autoplay hands each move
## out once).
func play_input(delta: float, input: Dictionary) -> float:
	_clock += delta
	taps.clear()
	var change := 0.0
	_queue.append([_clock + _lag(), _without_repeats(_assign(input))])
	# A slip: let go of everything for a moment.
	if _slip_left > 0.0:
		_slip_left -= delta
	elif _rng.randf() < SLIPPIEST * clumsiness() * delta:
		_slip_left = SLIP_TIME
		for index in fingers.keys():
			change += mode.touch(index, fingers[index], false)
		fingers.clear()
	var latest: Variant = null
	while not _queue.is_empty() and float(_queue[0][0]) <= _clock:
		var item: Dictionary = _queue.pop_front()[1]
		if _slip_left > 0.0:
			continue
		for t in item.get("touches", []):
			if not _mine(str(t[3]) if t.size() > 3 else ""):
				continue
			var index := int(t[0]) + index_offset
			var at := _off(t[1], index)
			change += mode.touch(index, at, t[2])
			taps.append([index, at, t[2]])
			last_at = at
			if t[2]:
				fingers[index] = at
			else:
				fingers.erase(index)
		if item.has("fingers"):
			latest = item
	if latest != null:
		var held := {}
		var roles: Dictionary = latest.get("roles", {})
		for index in latest.fingers:
			if _mine(str(roles.get(index, ""))):
				held[int(index) + index_offset] = _off(_reach(int(index) + index_offset, latest.fingers[index], delta), int(index) + index_offset)
				last_at = held[int(index) + index_offset]
		for index in _reach_at.keys():
			if not held.has(index):
				_reach_at.erase(index)
		fingers = held
	return change


func _mine(role: String) -> bool:
	return share == "" or role == share


## Marks who plays each of the autoplay's fingers ("first" or "second"),
## from what it holds down: a finger that goes down while another is down is
## a second finger, and of two going down together the one farther from the
## person is. Every touch carries its finger's role, so a late press or lift
## still goes to the right player.
func _assign(input: Dictionary) -> Dictionary:
	if share == "":
		return input
	var out := input.duplicate()
	var presses := []
	var touches := []
	for t in input.get("touches", []):
		if t[2]:
			presses.append(t)
		else:
			touches.append([t[0], t[1], t[2], str(_role.get(int(t[0]), "first"))])
			_down.erase(int(t[0]))
	var held: Dictionary = input.get("fingers", {})
	if input.has("fingers"):
		for index in _down.keys():
			if not held.has(index) and not presses.any(func(p): return int(p[0]) == index):
				_down.erase(index)
		for index in held:
			if not _down.has(int(index)):
				presses.append([int(index), held[index], true, "held"])
	var person: Vector2 = person_at.call() if person_at.is_valid() else Vector2(-1000.0, -1000.0)
	presses.sort_custom(func(a, b): return (a[1] as Vector2).distance_to(person) < (b[1] as Vector2).distance_to(person))
	for p in presses:
		var index := int(p[0])
		var others := _down.keys().filter(func(i): return i != index)
		var second_down := others.any(func(i): return _role.get(i, "") == "second")
		_role[index] = "second" if not others.is_empty() and not second_down else "first"
		_down[index] = p[1]
		if p.size() < 4:
			touches.append([p[0], p[1], true, _role[index]])
	out.touches = touches
	if input.has("fingers"):
		var roles := {}
		for index in held:
			roles[index] = _role.get(int(index), "first")
		out["roles"] = roles
	return out


## A late player gets told about the same tap again while it's still on the
## way: drop presses near one already made in the last moment.
func _without_repeats(input: Dictionary) -> Dictionary:
	if reaction() <= 0.0 or not input.has("touches"):
		return input
	var window := reaction() + 0.15
	_pressed_at = _pressed_at.filter(func(p): return _clock - float(p[0]) <= window)
	var kept := []
	var dropped := {}
	for t in input.touches:
		var at: Vector2 = t[1]
		if t[2]:
			var seen := false
			for p in _pressed_at:
				seen = seen or (p[1] as Vector2).distance_to(at) < 4.0
			if seen:
				dropped[t[0]] = true
				continue
			_pressed_at.append([_clock, at])
		elif dropped.has(t[0]):
			continue
		kept.append(t)
	var out := input.duplicate()
	out.touches = kept
	return out


## Where a finger actually lands: a little off, drifting slowly.
func _off(at: Vector2, index: int) -> Vector2:
	var w := wobble()
	if w <= 0.0:
		return at
	var k := float(index) * 1.7
	return at + Vector2(sin(_clock * 1.9 + _phase.x + k), cos(_clock * 1.4 + _phase.y + k)) * w
