class_name BiteWatch
extends Control
## Watch the float (issue #674; Deovandski, 2026-12-12: "a bobber on the
## water appears, and if a fish bits the user has to press A, click or touch
## the bobber to start fishing. Give the user 4 seconds to take action or the
## fish slips away"). It fills the fight box while Sinoi waits for a bite:
##
## - waiting: his float (the skin he has on, Styles) bobs on the water, and now
##   and then dips on a nibble with no prompt. A tap on a nibble is what the
##   Hooking skill works on (`nibble_tapped`).
## - a bite: the float goes under with a splash, "Bite!", and a ring around it
##   drains over the window. A, a click or a touch on the float hooks it
##   (`hooked`, with how long it took); when the ring runs out, `missed`.
## - slipped: "It slipped away" for a moment, the rings spreading.
##
## The trip screen drives the clock (tick()), so the window waits while a
## panel is open, and puts it in the fight box's view (FightStage.box_view())
## so the box's look (LCD, glow) draws it too. It draws in the box's colours.
## Hold to play hooks it by itself.
##
## After Read the Water the float starts where he cast it and comes closer
## until it fills the middle of the box (start_wait(from), #1068), so the two
## read as one thing: pick a spot, cast there, watch the float.
##
## The helpers (issue #882; Deovandski: "if the "catch a fish" init quest is
## active, then on the bobber minigame put up a red X above the bobber when it
## moves but the player isn't supposed to click", and "instead of the "bite"
## and a big circle above the bobber, have it be green and just a checkmark
## that spins down with time"): with `helpers` on, a red X over the float on a
## nibble, and on a bite a green checkmark over it in a ring that spins down
## with the time left. They show while the first step "Catch a fish" is open,
## then only after `help_after_misses` bites in a row slipped away, until the
## next fish is hooked (helps(); "Once the user catches a fish, those helper
## intros no longer show (unless the user fails 3 times in a row) then we show
## again until the hook a fish"). Without them a bite is the float going under,
## its splash and its sound.
##
##   var watch := BiteWatch.new()
##   stage.box_view().add_child(watch)
##   watch.helpers = BiteWatch.helps(save)
##   watch.start_wait()
##   watch.hooked.connect(func(seconds): ...)
##   watch.bite(4.0)        # when the wait runs out
##   watch.tick(step)       # every frame, with the trip's clock

signal nibble_tapped
signal hooked(seconds: float)
signal missed

enum State { IDLE, WAIT, BITE, SLIPPED }

const WATER := Color("16324a")       # FightStage.BOX_WATER
const RIPPLE := Color("3d6680")
const LIGHT := Color("8fd3ff")
const GOLD := Color("ffd166")        # FightMode.GOLD
const WHITE := Color("eef6fa")       # FightMode.WHITE
const RED := Color("ef476f")         # FightMode.RED
const GREEN := Color("06d6a0")       # FightMode.GREEN
const SCALE := 6.0                   # the float, drawn this many times its size
const DIP_TIME := 0.45               # a nibble's dip
const SLIP_TIME := 1.3
const CLOSER_TIME := 0.6             # from where he cast it to the middle (#1068)

var state := State.IDLE
## The red X on nibbles and the green check on a bite (see above).
var helpers := false
var window := 4.0
var _from := Vector2(0.5, 0.5)   # where he cast the float (0..1 in the box)
var _closer := 0.0        # seconds left of its coming closer
var _left := 0.0          # seconds of the bite window left
var _taken := 0.0         # seconds since the bite
var _time := 0.0          # for the bobbing
var _dip := 0.0           # seconds of the current nibble's dip left
var _nibble_used := false
var _next_nibble := 0.0
var _slip_left := 0.0
var _auto := -1.0         # Hold to play: seconds until it hooks by itself
var _note := ""
var _note_color := WHITE
var _note_left := 0.0
var _rng := RandomNumberGenerator.new()
var _float: Sheet


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	use_parent_material = true   # the box's look draws it too
	visible = false
	_rng.randomize()             # the dips are only for show


## The tailor's float (#632), again when the Wardrobe changes it.
func restyle() -> void:
	_float = Sheet.open("res://assets/placeholder/" + str(Styles.skin("bobber").get("art", "fx/bobber")))
	queue_redraw()


func _ready() -> void:
	add_to_group(Styles.WEARS)
	restyle()


## Do the helpers show (see above)? While the first step "Catch a fish" is
## open, or once `help_after_misses` bites in a row slipped away.
static func helps(save: Dictionary) -> bool:
	if IntroQuests.open(save, "catch"):
		return true
	var after := int(TimeKeeper.rules().get("bite_watch", {}).get("help_after_misses", 3))
	return int(save.get("play", {}).get("bite_misses", 0)) >= after


## A bite slipped away: one more in a row.
static func count_miss(save: Dictionary) -> void:
	if save.has("play"):
		save.play.bite_misses = int(save.play.get("bite_misses", 0)) + 1


