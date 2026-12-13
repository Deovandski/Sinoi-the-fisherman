extends SceneTree
## Home › Debug › Show performance (issue #550): off by default, kept on the
## device, shown on every screen at the top right under the top bar, a clean
## count for each screen and each fight, and its numbers (frame rate, worst
## frame, hitches) and colours are right.
##   godot --headless --path game -s res://tests/test_fps_graph.gd
## Exits with code 1 on failure.

var _failures := 0
var _graph: Node


func _initialize() -> void:
	await process_frame
	_graph = root.get_node("FpsGraph")
	var was: bool = _graph.on
	_numbers()
	_setting()
	await _everywhere()
	_split()
	_check(is_equal_approx((_graph._graph as Control).modulate.a, 0.5), "the graph is half see-through")
	_graph.set_on(was)
	if _failures == 0:
		print("All FPS graph tests passed.")
	quit(1 if _failures > 0 else 0)


func _numbers() -> void:
	_graph.reset()
	for i in 57:
		_graph.record(1000.0 / 60.0)
	_graph.record(40.0)
	_graph.record(25.0)
	_graph.record(70.0)
	_check(_graph.hitches() == 2 and is_equal_approx(_graph.worst(), 70.0), "two frames past 33 ms are hitches; the worst is 70 ms")
	_check(_graph.fps() > 45.0 and _graph.fps() < 60.0, "the frame rate dips with them (%.1f)" % _graph.fps())
	_check(_graph.colour(16.0) == _graph.GREEN and _graph.colour(25.0) == _graph.YELLOW and _graph.colour(40.0) == _graph.RED, "green up to 17 ms, yellow up to 33, red past it")
	for i in 100:
		_graph.record(1000.0 / 60.0)
	_check(_graph._frames.size() == _graph.FRAMES, "it keeps the last second (%d frames)" % _graph.FRAMES)
	_check(_graph.hitches() == 2, "hitches are counted for the whole fight, not just the last second")
	_graph.reset()
	_check(_graph.hitches() == 0 and _graph.worst() == 0.0, "a new fight starts clean")


func _setting() -> void:
	_graph.set_on(false)
	_check(not _graph.load_on(), "off is kept")
	_graph.set_on(true)
	_check(_graph.load_on(), "on is kept on the device")


func _everywhere() -> void:
	_graph.set_on(true)
	_graph._process(1.0 / 60.0)
	_check(_graph._graph.visible, "on: the graph shows on any screen, not just in a fight")
	var view: Vector2 = _graph._graph.get_viewport_rect().size
	var r: Rect2 = Rect2(_graph._graph.position, _graph._graph.size)
	_check(r.end.x <= view.x and r.position.x > view.x / 2.0 and is_equal_approx(r.position.y, _graph.TOP), "top right, under the top bar (%s)" % r)
	_check(_graph._graph.mouse_filter == Control.MOUSE_FILTER_IGNORE, "it never takes a touch")
	_graph.record(80.0)
	_check(_graph.hitches() == 1, "a slow frame counts")
	var stage := FightStage.new()
	stage.size = Vector2(180, 274)
	root.add_child(stage)
	stage.play(FightCatalog.create("tap_tempo", stage.pad_side(), {"seed": 1}, 0.5))
	_graph._process(0.2)   # its loading frame: left out (#585)
	_check(_graph.hitches() == 0 and _graph._frames.is_empty(), "a fight starts its own count, without its loading frame")
	for i in _graph.SETTLE:
		_graph._process(1.0 / 60.0)
	_check(_graph._frames.size() == 1, "then its frames count")
	_graph.set_on(false)
	_graph._process(1.0 / 60.0)
	_check(not _graph._graph.visible, "off: no graph, even in a fight")
	stage.queue_free()
	await process_frame


## Each bar says where its time went (issue #585): the game's scripts, the
## drawing, and the rest; a screen's own loading frames aren't counted.
func _split() -> void:
	_graph.reset()
	_graph.record(120.0, 3.0, 5.0)
	_check(_graph._games[-1] == 3.0 and _graph._draws[-1] == 5.0, "split: a frame keeps its game and drawing parts")
	_graph.record(10.0, 30.0, 30.0)
	_check(_graph._games[-1] <= 10.0 and _graph._games[-1] + _graph._draws[-1] <= 10.0, "split: the parts never add up to more than the frame")
	_check(_graph.SETTLE >= 1, "split: a new screen's loading frame is left out")
	var lift = load("res://scripts/autoload/touch_scroll.gd")
	_check(lift.shows_hover(Button.new()) and not lift.shows_hover(Control.new()), "a tap on the scenery sends no extra hover event (#585)")
	_graph.reset()


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		print("FAIL: ", label)
