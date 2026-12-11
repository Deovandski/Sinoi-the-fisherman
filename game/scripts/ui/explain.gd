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
##
## Controllers and the keyboard (issue #538): Y (or I) on the focused control,
## or on anything inside one that explains itself, opens the same dialog; the
## legend says "Y What's this?" there. A control that explains itself can take
## a controller's focus (A then taps it, as a tap would).

const HOLD := 0.45      # seconds
const SLOP := 6.0       # a finger that moves further is scrolling or dragging
const META := "explainer"   # on the control: its Explain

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
	target.set_meta(META, e)
	if not (target is BaseButton) and not (target is Range):
		target.set_meta("pad_focus", true)
		var pad := target.get_node_or_null("/root/PadInput") if target.is_inside_tree() else null
		if pad != null and pad.uses_buttons():
			pad._set_focusable(target, true)   # already on screen: PadInput saw it before it explained itself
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


## The Explain for `control`: its own, or the nearest one around it (a
## button inside a card that explains itself).
static func of(control: Node) -> Explain:
	var n := control
	while n != null:
		if n.has_meta(META) and is_instance_valid(n.get_meta(META)):
			return n.get_meta(META)
		n = n.get_parent()
	return null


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
