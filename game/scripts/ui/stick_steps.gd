class_name StickSteps
extends RefCounted
## A stick that moves one step a push (issue #1061; Deovandski picked "One stop
## per push, slow repeat if held"): the world map's left stick, from place to
## place. A stick reports every small movement, so the map can't take each one
## as a press: a push counts once, when it's far enough out, and the next one
## only after the stick came back towards the middle, or went the other way.
## Held, it waits a moment, then goes on slowly, wherever it points by then.

## How far out a push counts, and how far back it has to come before the next:
## apart, so a stick trembling at the edge of one isn't many pushes.
const PUSH := 0.6
const REST := 0.35
const REPEAT_AFTER := 0.5
const REPEAT_EVERY := 0.33

var _way := Vector2.ZERO   # where the last step went; ZERO once the stick rested
var _left := 0.0
var _ready := false        # it rested since whoever reads it started listening


## Where the left stick points, the furthest out of the controllers: those
## connected, and `heard` (the ones a control had an event from).
static func read(heard: Array[int] = []) -> Vector2:
	var out := Vector2.ZERO
	for device in Input.get_connected_joypads() + heard:
		var s := Vector2(Input.get_joy_axis(device, JOY_AXIS_LEFT_X), Input.get_joy_axis(device, JOY_AXIS_LEFT_Y))
		if s.length() > out.length():
			out = s
	return out


## The step to take now, as a unit vector, or ZERO. `at` is the stick, -1..1
## each way; call it every frame.
func step(at: Vector2, delta: float) -> Vector2:
	if at.length() < REST:
		_way = Vector2.ZERO
		_ready = true
		return Vector2.ZERO
	if not _ready or at.length() < PUSH:
		return Vector2.ZERO
	var dir := at.normalized()
	if _way == Vector2.ZERO or _way.dot(dir) < 0.0:
		_left = REPEAT_AFTER   # a new push, or flicked over to the other side
	else:
		_left -= delta
		if _left > 0.0:
			return Vector2.ZERO
		_left = REPEAT_EVERY
	_way = dir
	return dir


## Not listening (a panel is open, another tab): a stick still held when it
## listens again has to rest first.
func rest() -> void:
	_way = Vector2.ZERO
	_ready = false
