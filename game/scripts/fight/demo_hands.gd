class_name DemoHands
extends RefCounted
## The hands of Dev Mode's Demo (issue #1064): what the CPU player's fingers
## do, frame by frame, as LessonHands draws them. The Demo runs at full speed,
## where a tap lasts a frame or two, so a press stays on show for LINGER.
##
##   hands.tick(delta, cpu)    # after cpu.play()
##   LessonHands.draw(canvas, mode, LessonHands.set_out(mode, hands.hands(mode.center()), dev), ...)

const LINGER := 0.25    # a press shows at least this long (seconds)
const LIFTED := 0.3     # the finger's way up
const RESTS := 0.6      # a finger that has nothing to do leaves after this

var _hands := {}        # the CPU's finger index -> what it's doing


func tick(delta: float, cpu: CpuPlayer) -> void:
	for h in _hands.values():
		h.age += delta
		if not h.held:
			h.up += delta
	for t in cpu.taps:
		if t[2]:
			_press(int(t[0]), t[1])
		elif _hands.has(int(t[0])):
			_hands[int(t[0])].at = t[1]
			_hands[int(t[0])].held = false
	for index in _hands:
		if _hands[index].held and not cpu.fingers.has(index):
			_hands[index].held = false
	for index in cpu.fingers:
		var at: Vector2 = cpu.fingers[index]
		if not _hands.has(index) or not _hands[index].held:
			_press(index, at)
			continue
		var h: Dictionary = _hands[index]
		if h.age >= LINGER or h.at.distance_to(at) > 0.1:
			h.tilt = Lesson.tilt((at - h.at) / maxf(delta, 0.001), cpu.mode.side)
		h.at = at
	for index in _hands.keys():
		var h: Dictionary = _hands[index]
		if not h.held and h.age > LINGER:
			h.tilt = Vector2.ZERO
			if h.up > RESTS:
				_hands.erase(index)


## A finger goes down: a controller's stick has just gone there.
func _press(index: int, at: Vector2) -> void:
	var from: Vector2 = _hands[index].at if _hands.has(index) else at
	_hands[index] = {"at": at, "start": at, "age": 0.0, "up": 0.0, "held": true, "tilt": (at - from).normalized() if from.distance_to(at) > 8.0 else Vector2.ZERO}


## As Lesson.hands() gives them. Before the first press, a hand at `rest`, so
## a controller's buttons and the mouse show from the start.
func hands(rest: Vector2) -> Array:
	var out := []
	if _hands.is_empty():
		return [{"at": rest, "down": false, "tilt": Vector2.ZERO, "age": -1.0, "lifted": false, "start": rest, "goal": rest, "who": 0, "helper": false}]
	var order := _hands.keys()
	order.sort()
	for index in order:
		var h: Dictionary = _hands[index]
		var down: bool = h.held or h.age < LINGER
		out.append({"at": h.at, "down": down, "tilt": h.tilt, "age": h.age, "lifted": not down and h.up < LIFTED, "start": h.start, "goal": h.at, "who": out.size(), "helper": false})
	return out.slice(0, 2)
