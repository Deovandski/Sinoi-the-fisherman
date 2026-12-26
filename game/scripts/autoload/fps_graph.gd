extends Node
## Home › Debug › Show performance (issue #550; Deovandski, 2026-12-11:
## "show fps on a graph … to be able to live debug on different devices",
## then "add the performance graph … everywhere if 'Show performance' is
## activated on the debug menu"). On every screen, a small graph in the top
## right, right under the header: the last second of frames, one bar each,
## coloured by how long the frame took (green up to 17 ms, yellow up to
## 33 ms, red past that: a hitch), with the frame rate, the worst frame and
## how many hitches there were since this screen (or this fight) began.
##
## Each bar is split (issue #585, to find where a spike comes from): at the
## bottom the game's own work that frame (every script's _process, in
## GAME_C), then the drawing (the engine's CPU time drawing the screen, in
## DRAW_C), and on top the rest in the frame's colour (input, waiting for the
## screen, the phone itself). A tall top part with small game and draw parts
## means the time went outside the game. A new screen's own loading frames
## aren't counted (SETTLE), so a screen doesn't start with a hitch of its own.
##
## It never takes a touch, and with the setting off it does nothing but
## check the setting once a frame.
##
## Where it goes: under the row the screen's Back button is on, whatever that
## row's height (TopRight.header_bottom()). A screen with more to its header
## says so itself with `counter_spot(size) -> Vector2` (the world map, the
## trip, the home screen), and what sits at the top right makes room for it
## (TopRight). A screen with `var shows_performance := true` shows it with the
## setting off too (the debug world map). The choice is kept on the device in
## user://debug.json (not the save, so no save version), and PRIVACY.md says so.
##
##   FpsGraph.set_on(true)

const PATH := DevFlags.PATH
const LAYER := 110               # over the screens, under the legend (120)
const FRAMES := 60               # bars: the last second at 60 fps
const H := 16                    # the bars' height, in game pixels
const SCALE_MS := 50.0           # a full bar
const GOOD_MS := 1000.0 / 60.0 + 0.5
const OK_MS := 1000.0 / 30.0 + 0.5
const TOP := 18.0                # under the top bar, on a screen with no Back button
const MARGIN := 2.0
const GREEN := Color("63c74d")
const YELLOW := Color("feae34")
const RED := Color("e43b44")
const INK := Color("eef6fa")
const BACK := Color(0.04, 0.07, 0.12, 0.85)
const EDGE := Color("5a6988")
const GAME_C := Color("2ce8f5")   # the game's own scripts
const DRAW_C := Color("b55088")   # the engine drawing the screen
## Frames left out after a screen (or fight) starts: its loading frame and the one after.
const SETTLE := 2

var on := false
var _shown := false              # this frame: the setting, or the screen asks for it
var _layer: CanvasLayer
var _graph: Control
var _frames: Array[float] = []   # milliseconds, oldest first
var _games: Array[float] = []    # of each, the game's own scripts
var _draws: Array[float] = []    # of each, the engine's drawing
var _settle := 0
var _tail: Node                  # runs last each frame: where the game's work ends
var _game_from := 0
var _game_to := 0
## How see-through the graph is: half.
const OPACITY := 0.5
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
	# Half see-through, so it never hides the game under it (Deovandski,
	# 2026-12-12: "make the performance widget that shows FPS at 50%
	# transparency").
	_graph.modulate = Color(1, 1, 1, OPACITY)
	_graph.draw.connect(_draw_graph)
	_layer.add_child(_graph)
	# First and last of every node's _process, to time the game's own work.
	process_priority = -100000
	_tail = Node.new()
	_tail.process_priority = 100000
	_tail.process_mode = Node.PROCESS_MODE_ALWAYS
	_tail.set_script(_TailScript)
	add_child(_tail)
	on = load_on()
	_measure_drawing()


## Whether it shows on this screen: the setting, or a screen that always has it.
func showing() -> bool:
	if on:
		return true
	var scene := get_tree().current_scene
	return scene != null and scene.get("shows_performance") == true


## The room it takes at the top right (TopRight): zero while it doesn't show.
func taken() -> Vector2:
	return _box_size() if showing() else Vector2.ZERO


static func _box_size() -> Vector2:
	return Vector2(FRAMES + 4.0, H + 12.0)


func _process(delta: float) -> void:
	var show := showing()
	if show != _shown:
		_shown = show
		reset()
		_measure_drawing()
	if not show:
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
		_settle = SETTLE
	var now := Time.get_ticks_usec()
	var game := maxf(0.0, (_game_to - _game_from) / 1000.0)
	var drawing := RenderingServer.viewport_get_measured_render_time_cpu(get_viewport().get_viewport_rid())
	_game_from = now
	if _settle > 0:
		_settle -= 1
	else:
		record(delta * 1000.0, game, drawing)
	_place()
	_graph.visible = true
	_graph.queue_redraw()


## One frame of `ms` milliseconds, `game` of them in the game's scripts and
## `drawing` in the engine's drawing (the tests call it too).
func record(ms: float, game := 0.0, drawing := 0.0) -> void:
	_frames.append(ms)
	_games.append(minf(game, ms))
	_draws.append(minf(drawing, maxf(ms - game, 0.0)))
	if _frames.size() > FRAMES:
		_frames.pop_front()
		_games.pop_front()
		_draws.pop_front()
	_worst = maxf(_worst, ms)
	if ms > OK_MS:
		_hitches += 1


func reset() -> void:
	_frames.clear()
	_games.clear()
	_draws.clear()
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


## Where the screen says, or right under its header at the right (the left in
## Arabic, where the header is mirrored).
func _place() -> void:
	_graph.size = _box_size()
	var scene := get_tree().current_scene
	if scene != null and scene.has_method("counter_spot"):
		_graph.position = scene.counter_spot(_graph.size)
		return
	var view := _graph.get_viewport_rect().size
	var x := MARGIN if _graph.is_layout_rtl() else view.x - _graph.size.x - MARGIN
	_graph.position = Vector2(x, TopRight.header_bottom(get_tree(), TOP)).round()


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
	for i in _frames.size():
		var ms := _frames[i]
		var h := maxf(1.0, roundf(H * minf(ms / SCALE_MS, 1.0)))
		_graph.draw_rect(Rect2(x, floor_y - h, 1.0, h), colour(ms))
		# The game's part at the bottom, the drawing's over it.
		var g := roundf(h * _games[i] / maxf(ms, 0.001))
		var d := roundf(h * _draws[i] / maxf(ms, 0.001))
		if g > 0.0:
			_graph.draw_rect(Rect2(x, floor_y - g, 1.0, g), GAME_C)
		if d > 0.0:
			_graph.draw_rect(Rect2(x, floor_y - g - d, 1.0, d), DRAW_C)
		x += 1.0


## Asks the engine to time its drawing of the screen, only while shown.
func _measure_drawing() -> void:
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), showing())


## Called by the tail node, last of every _process: the screen is laid out, so
## the counter goes where its header is now, not where it was a frame ago (it
## slides as the map zooms out of a town, TownZoom).
func _game_done() -> void:
	_game_to = Time.get_ticks_usec()
	if _graph.visible:
		_place()


const _TailScript := preload("res://scripts/autoload/fps_graph_tail.gd")


# --- The setting -----------------------------------------------------------------

static func load_on() -> bool:
	return DevFlags.on("fps_graph")


## Home › Debug › Show performance: on or off, kept on this device.
func set_on(value: bool) -> void:
	on = value
	reset()
	_measure_drawing()
	DevFlags.set_on("fps_graph", value)   # with Dev Mode's other switches (#733)
