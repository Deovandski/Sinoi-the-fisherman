class_name SpinReader
extends RefCounted
## How fast a hand turns something round and round (the new fishing fight's
## reel; white paper chapter 18): a thumb drawing circles, of any size and
## anywhere, or a stick pushed round its edge.
##
## For a thumb only the way it's heading counts, never where it is: going once
## round turns its heading once round, so there's no middle to find and nothing
## to look at. (Scrolling in circles works the same way: Moscovich and Hughes,
## "Navigating documents with the virtual scroll ring", UIST 2004.)
##
##   spin.down(at)               # a thumb goes down
##   spin.move(at, now, 1.6)     # each frame, in any unit, with the least move that counts
##   spin.lean(stick, now)       # or a stick
##   spin.rate(now)              # turns a second, clockwise +

## The stretch of time a rate is taken over, in seconds.
const WINDOW := 0.26
## A sharper corner than this, in radians, is a new stroke rather than a circle.
const CORNER := 1.8

var _last := Vector2.INF
var _heading := INF
var _angle := INF
var _log: Array[Vector2] = []   # (when, radians turned)


func clear() -> void:
	_last = Vector2.INF
	_heading = INF
	_angle = INF
	_log.clear()


func down(at: Vector2) -> void:
	clear()
	_last = at


func move(at: Vector2, now: float, least: float) -> void:
	if _last == Vector2.INF:
		down(at)
		return
	var way := at - _last
	if way.length() < least:
		return
	if _heading != INF:
		var turned := angle_difference(_heading, way.angle())
		if absf(turned) < CORNER:
			_log.append(Vector2(now, turned))
	_heading = way.angle()
	_last = at


## A stick pushed out to its edge; back near the middle it lets go.
func lean(stick: Vector2, now: float) -> void:
	if stick == Vector2.ZERO:
		clear()
		return
	if _angle != INF:
		_log.append(Vector2(now, angle_difference(_angle, stick.angle())))
	_angle = stick.angle()


func rate(now: float) -> float:
	while not _log.is_empty() and now - _log[0].x > WINDOW:
		_log.pop_front()
	var sum := 0.0
	for l in _log:
		sum += l.y
	return sum / TAU / WINDOW
