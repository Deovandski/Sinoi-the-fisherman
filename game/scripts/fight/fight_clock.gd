class_name FightClock
extends RefCounted
## The fight's own clock (issue #449), one for every fish game and land game.
## Each frame it turns the frame's real seconds into the seconds the game moves
## by: the same, unless the frame froze. A frozen frame (a shader compiling, the
## phone busy for a moment) moves the game by at most twice the phone's normal
## frame, so notes and fish slow through the freeze instead of jumping ahead.
##
## The normal frame is the median of the last frames, so one freeze doesn't
## change it, and a phone that runs at 30 FPS all the time isn't slowed: its
## cap grows with it. The cap never drops below two 60 FPS frames (a 120 Hz
## phone's small slips pass untouched) and never rises above 0.1 s.
##
## Only the fight's own clock is capped. Timers in real seconds (the section
## timer, the session's times) keep the real delta, so a freeze never gives
## extra time.
##
##   var clock := FightClock.new()
##   func _process(delta):
##       var game_delta := clock.step(delta)     # every frame, playing or not
##       mode.step(game_delta * speed, fingers)

## Frames the normal frame is taken from (about half a second at 60 FPS).
const HISTORY := 31
## The cap never goes below this: two frames at 60 FPS.
const FLOOR := 1.0 / 30.0
## A frame never moves the game more than this.
const CEILING := 0.1
## What the clock assumes before it has seen any frames.
const START := 1.0 / 60.0

var _recent := PackedFloat32Array()
var _next := 0


func _init() -> void:
	_recent.resize(HISTORY)
	_recent.fill(START)


## The seconds the game moves by for a frame of `delta` real seconds.
## Call it once per frame, so it keeps learning the phone's normal frame.
func step(delta: float) -> float:
	var allowed := cap()
	_recent[_next] = delta
	_next = (_next + 1) % HISTORY
	return minf(delta, allowed)


## The most one frame can move the game by right now.
func cap() -> float:
	return clampf(2.0 * normal(), FLOOR, CEILING)


## The phone's normal frame: the median of the last HISTORY frames.
func normal() -> float:
	var sorted := _recent.duplicate()
	sorted.sort()
	return sorted[HISTORY / 2]
