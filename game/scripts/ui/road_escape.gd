class_name RoadEscape
extends Control
## A played choice on the road (issue #253): a short fight in one fight-box
## mode (Leap Run to run from bandits, River Run through a herd...). The
## meter starts part way and must fill before the clock runs out; empty or
## out of time and he didn't make it. Numbers: "escape" in
## data/road_events.json.
##
##   var escape := RoadEscape.new()
##   add_child(escape)
##   escape.start("leap_hold", tr("The Blue Wozens"))
##   escape.finished.connect(func(won: bool): ...)

signal finished(won: bool)

var _stage: FightStage
var _meter := 0.35
var _left := 20.0
var _over := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Color("0d1b2a")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)


## Back during an escape: handled, nothing happens (finish the run).
func go_back() -> bool:
	return true


func start(mode_id: String, title: String) -> void:
	var cfg: Dictionary = RoadEvents.config().get("escape", {})
	_meter = float(cfg.get("start", 0.35))
	_left = float(cfg.get("time", 20.0))
	_stage = FightStage.new()
	_stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage.offset_top = 40
	add_child(_stage)
	_stage.meter = [_meter]
	_stage.meter_start = _meter
	_stage.time_limit = _left
	_stage.changed.connect(_on_changed)
	_stage.ticked.connect(_on_ticked)
	var mode := FightCatalog.create(mode_id, _stage.pad_side(), {}, float(cfg.get("difficulty", 0.3)))
	_stage.play(mode, {
		"title": title,
		"body": tr(str(FightCatalog.entry(mode_id).get("hint", ""))),
		"footer": tr("Fill the meter before time runs out!"),
	})


func _on_changed(amount: float) -> void:
	if _over:
		return
	_meter = clampf(_meter + amount, 0.0, 1.0)
	_stage.meter[0] = _meter
	_stage.queue_redraw()
	if _meter >= 1.0:
		_end(true)
	elif _meter <= 0.0:
		_end(false)


func _on_ticked(delta: float, _judgement: Vector2) -> void:
	if _over or _stage.intro_showing():
		return
	_left -= delta
	_stage.time_left = maxf(_left, 0.0)
	if _left <= 0.0:
		_end(false)


func _end(won: bool) -> void:
	_over = true
	_stage.held = true
	Sound.play("fanfare" if won else "escape")
	finished.emit(won)
