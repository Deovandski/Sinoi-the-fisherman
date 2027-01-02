class_name ModePreview
extends Control
## A mini-game's lesson, drawn (issues #333, #1064; white paper chapter 14):
## the real mode's picture, played by the CPU (Lesson: slowed down, one press
## at a time, up to a success), and under it who plays it (LessonHands: a
## finger, a mouse, a controller or the keyboard, whichever the player has in
## hand; it changes at once when they pick up another). The intro card shows
## it, and How to play (HowToPlayPanel). It makes no sound and counts nothing.
##
##   var preview := ModePreview.new()
##   add_child(preview)
##   preview.position = where; preview.size = Vector2(side, side)
##   preview.show_mode(stage.mode, stage.pad_side())   # copies the mode: id, tuning, hero
##
## The picture fills the control; the hands reach past it: LessonHands.STRIP
## pixels below, plus the gap in a follow game on touch (below()).

var lesson: Lesson

var _source: FightMode
var _box_side := 120.0
var _side := 0.0       # the picture the lesson was made for
var _strip_left := false
var _look := ""
var _time := 0.0
var _pad: Control      # the mode's picture, clipped to the pad
var _hands: Control    # the hands, over it (they reach past the pad)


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


## Room the hands need under a picture of `side` pixels, for a game played in
## a box of `box_side`.
static func below(mode: FightMode, side: float, box_side: float) -> float:
	if LessonHands.device() != "touch":
		return LessonHands.STRIP
	return LessonHands.STRIP + FightCatalog.gap(mode.id) * side / maxf(box_side, 1.0) + (LessonHands.HANGS if mode.uses_band() else 0.0)


## The largest picture that fits `wide` x `tall` with that room under it.
static func fits(mode: FightMode, wide: float, tall: float, box_side: float) -> float:
	var fixed := below(mode, 0.0, box_side)
	if mode.strip_part() > 0.0:   # and the strip beside it
		wide = mode.strip_fit(wide)
	return floorf(maxf(minf(wide, (tall - fixed) / (1.0 + below(mode, 1.0, box_side) - fixed)), 8.0))


## The strip's room beside a picture of `side` pixels: on its left (x), then right.
static func beside(mode: FightMode, side: float) -> Vector2:
	if mode == null or mode.strip_part() <= 0.0:
		return Vector2.ZERO
	var room := FightMode.STRIP_GAP + mode.strip_wide(side)
	return Vector2(room, 0.0) if mode.strip_left() else Vector2(0.0, room)


## The box's look (issue #576): its shader (or none) and its id, so the
## preview looks like the box it's showing.
func set_look(material: Material, id: String) -> void:
	_look = id
	if _pad != null:
		_pad.material = material


## Starts teaching a copy of `source`, the mode the box is about to play
## (`box_side` is the real box's size, to scale the gap). Null stops it.
func show_mode(source: FightMode, box_side: float) -> void:
	_source = source
	_box_side = maxf(box_side, 1.0)
	_side = 0.0
	lesson = null
	_make()


func _make() -> void:
	if _source == null or size.x < 8.0:
		return
	_side = floorf(size.x)
	_strip_left = _source.strip_part() > 0.0 and _source.strip_left()
	var loops := lesson.loops if lesson != null else 0
	lesson = Lesson.new(_source, _side)
	lesson.loops = maxi(lesson.loops, loops)


## True once the lesson has played through (or there's none to wait for).
func taught() -> bool:
	return _source == null or lesson != null and lesson.loops > 0


func _process(delta: float) -> void:
	if not is_visible_in_tree() or _source == null:
		return
	if lesson == null or floorf(size.x) != _side or _source.strip_part() > 0.0 and _source.strip_left() != _strip_left:
		_make()
		if lesson == null:
			return
	_time += delta
	lesson.tick(delta * AccessSettings.game_speed)
	_pad.queue_redraw()
	_hands.queue_redraw()


func _draw_pad() -> void:
	var ground := FightCatalog.ground(_source.id) if _source != null else Color(0, 0, 0, 0)
	_pad.draw_rect(Rect2(Vector2.ZERO, _pad.size), ground if ground.a > 0.0 else Color("1b3a4b"))   # a land engine's ground (#733)
	if lesson == null or lesson.mode == null:
		return
	var mode := lesson.mode
	var dev := LessonHands.device()
	mode.look = _look
	# The picture as this player will see it. Only while it's drawn: the CPU
	# plays the copy with fingers, whatever the player uses.
	mode.on_buttons = LessonHands.on_buttons(dev)
	mode.on_mouse = dev == "mouse"
	mode.draw_pad(_pad, true)
	if FightCatalog.kind(mode.id) == "tap" and not mode.dpad() and not (mode.on_buttons and not mode.pad_buttons().is_empty()):
		for t in mode.targets():
			if t.has("zone"):
				TouchHelper.zone_light(_pad, t.zone, mode.time)
			else:
				TouchHelper.corner_arrows(_pad, t.at, float(t.radius), TouchHelper.GOLD)
	mode.on_buttons = false
	mode.on_mouse = false


func _draw_hands() -> void:
	var box := Rect2(Vector2.ZERO, size)
	if lesson == null or lesson.mode == null:
		_hands.draw_rect(box, Color("6fa3c0"), false, 1.0)
		return
	lesson.mode.on_buttons = LessonHands.on_buttons(LessonHands.device())
	lesson.mode.on_mouse = LessonHands.device() == "mouse"
	lesson.mode.strip_more = LessonHands.STRIP if LessonHands.device() == "touch" else 0.0
	lesson.mode.draw_strip(_hands)
	if lesson.fade > 0.0:
		_hands.draw_rect(box, Color(0.04, 0.09, 0.14, lesson.fade))
	var won := lesson.finished or lesson.good > 0.0
	_hands.draw_rect(box, FightMode.GREEN if won else Color("6fa3c0"), false, 2.0 if won else 1.0)
	var mode := lesson.mode
	var dev := LessonHands.device()
	mode.on_buttons = LessonHands.on_buttons(dev)   # Depth Lane's Hold is only drawn for touch
	mode.on_mouse = dev == "mouse"
	var hands := LessonHands.set_out(mode, lesson.hands(), dev)
	var gap := FightCatalog.gap(mode.id) * size.x / _box_side if dev == "touch" else 0.0
	LessonHands.draw(_hands, mode, hands, dev, Rect2(0.0, size.y, size.x, LessonHands.STRIP), gap, _time)
	mode.on_buttons = false
	mode.on_mouse = false
	if won:
		# The tick: that went well.
		var at := Vector2(size.x - 9.0, 9.0)
		_hands.draw_circle(at, 7.0, Color("181425"))
		_hands.draw_circle(at, 6.0, FightMode.GREEN)
		_hands.draw_polyline(PackedVector2Array([at + Vector2(-3, 0), at + Vector2(-1, 2.5), at + Vector2(3, -2.5)]), Color("181425"), 2.0)