## A fish is hooked: the row of misses is over, and the helpers go.
static func count_hook(save: Dictionary) -> void:
	if save.has("play"):
		save.play.bite_misses = 0


## Waiting for a bite: the float bobs; nibbles now and then. `from` (0..1 in
## the box) is where he cast it, after Read the Water: it comes closer from
## there (at once with Reduce flashing and motion).
func start_wait(from := Vector2.INF) -> void:
	state = State.WAIT
	_closer = 0.0
	if from != Vector2.INF and not AccessSettings.calm:
		_from = from
		_closer = CLOSER_TIME
	_dip = 0.0
	_next_nibble = _rng.randf_range(1.2, 2.8)
	visible = true
	queue_redraw()


## Something bites: `seconds` to hook it.
func bite(seconds: float) -> void:
	state = State.BITE
	_closer = 0.0
	window = maxf(seconds, 0.5)
	_left = window
	_taken = 0.0
	var pad := _pad()
	_auto = float(TimeKeeper.rules().get("bite_watch", {}).get("auto_hook", 0.6)) if pad != null and bool(pad.get("hold_to_play")) else -1.0
	visible = true
	queue_redraw()


## The fish got away: the rings spread for a moment, then it's quiet.
func slip() -> void:
	state = State.SLIPPED
	_slip_left = SLIP_TIME
	visible = true
	queue_redraw()


## A word over the float for a moment (what a tap on a nibble did).
func note(text: String, color: Color) -> void:
	_note = text
	_note_color = color
	_note_left = 0.9
	queue_redraw()


func stop() -> void:
	state = State.IDLE
	visible = false


func is_biting() -> bool:
	return state == State.BITE


## Moves the watch on by `step` seconds of the trip's clock.
func tick(step: float) -> void:
	if state == State.IDLE:
		return
	_time += step
	_note_left = maxf(_note_left - step, 0.0)
	_closer = maxf(_closer - step, 0.0)
	match state:
		State.WAIT:
			if _dip > 0.0:
				_dip -= step
			else:
				_next_nibble -= step
				if _next_nibble <= 0.0:
					_dip = DIP_TIME
					_nibble_used = false
					_next_nibble = _rng.randf_range(1.6, 3.4)
		State.BITE:
			_taken += step
			_left -= step
			if _auto >= 0.0 and _taken >= _auto:
				_hook()
				return
			if _left <= 0.0:
				state = State.IDLE
				missed.emit()
				return
		State.SLIPPED:
			_slip_left -= step
			if _slip_left <= 0.0:
				state = State.IDLE
	if is_visible_in_tree():
		queue_redraw()


## The PadInput autoload (looked up, so the watch also works in a test).
func _pad() -> Node:
	return get_node_or_null("/root/PadInput") if is_inside_tree() else null


## How near the float has come, 0 (where he cast it) to 1 (the middle).
func _near() -> float:
	return smoothstep(0.0, 1.0, 1.0 - _closer / CLOSER_TIME)


## Where the float sits in the box.
func float_spot() -> Vector2:
	return (_from * size).lerp(size / 2.0, _near()).round()


## How near the float a touch has to be (a third of the box: easy for a finger).
func reach() -> float:
	return minf(size.x, size.y) / 3.0


## A touch or a click on the float (`at` in this control's coordinates).
func press(at: Vector2) -> bool:
	if at.distance_to(float_spot()) > reach():
		return false
	return _press()


func _press() -> bool:
	if state == State.BITE:
		_hook()
		return true
	if state == State.WAIT and _dip > 0.0 and not _nibble_used:
		_nibble_used = true
		nibble_tapped.emit()
		return true
	return false


func _hook() -> void:
	state = State.IDLE
	hooked.emit(_taken)


func _gui_input(event: InputEvent) -> void:
	var down: bool = (event is InputEventScreenTouch and event.pressed) or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT)
	if down and press(event.position):
		accept_event()


## A on a controller (or Enter, Space): the float. A bite takes A even when a
## button of the screen has the focus (a nudge of the stick gives it one, and A
## then left the trip instead of hooking); a nibble leaves A to that button.
func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or state == State.IDLE or state == State.SLIPPED:
		return
	if not event.is_action_pressed("ui_accept") or event.is_echo():
		return
	if TopPanel.covers(self) or (state == State.WAIT and get_viewport().gui_get_focus_owner() != null):
		return
	if _press():
		get_viewport().set_input_as_handled()


