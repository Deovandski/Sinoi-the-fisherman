class_name LandGameRun
extends Control
## One run of a land game (issue #257; the road's escapes, issue #253): the
## meter starts part way and must fill before the clock runs out; empty or
## out of time and he didn't make it. The game and its numbers come from
## data/land_games.json (LandGames). Used by the journey for a played choice
## and by Debug › Land games.
##
##   var run := LandGameRun.new()
##   add_child(run)
##   run.start("run_for_it", tr("The Blue Wozens"))
##   run.finished.connect(func(won: bool): ...)

signal finished(won: bool)

## Room above the fight box (the journey keeps 40 for its header).
var stage_top := 40.0

var _stage: FightStage
var _meter := 0.35
var _left := 20.0
var _time := 20.0
var _over := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Color("0d1b2a")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)


## Back during a run: handled, nothing happens (finish the run).
func go_back() -> bool:
	return true


## Plays the land game `id` under `title` ("" shows the game's name), at its
## rules' difficulty, or `difficulty` (0..1) when that's 0 or more. `footer`
## is the card's last line (none by default: no help text, issue #333);
## `note` goes under the hint (read by screen readers); `hero` replaces
## the game's marker (issue #262).
## `head_start` is added to the meter's start (an Egua's, issue #279).
## `overrides` go over the game's tuning (the prayer's phrase this season, #752).
## Set `hold` before start() to hold the card (the first time, issue #347).
## Seconds the card holds before a touch starts the game (0: none).
var hold := 0.0
## Pixels the box's picture shakes while Sinoi craves Steen (FightStage.shake,
## issue #435). Set before start().
var shake := 0

func _fit_beside() -> void:
	if _stage != null:
		_stage.beside = ScreenFit.landscape(size)


func start(id: String, title := "", difficulty := -1.0, footer := "", note := "", hero := "", head_start := 0.0, overrides := {}) -> void:
	var rules := LandGames.rules(id)
	var e := LandGames.entry(id)
	_meter = clampf(float(rules.start) + head_start, 0.05, 0.95)
	_left = float(rules.time)
	_time = _left
	_over = false
	if _stage != null:
		remove_child(_stage)
		_stage.queue_free()
	_stage = FightStage.new()
	_stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage.offset_top = stage_top
	_stage.shake = shake
	_stage.land_frame = LandGames.wide_frame()   # Dev Mode's Wide frame (#733)
	add_child(_stage)
	# Landscape (the Steam Deck, issue #558): no scene above it to make room
	# for, so the box takes the stage's whole height.
	_stage.beside = ScreenFit.landscape(size)
	if not resized.is_connected(_fit_beside):
		resized.connect(_fit_beside)
	_stage.meter = [_meter]
	_stage.meter_start = _meter
	_stage.time_limit = _left
	_stage.changed.connect(_on_changed)
	_stage.ticked.connect(_on_ticked)
	_make_room(str(e.get("music", "")))
	var mode := LandGames.create(id, _stage.pad_side(), overrides, difficulty, hero)
	_stage.play(mode, {
		"title": title if title != "" else tr(str(e.get("name", id))),
		"name": tr(str(e.get("name", id))),
		"hint": tr(str(e.get("hint", ""))),
		"body": tr(str(e.get("hint", ""))) + ("\n\n" + note if note != "" else ""),
		"footer": footer,
		"hold": hold,
	})


## The music while this game is on (land_games.json "music", issue #1073):
## "hush" fades it out; a screen of music.json ("prayer") or a track's name
## plays one of its songs quietly instead.
func _make_room(music: String) -> void:
	if music == "":
		Sound.unhush()
	else:
		Sound.hush("" if music == "hush" else music)


func _exit_tree() -> void:
	Sound.unhush()   # left before the end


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
	if _stage.mode != null:
		_stage.mode.clock_left = maxf(_left, 0.0)
	if _left <= 0.0:
		_end(_stage.mode != null and _stage.mode.won_at_time_up())


func _end(won: bool) -> void:
	_over = true
	_stage.held = true
	Sound.unhush()
	Sound.play("fanfare" if won else "escape")
	finished.emit(won)


## The game being played, for a screen that reads its result when it ends
## (the stall's takings, #763); null before it starts.
func game_mode() -> FightMode:
	return _stage.mode if _stage != null else null


## How full the meter is (0..1), for a picture drawn over the game (the
## grill's fish, issue #430).
func meter() -> float:
	return _meter


## The share of the clock still left (1.0 at the start, 0 when it ran out):
## a craft's quality (issue #351).
func time_share() -> float:
	return clampf(_left / maxf(_time, 0.001), 0.0, 1.0)


## A line over the fight box (the test screen's "Made it!").
func banner(text: String) -> void:
	if _stage != null:
		_stage.show_banner(text)
