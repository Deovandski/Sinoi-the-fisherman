class_name Explain
extends Node
## Hold to explain (issue #247): press and hold on something for a moment
## and a dialog says what it is, in plain words. A quick tap still does
## what it always did; a hold never does it.
##
##   Explain.attach(button, tr("Inn"), tr("Sleep here to end the day."))
##   Explain.attach(card, func() -> Dictionary:     # worked out when held
##       return {"title": tr("Energy"), "text": ..., "icon": tex})
##
## The dictionary is what ExplainDialog shows: "title", "text", and
## optionally "icon", "rows" and "price" (see explain_dialog.gd).
## The watcher is a child of the control, so it goes when the control does.

const HOLD := 0.45      # seconds
const SLOP := 6.0       # a finger that moves further is scrolling or dragging

var _target: Control
var _what: Callable
var _left := -1.0
var _at := Vector2.ZERO
var _fired := false


## Makes `target` explain itself when held. `title` is a String (with
## `text` and `icon`) or a Callable returning the dialog's dictionary.
static func attach(target: Control, title: Variant, text := "", icon: Texture2D = null) -> Explain:
	var e := Explain.new()
	if title is Callable:
		e._what = title
	else:
		e._what = func() -> Dictionary: return {"title": str(title), "text": text, "icon": icon}
	e._target = target
	target.add_child(e)
	target.gui_input.connect(e._on_input)
	if target.mouse_filter == Control.MOUSE_FILTER_IGNORE:
		target.mouse_filter = Control.MOUSE_FILTER_PASS
	return e


func _on_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_left = HOLD
			_at = event.position
			_fired = false
		else:
			_left = -1.0
			if _fired:
				# The hold opened the dialog: the release must not press the thing too.
				_fired = false
				_target.accept_event()
	elif event is InputEventMouseMotion and _left >= 0.0 and event.position.distance_to(_at) > SLOP:
		_left = -1.0


func _process(delta: float) -> void:
	if _left < 0.0:
		return
	_left -= delta
	if _left <= 0.0:
		_left = -1.0
		fire()


## Opens the explainer now (a hold calls it; tests can too).
func fire() -> ExplainDialog:
	_fired = true
	if _target is BaseButton:
		# Disabling a button drops the press it's holding, so letting go
		# doesn't press it.
		var was: bool = _target.disabled
		_target.disabled = true
		_target.disabled = was
	Input.vibrate_handheld(25)
	return ExplainDialog.show_for(_target, _what.call())