func _draw() -> void:
	if state == State.IDLE:
		return
	draw_rect(Rect2(Vector2.ZERO, size), WATER)
	var c := float_spot()
	# The water's slow lines.
	for i in 4:
		var y := roundf(size.y * (0.2 + 0.2 * i) + sin(_time * 0.8 + i) * 2.0)
		var x := fposmod(_time * (6.0 + i * 2.0) + i * 37.0, size.x + 40.0) - 40.0
		draw_line(Vector2(x, y), Vector2(x + 24.0 + i * 4.0, y), RIPPLE, 1.0)
	var scale_now := lerpf(WaterRead.FLOAT_SCALE, SCALE, _near())
	var fs := (_float.size if _float != null else Vector2(8, 8)) * scale_now
	var bob := roundf(sin(_time * 3.0)) if state == State.WAIT and _dip <= 0.0 else 0.0
	var sunk := 0.0
	if state == State.WAIT and _dip > 0.0:
		sunk = 3.0
	elif state == State.BITE:
		sunk = fs.y * 0.3
	# Rings on the water around it.
	var ring_r := fs.x * 0.7
	draw_arc(c + Vector2(0, fs.y * 0.25), ring_r, 0.0, TAU, 24, RIPPLE, 1.0)
	if state == State.WAIT and _dip > 0.0:
		var k := 1.0 - _dip / DIP_TIME
		draw_arc(c + Vector2(0, fs.y * 0.25), ring_r + 4.0 + k * 10.0, 0.0, TAU, 24, LIGHT, 1.0)
	if state == State.SLIPPED:
		var k := 1.0 - _slip_left / SLIP_TIME
		for i in 2:
			draw_arc(c + Vector2(0, fs.y * 0.25), ring_r + 6.0 + (k + i * 0.4) * 24.0, 0.0, TAU, 32, RIPPLE, 1.0)
	# The float, the part under the water cut off.
	var top := c - Vector2(fs.x / 2.0, fs.y / 2.0) + Vector2(0, bob + sunk)
	var water_y := c.y + fs.y * 0.25
	if _float != null and _float.texture != null:
		var frame := _float.frame_at("dip" if (state == State.BITE or _dip > 0.0) else "bob", _time)
		var src: Rect2 = _float.frames[frame]
		var show_h := clampf(water_y - top.y, 0.0, fs.y)
		if show_h > 0.0:
			draw_texture_rect_region(_float.texture, Rect2(top.round(), Vector2(fs.x, show_h)), Rect2(src.position, Vector2(src.size.x, show_h / scale_now)))
	var font := ThemeDB.fallback_font
	if state == State.WAIT and _note_left > 0.0:
		_word(font, _note, Vector2(c.x, c.y - reach() * 0.8 - 6.0), 9, _note_color)
	elif state == State.WAIT and _dip > 0.0 and helpers:
		_cross(Vector2(c.x, top.y - 9.0))   # it moved, but don't tap: a nibble
	match state:
		State.BITE:
			# A splash.
			if _taken < 0.5:
				for s in [-1.0, 1.0]:
					draw_line(c + Vector2(s * fs.x * 0.4, 0), c + Vector2(s * fs.x * 0.7, -fs.y * 0.5), WHITE, 2.0)
			if not helpers:
				return
			# Tap it now: a green check over the float, in a ring that spins
			# down with the time left (#882).
			var spot := Vector2(c.x, top.y - 11.0)
			_check_mark(spot, clampf(_left / window, 0.0, 1.0))
			var pad := _pad()
			if pad != null and pad.uses_buttons():
				var glyph := ButtonGlyph.for_action("ui_accept", "", ButtonGlyph.box_style())
				if glyph != null:
					var gs := glyph.get_size()
					draw_texture(glyph, Vector2(spot.x + 10.0, spot.y - gs.y / 2.0).round())
		State.SLIPPED:
			_word(font, tr("It slipped away"), Vector2(c.x, c.y - reach() * 0.8 - 6.0), 9, RED)


## A red X centred on `at`: the float moved, but this isn't the bite.
func _cross(at: Vector2) -> void:
	var r := 5.0
	for d in [Vector2(r, r), Vector2(r, -r)]:
		draw_line(at - d, at + d, Color("181425"), 4.0)
		draw_line(at - d, at + d, RED, 2.0)


## A green check centred on `at`, in a ring that's `share` full: it runs
## round the other way as the window drains.
func _check_mark(at: Vector2, share: float) -> void:
	var r := 8.0
	draw_arc(at, r, 0.0, TAU, 32, Color("181425"), 4.0)
	draw_arc(at, r, -PI / 2.0, -PI / 2.0 + TAU * share, 32, GREEN, 2.0)
	var pts := PackedVector2Array([at + Vector2(-4, 0), at + Vector2(-1, 3), at + Vector2(4, -3)])
	draw_polyline(pts, Color("181425"), 4.0)
	draw_polyline(pts, GREEN, 2.0)


## Words centred on `at` (their baseline), shrunk to fit the box.
func _word(font: Font, text: String, at: Vector2, font_size: int, color: Color) -> void:
	var fs := font_size
	while fs > 6 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > size.x - 6.0:
		fs -= 1
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var x := clampf(at.x - w / 2.0, 3.0, maxf(3.0, size.x - w - 3.0))
	draw_string_outline(font, Vector2(roundf(x), roundf(at.y)), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 3, Color("181425"))
	draw_string(font, Vector2(roundf(x), roundf(at.y)), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, color)
