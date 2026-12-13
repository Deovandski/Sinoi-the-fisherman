extends Control
## Fish games test (Debug › Fish games): try every fight-box mode at any
## difficulty. The land games have their own screen (land_test.gd, #257).
##
## - A drop-down at the top picks the mode (data/fight_modes.json).
## - Under it, a difficulty slider (0 easy .. 10 hard); each mode remembers
##   its own level.
## - Back, the stats for this mode and level, and Copy (results to the
##   clipboard, to send back).
## - The fight box itself is a FightStage (scripts/fight/fight_stage.gd).
## Results are kept per mode and level in the save (playtest.fight_modes,
## see scripts/playtest.gd).

const STAGE_TOP := 46.0
const DEFAULT_LEVEL := 5

## A controller opens this screen's menus with View during a fight (#558).
var menus_in_fight := true
var _demo: Button
var _demo_session := FightSession.new()
var _entries: Array = []
var _index := 0
var _sessions := {}       # mode id -> {difficulty level -> FightSession}
var _levels := {}         # mode id -> difficulty level (0..10)

var _picker: OptionButton
var _slider: DifficultySlider
var _skill: DifficultySlider   # the Demo's CPU skill (issue #333)
var _stats: Label
var _spot_picker: OptionButton
var _top_row: HBoxContainer
var _stage: FightStage
var _scene: FishingScene
var _dialog: CatchDialog


func _ready() -> void:
	theme = UiTheme.build()
	_entries = FightCatalog.entries()
	_load_results()
	tree_exiting.connect(_store_results)

	# The fishing scene fills the screen behind the box (issue #43); tap it to
	# switch spot.
	_scene = FishingScene.new()
	_scene.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scene.scene_top = STAGE_TOP
	add_child(_scene)

	_stage = FightStage.new()
	_stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage.offset_top = STAGE_TOP
	_stage.changed.connect(_on_changed)
	_stage.ticked.connect(_on_ticked)
	add_child(_stage)
	_scene.stage = _stage
	# Landscape (the Steam Deck, issue #558): the box between Sinoi and the
	# rest, as on a trip.
	resized.connect(_fit)
	_fit.call_deferred()

	var names := PackedStringArray()
	var lights := []   # Ready, Testing or Needs work (issue #409)
	for e in _entries:
		names.append(tr(e.name))
		lights.append(GameStatus.icon(GameStatus.state(str(e.id))))
	# The picker and the Demo share the top row: a longer word for Demo
	# takes room from the picker, never runs off the screen (issue #346).
	var head := HBoxContainer.new()
	head.set_anchors_preset(Control.PRESET_TOP_WIDE)
	head.offset_left = 2
	head.offset_right = -2
	head.offset_top = 2
	head.offset_bottom = 16
	head.add_theme_constant_override("separation", 2)
	add_child(head)
	_picker = UiParts.picker(names, _select, lights)
	_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_picker)

	# Demo (issue #168): the mode plays itself, to see how it's meant to go.
	# Its catches aren't counted in the results.
	_demo = FitButton.new(tr("Demo"), 7)
	_demo.toggle_mode = true
	_demo.toggled.connect(_on_demo)
	head.add_child(_demo)

	_slider = DifficultySlider.new()
	_slider.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_slider.offset_left = 2
	_slider.offset_right = -2
	_slider.offset_top = 18
	_slider.offset_bottom = 30
	_slider.changed.connect(_on_difficulty)
	add_child(_slider)

	_stats = UiParts.status_row(self, 32, _copy_results)
	# Accessibility (#616; Deovandski: "give me the ability to turn off
	# accessibility settings directly from there"): Settings' Accessibility
	# group over the fight, from a button by Copy.
	var access := Button.new()
	access.icon = HudIcons.icon("person")
	access.add_theme_constant_override("icon_max_width", 11)
	access.focus_mode = Control.FOCUS_NONE
	access.tooltip_text = tr("Accessibility")
	access.pressed.connect(func() -> void: SettingsPanel.show_for(self).show_group("accessibility"))
	var stats_row := _stats.get_parent()
	stats_row.add_child(access)
	stats_row.move_child(access, stats_row.get_child_count() - 2)
	# The row under the stats (#616; Deovandski: "put the city selection
	# behind a button on top left. The mid center will be where the LCS
	# color pallete will be visible instead of below the season"): the spot
	# picker, the mini-games' look and the season.
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_TOP_WIDE)
	row.offset_left = 2
	row.offset_right = -2
	row.offset_top = 48
	row.offset_bottom = 60
	row.add_theme_constant_override("separation", 2)
	add_child(row)
	# The spot (city or shore) behind the box; the view no longer switches
	# it when tapped.
	var spot_names := PackedStringArray()
	for sp in SpotCatalog.spots():
		spot_names.append(tr(str(sp.get("name", sp.id))))
	_spot_picker = UiParts.picker(spot_names, _pick_spot)
	_spot_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_spot_picker.add_theme_font_size_override("font_size", 7)
	row.add_child(_spot_picker)
	_scene.switchable = false
	_scene.show_name = false
	# The mini-games' look (issue #576), to try each without buying it: for
	# this session, the land games' screen and trips too (Styles.preview).
	var look := UiParts.look_button(Styles.look(), _set_look)
	look.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(look)
	# The season: the backgrounds and the fight box's colours (issue #173).
	var season := UiParts.season_button(Seasons.now(SaveManager.data), _set_season)
	row.add_child(season)
	_set_season(Seasons.now(SaveManager.data))
	_top_row = row
	# The Demo's CPU player: how well it plays, 0 (clumsy) to 10 (expert),
	# shown while the Demo is on (issue #333).
	_skill = DifficultySlider.new()
	_skill.low_word = tr("Clumsy")
	_skill.high_word = tr("Expert")
	_skill.good_high = true
	_skill.backing = Color(0.05, 0.11, 0.16, 0.9)
	_skill.set_level(10)
	_skill.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_skill.offset_left = 2
	_skill.offset_right = -2
	_skill.offset_top = 62
	_skill.offset_bottom = 74
	_skill.visible = false
	# Under the row, however tall a long word makes it.
	_top_row.resized.connect(func() -> void:
		_skill.offset_top = _top_row.position.y + _top_row.size.y + 2.0
		_skill.offset_bottom = _skill.offset_top + 12.0
		_fit.call_deferred())
	_skill.visibility_changed.connect(_fit)
	_skill.changed.connect(func(level: int): _stage.demo_skill = float(level))
	add_child(_skill)
	_dialog = CatchDialog.new()
	add_child(_dialog)
	_dialog.chosen.connect(_on_dialog_closed)
	_select.call_deferred(0)


