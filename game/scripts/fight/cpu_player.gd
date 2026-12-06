class_name CpuPlayer
extends RefCounted
## The CPU player (issue #333, white paper chapter 14): plays a fight-box
## mode (or a land game, on its engine) with the mode's own autoplay, as
## well as a person of `skill` 0 to 10 would. One player for three jobs:
## the intro card's preview (skill 10), the Debug Demo with its skill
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

var _rng := RandomNumberGenerator.new()
var _clock := 0.0
var _queue: Array = []        # [when to do it, the autoplay's input]
var _pressed_at: Array = []   # [when, where] of recent presses, so a late tap isn't doubled
var _slip_left := 0.0
var _phase := Vector2.ZERO


func _init(p_mode: FightMode, p_skill := 10.0, seed := 0) -> void:
	mode = p_mode
	skill = clampf(p_skill, 0.0, 10.0)
	_rng.seed = seed
	_phase = Vector2(_rng.randf_range(0.0, TAU), _rng.randf_range(0.0, TAU))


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
	_clock += delta
	var change := 0.0
	if mode == null or not mode.has_autoplay():
		return change
	var input: Dictionary = mode.autoplay(delta)
	_queue.append([_clock + reaction(), _without_repeats(input)])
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
			var at := _off(t[1], int(t[0]))
			change += mode.touch(t[0], at, t[2])
			if t[2]:
				fingers[t[0]] = at
			else:
				fingers.erase(t[0])
		if item.has("fingers"):
			latest = item.fingers
	if latest != null:
		var held := {}
		for index in latest:
			held[index] = _off(latest[index], int(index))
		fingers = held
	return change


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
