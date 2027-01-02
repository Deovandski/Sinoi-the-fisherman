class_name PointerGuess
extends RefCounted
## Mouse or trackpad? (Deovandski, 2027-01-02: "Can we add an HID
## identification so that we push the user to use W/S for the scroll"; white
## paper chapter 18, "The reel".) No browser says, and neither does Godot: to
## both, a trackpad is a mouse. So it's a guess, from how the scrolling starts:
## a wheel comes in whole notches, two fingers on a trackpad begin with a few
## pixels. Settings › Controls overrules it.
##
##   var found := guess.hear(event, now, on_the_web)   # "mouse", "trackpad" or ""
##   PointerGuess.notches(event, on_the_web)           # how far it scrolled, down +

## Seconds without scrolling before the next event starts a new scroll.
const PAUSE := 0.25
## Godot's wheel factor in a browser: 0.03 a pixel, and a notch is about 100
## pixels (Chrome, Edge, Safari) or 3 lines at 0.3 (Firefox).
const WEB_NOTCH := 3.0
const WEB_LINES := 0.9

var _last := -9.0
var _found := ""
var _doubt := 0    # scrolls in a row that said otherwise


## The pointer, as far as it's known after this event.
func hear(event: InputEvent, now: float, web: bool) -> String:
	var said := ""
	if event is InputEventPanGesture:
		said = "trackpad"
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT]:
		said = "mouse" if absf(_size(event, web)) >= 0.6 else "trackpad"
	else:
		return _found
	var starts := now - _last > PAUSE
	_last = now
	if not starts:
		return _found   # a quick swipe's later events are as big as a notch
	if said == _found:
		_doubt = 0
	elif _found == "" or _doubt > 0:
		_found = said
		_doubt = 0
	else:
		_doubt += 1
	return _found


static func _size(event: InputEventMouseButton, web: bool) -> float:
	if event.factor <= 0.0:
		return 1.0
	if not web:
		return event.factor
	return 1.0 if is_equal_approx(event.factor, WEB_LINES) else event.factor / WEB_NOTCH


## How many notches of a wheel the event is worth, down +; 0 for anything else.
static func notches(event: InputEvent, web: bool) -> float:
	if event is InputEventPanGesture:
		return clampf((event as InputEventPanGesture).delta.y, -3.0, 3.0)
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		return minf(_size(event, web), 3.0) * (1.0 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1.0)
	return 0.0