## The scene and the box (#552), starting under this screen's rows in
## landscape, so they never cover the meter or the box's header (#686).
func _fit() -> void:
	if _stage == null:
		return
	var top := FightLayout.top_under(self, [_top_row, _skill], STAGE_TOP)
	_stage.offset_top = top
	_scene.scene_top = top
	FightLayout.fit(self, _stage, _scene, top)


func _select(index: int) -> void:
	_store_results()
	_index = index
	_picker.select(index)
	var e: Dictionary = _entries[index]
	var level := _level()
	if not _sessions.has(e.id):
		_sessions[e.id] = {}
	if not _sessions[e.id].has(level):
		_sessions[e.id][level] = FightSession.new()
	_session().progress = FightSession.START
	_slider.set_level(level)
	var fingers := tr_n("%d finger", "%d fingers", int(e.fingers)) % int(e.fingers)
	_stage.play(FightCatalog.create(e.id, _stage.pad_side(), {}, level / float(DifficultySlider.MAX)),
		{"title": tr(e.name), "body": tr(e.hint), "footer": "%s - %s" % [tr("Difficulty %d/10 - %s") % [level, fingers], GameStatus.name_of(GameStatus.state(str(e.id)))]})
	if _demo != null and _demo.button_pressed:
		_on_demo(true)
	_refresh_meter()
	if _spot_picker != null:
		_sync_spot.call_deferred()


func _session() -> FightSession:
	if _stage.demo:
		return _demo_session
	return _sessions[_entries[_index].id][_level()]


func _on_demo(on: bool) -> void:
	_demo_session = FightSession.new()
	_stage.demo = on and _has_autoplay()
	_skill.visible = _stage.demo
	if on and not _stage.demo:
		_demo.button_pressed = false
		_stage.show_banner(tr("No demo for this mode yet"))
	_refresh_meter()


## Whether the current mode can play itself.
func _has_autoplay() -> bool:
	return _stage.mode != null and _stage.mode.has_autoplay()


func _level() -> int:
	return int(_levels.get(_entries[_index].id, DEFAULT_LEVEL))


## The slider moved: restart the fight at the new level (each level's
## results are kept separately).
func _on_difficulty(level: int) -> void:
	if level == _level():
		return
	_levels[_entries[_index].id] = level
	_select(_index)


func _on_ticked(delta: float, judgement: Vector2) -> void:
	_session().tick(delta)
	_session().add_judgement(judgement)


