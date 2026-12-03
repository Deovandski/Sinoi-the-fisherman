class_name Swipe
extends RefCounted
## Reads swipes for the fight-box modes (issue #168): feed it every touch
## and the fingers each frame; it reports one direction per swipe, as soon
## as the finger has travelled far enough (so a swipe counts mid-move, like
## Subway Surfers), or on release for a shorter flick.
##
##   var swipe := Swipe.new()
##   swipe.touch(index, at, pressed)           # from FightMode.touch()
##   for dir in swipe.step(time, fingers): ... # Vector2i.LEFT / RIGHT / UP / DOWN
##   swipe.taps                                 # touches that ended without a swipe

## How far a finger has to travel to count as a swipe (pad pixels).
var distance := 12.0
## A slower move than this isn't a swipe (seconds to cover `distance`).
var max_time := 0.45

var taps: Array[Vector2] = []
var _starts := {}   # index -> [start position, start time, fired]
var _time := 0.0
var _released: Array = []   # directions from releases since the last step


func touch(index: int, at: Vector2, pressed: bool) -> void:
	if pressed:
		_starts[index] = [at, _time, false]
		return
	if not _starts.has(index):
		return
	var s: Array = _starts[index]
	_starts.erase(index)
	if bool(s[2]):
		return
	var moved: Vector2 = at - s[0]
	if moved.length() >= distance * 0.6 and _time - float(s[1]) <= max_time:
		_released.append(direction(moved))
	else:
		taps.append(at)


## Per frame: the swipes that happened. Taps since the last frame are in `taps`
## (cleared by the caller).
func step(time: float, fingers: Dictionary) -> Array[Vector2i]:
	_time = time
	var out: Array[Vector2i] = []
	for d in _released:
		out.append(d)
	_released.clear()
	for index in fingers:
		if not _starts.has(index):
			_starts[index] = [fingers[index], _time, false]
			continue
		var s: Array = _starts[index]
		if bool(s[2]):
			continue
		var moved: Vector2 = fingers[index] - s[0]
		if moved.length() >= distance:
			if _time - float(s[1]) <= max_time:
				out.append(direction(moved))
			s[2] = true
	return out


static func direction(moved: Vector2) -> Vector2i:
	if absf(moved.x) >= absf(moved.y):
		return Vector2i.RIGHT if moved.x > 0.0 else Vector2i.LEFT
	return Vector2i.DOWN if moved.y > 0.0 else Vector2i.UP
