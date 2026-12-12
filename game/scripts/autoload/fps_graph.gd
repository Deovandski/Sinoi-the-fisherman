extends Node
## Home › Debug › Show performance (issue #550; Deovandski, 2026-12-11:
## "show fps on a graph … to be able to live debug on different devices",
## then "add the performance graph … everywhere if 'Show performance' is
## activated on the debug menu"). On every screen, a small graph in the top
## right, under the top bar: the last second of frames, one bar each,
## coloured by how long the frame took (green up to 17 ms, yellow up to
## 33 ms, red past that: a hitch), with the frame rate, the worst frame and
## how many hitches there were since this screen (or this fight) began.
##
## It never takes a touch, and with the setting off it does nothing but
## check the setting once a frame. The choice is kept on the device in
## user://debug.json (not the save, so no save version), and PRIVACY.md says so.
##
##   FpsGraph.set_on(true)

const PATH := "user://debug.json"
const LAYER := 110               # over the screens, under the legend (120) and the pointer (128)
const FRAMES := 60               # bars: the last second at 60 fps
const H := 16                    # the bars' height, in game pixels
const SCALE_MS := 50.0           # a full bar
const GOOD_MS := 1000.0 / 60.0 + 0.5
const OK_MS := 1000.0 / 30.0 + 0.5
const TOP := 18.0                # under the screens' top bar
const MARGIN := 2.0
const GREEN := Color("63c74d")
const YELLOW := Color("feae34")
const RED := Color("e43b44")
const INK := Color("eef6fa")
const BACK := Color(0.04, 0.07, 0.12, 0.85)
const EDGE := Color("5a6988")

var on := false
var _layer: CanvasLayer
var _graph: Control
var _frames: Array[float] = []   # milliseconds, oldest first
var _worst := 0.0
var _hitches := 0
var _fighting := false
var _screen := 0                 # the screen on show (its instance id)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_layer = CanvasLayer.new()
	_layer.layer = LAYER
	add_child(_layer)
	_graph = Control.new()
	_graph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_graph.visible = false
	_graph.draw.connect(_draw_graph)
	_layer.add_child(_graph)
	on = load_on()


func _process(delta: float) -> void:
	if not on:
		if _graph.visible:
			_graph.visible = false
		return
	# Each screen, and each fight, starts with a clean count.
	var fighting := _any_fight()
	var scene := get_tree().current_scene
	var screen := scene.get_instance_id() if scene != null else 0
	if fighting != _fighting or screen != _screen:
		_fighting = fighting
		_screen = screen
		reset()
	record(delta * 1000.0)
	_place()
	_graph.visible = true
	_graph.queue_redraw()


## One frame of `ms` milliseconds (the tests call it too).
func record(ms: float) -> void:
	_frames.append(ms)
	if _frames.size() > FRAMES:
		_frames.pop_front()
	_worst = maxf(_worst, ms)
	if ms > OK_MS:
		_hitches += 1


func reset() -> void:
	_frames.clear()
	_worst = 0.0
	_hitches = 0


## Frames a second over the last second's frames.
func fps() -> float:
	if _frames.is_empty():
		return 0.0
	var total := 0.0
	for ms in _frames:
		total += ms
	return 1000.0 * _frames.size() / maxf(total, 0.001)


func worst() -> float:
	return _worst


func hitches() -> int:
	return _hitches


## The bar colour for a frame of `ms` milliseconds.
static func colour(ms: float) -> Color:
	if ms <= GOOD_MS:
		return GREEN
	if ms <= OK_MS:
		return YELLOW
	return RED


func _any_fight() -> bool:
	for stage in get_tree().get_nodes_in_group("fight_stage"):
		if (stage as FightStage).playing_now():
			return true
	return false


## The top right, under the top bar (the top left in Arabic, mirrored).
func _place() -> void:
	var view := _graph.get_viewport_rect().size
	_graph.size = Vector2(FRAMES + 4.0, H + 12.0)
	var x := MARGIN if _graph.is_layout_rtl() else view.x - _graph.size.x - MARGIN
	_graph.position = Vector2(x, TOP).round()


func _draw_graph() -> void:
	var box := Rect2(Vector2.ZERO, _graph.size)
	_graph.draw_rect(box, BACK)
	_graph.draw_rect(box, EDGE, false, 1.0)
	var font := ThemeDB.fallback_font
	# Numbers and units only (no words to translate): the frame rate, the
	# worst frame, then the hitches in red.
	var words := "%d fps  %d ms" % [roundi(fps()), roundi(_worst)]
	_graph.draw_string(font, Vector2(2.0, 8.0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 6, INK)
	var hitch := str(_hitches)
	var hw := font.get_string_size(hitch, HORIZONTAL_ALIGNMENT_LEFT, -1, 6).x
	_graph.draw_string(font, Vector2(box.size.x - 2.0 - hw, 8.0), hitch, HORIZONTAL_ALIGNMENT_LEFT, -1, 6, RED if _hitches > 0 else INK)
	var floor_y := box.size.y - 2.0
	# 60 fps and 30 fps lines.
	for line in [GOOD_MS, OK_MS]:
		var y := floorf(floor_y - H * minf(line / SCALE_MS, 1.0))
		_graph.draw_line(Vector2(2.0, y), Vector2(box.size.x - 2.0, y), Color(1, 1, 1, 0.18), 1.0)
	var x := 2.0 + FRAMES - _frames.size()
	for ms in _frames:
		var h := maxf(1.0, roundf(H * minf(ms / SCALE_MS, 1.0)))
		_graph.draw_rect(Rect2(x, floor_y - h, 1.0, h), colour(ms))
		x += 1.0


# --- The setting -----------------------------------------------------------------

static func load_on() -> bool:
	if not FileAccess.file_exists(PATH):
		return false
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return data is Dictionary and bool(data.get("fps_graph", false))


## Home › Debug › Show performance: on or off, kept on this device.
func set_on(value: bool) -> void:
	on = value
	reset()
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"fps_graph": value}, "\t"))
		f.close()