func _on_changed(amount: float) -> void:
	var outcome := _session().add(amount)
	if outcome != 0 and _stage.mode != null:
		_stage.mode.fish_ended()   # a fresh start for the next fish (#612)
	match outcome:
		1:
			_stage.play_sound("catch")
			_store_results()
			# The catch dialog (OK only here): play waits until it closes.
			var s := _session()
			_stage.held = true
			_scene.locked = true
			_scene.caught(null)
			var lines := [tr("Caught in %.1f s") % s.last_catch_time]
			if s.judged > 0.0:
				lines.append(tr("Accuracy %d%%") % roundi(s.accuracy() * 100.0))
			_dialog.open(null, tr("Caught!"), lines, [tr("OK")], _stage.position + _stage.box_rect().get_center())
		-1:
			_stage.show_banner(tr("It got away"))
			_stage.play_sound("miss")
			_scene.escaped()
			_store_results()
	_refresh_meter()


func _on_dialog_closed(_choice: int) -> void:
	_stage.held = false
	_scene.locked = false
	_scene.release()


func _refresh_meter() -> void:
	_stage.meter = [_session().progress]
	_stage.meter_current = 0


func _process(_delta: float) -> void:
	if _sessions.is_empty():
		return
	var s := _session()
	var line := tr("Caught %d  Lost %d") % [s.catches, s.escapes]
	if s.catches > 0:
		line += "  %.1fs" % s.average_catch_time()
	if s.judged > 0.0:
		line += "  %d%%" % roundi(s.accuracy() * 100.0)
	_stats.text = line


# --- Results ------------------------------------------------------------------------

## Results live in the save per mode and level (scripts/playtest.gd), so
## they add up over several sessions. "Reset save" on the title screen
## clears them.
func _load_results() -> void:
	var saved := Playtest.results("fight_modes")
	for id in saved:
		var entry: Variant = saved[id]
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		_levels[id] = clampi(int(entry.get("difficulty", DEFAULT_LEVEL)), 0, DifficultySlider.MAX)
		_sessions[id] = {}
		var levels: Variant = entry.get("levels", {})
		if typeof(levels) == TYPE_DICTIONARY:
			for key in levels:
				if typeof(levels[key]) == TYPE_DICTIONARY and str(key).is_valid_int():
					_sessions[id][clampi(int(key), 0, DifficultySlider.MAX)] = FightSession.from_dict(levels[key])


func _store_results() -> void:
	var out := {}
	for id in _sessions:
		var levels := {}
		for level in _sessions[id]:
			if _sessions[id][level].played():
				levels[str(level)] = _sessions[id][level].to_dict()
		if not levels.is_empty() or _levels.has(id):
			out[id] = {"difficulty": int(_levels.get(id, DEFAULT_LEVEL)), "levels": levels}
	Playtest.store("fight_modes", out)


func _copy_results() -> void:
	_store_results()
	var lines: Array[String] = [ResultsText.header("fight-box test", _stage.sensor_available()),
		"mode | difficulty (0-10) | caught | lost | avg catch s | accuracy %"]
	var saved := Playtest.results("fight_modes")
	for e in _entries:
		var levels: Variant = saved.get(e.id, {}).get("levels", {}) if typeof(saved.get(e.id)) == TYPE_DICTIONARY else {}
		if typeof(levels) != TYPE_DICTIONARY:
			continue
		var keys: Array = levels.keys().filter(func(k): return str(k).is_valid_int())
		keys.sort_custom(func(a, b): return int(a) < int(b))
		for level in keys:
			var s := FightSession.from_dict(levels[level])
			if s.played():
				lines.append("%s | %d | %s" % [e.name, int(level), ResultsText.totals(s)])
	if lines.size() == 2:
		lines.append("(no modes played yet)")
	ResultsText.copy(lines)
	_stage.show_banner(tr("Results copied"))


## A spot picked in the row's picker (#616).
func _pick_spot(index: int) -> void:
	var list := SpotCatalog.spots()
	if index >= 0 and index < list.size():
		_scene.set_spot(str(list[index].id))


## The picker shows the spot the view is on (it can change with the fish).
func _sync_spot() -> void:
	var list := SpotCatalog.spots()
	for i in list.size():
		if str(list[i].id) == _scene.spot_id:
			_spot_picker.select(i)


func _set_look(id: String) -> void:
	Styles.preview = id
	_stage.look = id


func _set_season(season: String) -> void:
	_scene.season = season
	_stage.season = season
	_scene.set_spot(_scene.spot_id)
