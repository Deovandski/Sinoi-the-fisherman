class_name FestivalRun
extends Control
## Festival Day's runner (issue #765): a festival's three land games, one
## after another, each scored (Festival.score), then `finished` with the
## combined score. Used by the festival screen in town and by the road's
## village festival. Every game plays at this year's festival difficulty.
##
##   var run := FestivalRun.new()
##   add_child(run)
##   run.finished.connect(func(total, scores): …)
##   run.start("great_hunter", save)

signal finished(total: int, scores: Array)

var stage_top := 40.0
var scores: Array = []
var _id := ""
var _games: Array = []
var _level := 0.3
var _run: LandGameRun


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)


func start(id: String, save: Dictionary) -> void:
	_id = id
	_games = Festival.games(id)
	_level = Festival.difficulty(save)
	scores.clear()
	_next()


## The game being played now, 1-based, and how many there are.
func at() -> int:
	return scores.size() + 1


func _next() -> void:
	if scores.size() >= _games.size():
		var total := 0
		for s in scores:
			total += int(s)
		finished.emit(total, scores.duplicate())
		return
	_run = LandGameRun.new()
	_run.stage_top = stage_top
	add_child(_run)
	_run.finished.connect(_on_game_finished)
	var name := tr(str(Festival.entry(_id).get("name", "")))
	var title := tr("%s: game %d of %d") % [name, at(), _games.size()]
	var so_far := 0
	for s in scores:
		so_far += int(s)
	var note := tr("Score so far: %d") % so_far if not scores.is_empty() else ""
	_run.start(str(_games[scores.size()]), title, _level, "", note)


func _on_game_finished(won: bool) -> void:
	var points := Festival.score(won, _run.meter(), _run.time_share())
	scores.append(points)
	var done := _run
	_run = null
	# A beat to see the result, then the next game.
	get_tree().create_timer(1.2).timeout.connect(func():
		done.queue_free()
		_next())
