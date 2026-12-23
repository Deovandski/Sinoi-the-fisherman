extends Control
## Land games test (Debug › Land games, issue #257): try every land game
## (data/land_games.json) the way the road plays it: the meter starts part
## way and must fill before the clock runs out.
##
## - A drop-down at the top picks the game; Play starts it again.
## - Under it, a difficulty slider (0 easy .. 10 hard), starting at the
##   game's own difficulty; each game remembers its level here.
## - Back, the results for this game and level, and Copy (every result, to
##   send back). Results last until the screen closes.
## The fish games have their own screen (Debug › Fish games, touch_test.gd).

const RUN_TOP := 46.0

## A controller opens this screen's menus with View during a fight (#558).
var menus_in_fight := true
var _entries: Array = []
var _index := 0
var _levels := {}         # game id -> difficulty level (0..10)
var _results := {}        # game id -> {level -> [won, lost]}

var _picker: OptionButton
var _slider: DifficultySlider
var _stats: Label
var _run: LandGameRun


func _ready() -> void:
	set_meta(TapSize.OWN_HEIGHT, true)   # tools packed over the picture: they keep their heights
	theme = UiTheme.build()
	_entries = LandGames.entries()
	var bg := ColorRect.new()
	bg.color = Color("0d1b2a")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var names := PackedStringArray()
	var lights := []   # Ready, Testing or Needs work (issue #409)
	for e in _entries:
		names.append(tr(str(e.name)))
		lights.append(GameStatus.icon(GameStatus.state(str(e.id))))
	_picker = UiParts.picker(names, _select, lights)
	_picker.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_picker.offset_left = 2
	_picker.offset_right = -36
	_picker.offset_top = 2
	_picker.offset_bottom = 16
	add_child(_picker)

	var again := Button.new()
	again.text = tr("Play")
	again.focus_mode = Control.FOCUS_NONE
	again.add_theme_font_size_override("font_size", 7)
	again.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	again.offset_left = -34
	again.offset_right = -2
	again.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	again.offset_top = 2
	again.offset_bottom = 16
	again.pressed.connect(func(): _select(_index))
	add_child(again)

	_slider = DifficultySlider.new()
	_slider.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_slider.offset_left = 2
	_slider.offset_right = -2
	_slider.offset_top = 18
	_slider.offset_bottom = 30
	_slider.changed.connect(_on_difficulty)
	add_child(_slider)

	_stats = UiParts.status_row(self, 32, _copy_results)
	_select.call_deferred(0)


func _select(index: int) -> void:
	_index = index
	_picker.select(index)
	var e: Dictionary = _entries[index]
	var level := _level()
	_slider.set_level(level)
	if _run != null:
		remove_child(_run)
		_run.queue_free()
	_run = LandGameRun.new()
	add_child(_run)
	_run.offset_top = RUN_TOP
	_run.stage_top = 0.0
	_run.finished.connect(_on_finished)
	if str(e.id) == Grill.GAME:   # the campfire over it (issue #430)
		var view := GrillView.attach(_run)
		_run.finished.connect(func(won: bool): view.burnt = not won)
	var fingers := int(FightCatalog.entry(str(e.engine)).get("fingers", 1))
	var footer := "%s - %s" % [tr("Difficulty %d/10 - %s") % [level, tr_n("%d finger", "%d fingers", fingers) % fingers], GameStatus.name_of(GameStatus.state(str(e.id)))]
	var used := used_by(str(e.id))
	var note := tr("On the road: %s") % ", ".join(used) if not used.is_empty() else ""
	_run.start(str(e.id), "", level / float(DifficultySlider.MAX), footer, note)
	_refresh_stats("")


## The road events that play the land game `id` (their titles, translated).
static func used_by(id: String) -> PackedStringArray:
	var out := PackedStringArray()
	for ev in RoadEvents.config().get("events", []):
		for c in ev.get("choices", []):
			if str(c.get("play", "")) == id:
				out.append(TranslationServer.translate(str(ev.title)))
				break
	if id == Grill.GAME:   # before a night by a fire (issue #430)
		out.append(TranslationServer.translate("By the fire"))
	return out


func _level() -> int:
	var id := str(_entries[_index].id)
	if not _levels.has(id):
		_levels[id] = roundi(float(LandGames.rules(id).difficulty) * DifficultySlider.MAX)
	return int(_levels[id])


func _on_difficulty(level: int) -> void:
	_levels[str(_entries[_index].id)] = level
	_select(_index)


func _on_finished(won: bool) -> void:
	var id := str(_entries[_index].id)
	var level := _level()
	if not _results.has(id):
		_results[id] = {}
	var r: Array = _results[id].get(level, [0, 0])
	r[0 if won else 1] += 1
	_results[id][level] = r
	var said := tr("Made it!") if won else tr("Didn't make it.")
	_run.banner(said)
	_refresh_stats(said)


func _refresh_stats(said: String) -> void:
	var id := str(_entries[_index].id)
	var r: Array = _results.get(id, {}).get(_level(), [0, 0])
	var line := tr("Won %d, lost %d") % [r[0], r[1]]
	_stats.text = line if said == "" else "%s %s" % [said, line]


func _copy_results() -> void:
	var lines := PackedStringArray(["Land games"])
	for e in _entries:
		var per: Dictionary = _results.get(str(e.id), {})
		var levels := per.keys()
		levels.sort()
		for level in levels:
			lines.append("%s %d/10: won %d, lost %d" % [e.name, level, per[level][0], per[level][1]])
	if lines.size() == 1:
		lines.append("(nothing played yet)")
	DisplayServer.clipboard_set("\n".join(lines))
	_stats.text = tr("Copied")
