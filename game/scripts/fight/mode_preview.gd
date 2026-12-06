class_name ModePreview
extends Control
## The intro card's preview (issue #333, white paper chapter 14): the real
## mode, played by the CPU player at full skill on its own small pad, drawn
## at 1x, with a code-drawn finger showing what it does. It loops a few
## seconds from the same seed, so every player sees the same clip, and makes
## no sound and counts nothing.
##
##   var preview := ModePreview.new()
##   add_child(preview)
##   preview.position = where; preview.size = Vector2(side, side)
##   preview.show_mode(stage.mode, stage.pad_side())   # copies the mode: id, tuning, difficulty, hero
##
## A mode can set "preview": {"warm": seconds} in data/fight_modes.json when
## its play takes a while to get going (the first notes coming in).

## Seconds played before the clip starts, and how long it loops.
const WARM := 1.0
const LOOP := 3.0
const SEED := 7

var _source: FightMode
var _mode: FightMode
var _cpu: CpuPlayer
var _t := 0.0
var _box_side := 120.0
var _pad: Control      # the mode's picture, clipped to the pad
var _hands: Control    # the fingers, over it (they may reach past the pad)
var _rest := Vector2(-1, -1)   # where the last finger lifted, to rest it there


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pad = Control.new()
	_pad.clip_contents = true
	_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pad.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pad.draw.connect(_draw_pad)
	add_child(_pad)
	_hands = Control.new()
	_hands.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hands.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hands.draw.connect(_draw_hands)
	add_child(_hands)


## Starts previewing a copy of `source`, the mode the box is about to play
## (`box_side` is the real box's size, to scale the gap). Null stops it.
func show_mode(source: FightMode, box_side: float) -> void:
	_source = source
	_box_side = maxf(box_side, 1.0)
	_restart()


func _restart() -> void:
	_t = 0.0
	_mode = null
	_cpu = null
	_rest = Vector2(size.x / 2.0, size.y * 0.75)
	if _source == null or size.x < 8.0:
		return
	var tuning: Dictionary = _source.tuning.duplicate()
	tuning["seed"] = SEED
	var copy: FightMode = (_source.get_script() as GDScript).new()
	copy.setup(_source.id, tuning, floorf(size.x), _source.difficulty)
	copy.hero = _source.hero
	_mode = copy
	_cpu = CpuPlayer.new(_mode, 10.0, SEED)
	var warm := float(FightCatalog.entry(_source.id).get("preview", {}).get("warm", WARM))
	var step := 1.0 / 30.0
	var played := 0.0
	while played < warm:
		_play(step)
		played += step


func _play(delta: float) -> void:
	_cpu.play(delta)
	_mode.step(delta, _cpu.fingers)
	_mode.sounds.clear()
	_mode.take_judgement()


func _process(delta: float) -> void:
	if not is_visible_in_tree() or _source == null:
		return
	if _mode == null or _t >= LOOP:
		_restart()
		if _mode == null:
			return
	_t += delta
	_play(delta * FightCatalog.speed())
	_pad.queue_redraw()
	_hands.queue_redraw()


func _draw_pad() -> void:
	_pad.draw_rect(Rect2(Vector2.ZERO, _pad.size), Color("1b3a4b"))
	if _mode == null:
		return
	_mode.draw_pad(_pad, true)
	if FightCatalog.kind(_mode.id) == "tap":
		for t in _mode.targets():
			TouchHelper.corner_arrows(_pad, t.at, float(t.radius), TouchHelper.GOLD)


## The CPU's fingers, the way the fight box shows a person's: a cursor and a
## line down to the finger in a gap mode, a ring round the fingertip without.
func _draw_hands() -> void:
	_hands.draw_rect(Rect2(Vector2.ZERO, _hands.size), Color("6fa3c0"), false, 1.0)
	if _mode == null:
		return
	var gap := FightCatalog.gap(_mode.id) * size.x / _box_side
	var kind := FightCatalog.kind(_mode.id)
	# Between taps the finger rests where it last was, just above the pad,
	# so a tap mode's clip isn't empty between its taps.
	if _cpu.fingers.is_empty():
		TouchHelper.finger(_hands, _rest + Vector2(0.0, 6.0 + gap), false, 0.6)
	for index in _cpu.fingers:
		_rest = _cpu.fingers[index]
		var at: Vector2 = _cpu.fingers[index]
		if gap > 0.0:
			var color := TouchHelper.GREEN if kind == "follow" else TouchHelper.WHITE
			_hands.draw_line(at + Vector2(0.0, 5.0), at + Vector2(0.0, gap), Color(color, 0.9), 3.0)
			FightMode.ring(_hands, at, 4.0, color, 2.0)
			TouchHelper.finger(_hands, at + Vector2(0.0, gap))
		else:
			TouchHelper.finger(_hands, at, true)
