class_name TimingTestPanel
extends OverlayPanel
## Settings › Accessibility › Timing offset's tap test (issue #941; osu! and
## Project Diva's offset wizard): a beat you hear (a tick) and see (the pad
## lights), and the player taps the pad with it. The middle of how late (or
## early) the taps land is this device's offset, rounded to the setting's
## step. Use it keeps it; Try again starts over.
##
##   TimingTestPanel.show_for(self, func(ms: int) -> void: refresh())
##
## A tap is the pad's press (a finger, a click, or A on a controller), timed
## by the game's own clock when it comes in. Taps more than a third of a beat
## from any beat don't count.

const LEAD := 1.2           # seconds before the first beat
const NEED := 6             # taps on the beat needed for a result
const PAD := Color("1d3a4f")
const LIT := Color("ffd166")

signal measured(ms: int)

var on_use: Callable
var _pad: Button
var _status: Label
var _result: Label
var _buttons: HFlowContainer
var _player: AudioStreamPlayer
var _tick: AudioStream
var _start_us := 0
var _beats: Array = []   # seconds from the start
var _taps: Array = []
var _next := 0
var _running := false
var _ms := 0


static func show_for(from: Node, p_on_use: Callable = Callable()) -> TimingTestPanel:
	var p := TimingTestPanel.new()
	p.on_use = p_on_use
	p.border = Color("ffd166")
	OverlayPanel.open(p, from)
	return p


## The offset `taps` show against `beats` (both in seconds): {"ok", "ms",
## "count"}. Each tap goes to its nearest beat; one further than `reach`
## doesn't count. The middle value (the median) ignores a stray tap.
static func measure(beats: Array, taps: Array, reach := 0.2, need := NEED, step := 10) -> Dictionary:
	var offs: Array = []
	for t in taps:
		var best := INF
		for b in beats:
			if absf(float(t) - float(b)) < absf(best):
				best = float(t) - float(b)
		if absf(best) <= reach:
			offs.append(best)
	if offs.size() < need:
		return {"ok": false, "ms": 0, "count": offs.size()}
	offs.sort()
	var mid := offs.size() / 2
	var median: float = offs[mid] if offs.size() % 2 == 1 else (float(offs[mid - 1]) + float(offs[mid])) / 2.0
	var ms := roundi(median * 1000.0 / step) * step
	return {"ok": true, "ms": AccessSettings.clamp_offset(ms), "count": offs.size()}


## The beat's seconds apart.
static func gap() -> float:
	return 60.0 / float(AccessSettings.offset_rules().get("test_bpm", 100))


func build() -> void:
	super.build()
	box.add_child(label(tr("Timing test"), 9, Color("ffd166"), true))
	box.add_child(label(tr("Tap the pad with every beat you hear and see. The game learns how late your taps arrive on this device."), 7, Color("c9dbe4"), true))
	_pad = Button.new()
	_pad.custom_minimum_size = Vector2(0, 56)
	_pad.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS   # a tap counts as it lands
	_pad.focus_mode = Control.FOCUS_ALL
	_pad.add_theme_font_size_override("font_size", 9)
	_pad.text = tr("Tap!")
	_pad.pressed.connect(_on_tap)
	box.add_child(_pad)
	_light(false)
	_status = label("", 7, Color("9fc3d6"), true)
	box.add_child(_status)
	_result = label("", 8, Color("eef6fa"), true)
	box.add_child(_result)
	_buttons = UiParts.flow_row()
	box.add_child(_buttons)
	_player = AudioStreamPlayer.new()
	add_child(_player)
	_tick = Blip.build_all().get("tick")
	start()


## Starts (or starts over) the beat.
func start() -> void:
	_beats.clear()
	_taps.clear()
	var count := int(AccessSettings.offset_rules().get("test_beats", 12))
	for k in count:
		_beats.append(LEAD + k * gap())
	_next = 0
	_start_us = Time.get_ticks_usec()
	_running = true
	_result.text = ""
	_status.text = tr("Get ready...")
	for c in _buttons.get_children():
		c.queue_free()
	_buttons.add_child(UiParts.small_button(tr("Cancel"), close))


func _clock() -> float:
	return (Time.get_ticks_usec() - _start_us) / 1000000.0


func _process(_delta: float) -> void:
	if not _running:
		return
	var now := _clock()
	if _next < _beats.size() and now >= float(_beats[_next]):
		_next += 1
		_status.text = tr("Beat %d of %d") % [_next, _beats.size()]
		if _tick != null and Sound.sounds_on():
			_player.stream = _tick
			_player.play()
	# The pad lights for a moment on each beat.
	var lit := false
	for b in _beats:
		if now >= float(b) and now - float(b) < 0.1:
			lit = true
	_light(lit)
	if now > float(_beats.back()) + gap() * 0.6:
		_finish()


func _light(on: bool) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = LIT if on else PAD
	style.border_color = LIT
	style.set_border_width_all(1)
	for state in ["normal", "hover", "pressed", "focus"]:
		_pad.add_theme_stylebox_override(state, style)
	_pad.add_theme_color_override("font_color", Color("1b2838") if on else Color("eef6fa"))
	_pad.add_theme_color_override("font_hover_color", Color("1b2838") if on else Color("eef6fa"))
	_pad.add_theme_color_override("font_pressed_color", Color("1b2838") if on else Color("eef6fa"))
	_pad.add_theme_color_override("font_focus_color", Color("1b2838") if on else Color("eef6fa"))


func _on_tap() -> void:
	if _running:
		_taps.append(_clock())


func _finish() -> void:
	_running = false
	_light(false)
	_status.text = ""
	var r := measure(_beats, _taps, gap() / 3.0, NEED, int(AccessSettings.offset_rules().get("step", 10)))
	for c in _buttons.get_children():
		c.queue_free()
	if not bool(r.ok):
		_result.text = tr("Not enough taps on the beat. Try again.")
		_buttons.add_child(UiParts.small_button(tr("Try again"), start))
		_buttons.add_child(UiParts.small_button(tr("Cancel"), close))
		return
	_ms = int(r.ms)
	_result.text = describe(_ms)
	measured.emit(_ms)
	_buttons.add_child(UiParts.small_button(tr("Use it"), use))
	_buttons.add_child(UiParts.small_button(tr("Try again"), start))
	_buttons.add_child(UiParts.small_button(tr("Cancel"), close))


## Keeps the measured offset and closes.
func use() -> void:
	AccessSettings.timing_offset = _ms
	AccessSettings.save()
	Sound.play("ui_tap")
	if on_use.is_valid():
		on_use.call(_ms)
	close()


## An offset in words.
static func describe(ms: int) -> String:
	if ms == 0:
		return TranslationServer.translate("Your taps land right on the beat.")
	if ms > 0:
		return TranslationServer.translate("Your taps land %d ms late.") % ms
	return TranslationServer.translate("Your taps land %d ms early.") % -ms


## The test's own buttons for a controller's legend.
func prompts() -> Array:
	return [["ui_accept", tr("Tap")]]
