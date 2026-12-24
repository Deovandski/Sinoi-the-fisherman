extends Control
## Debug › CPU stress test (issue #333, white paper chapter 14): the CPU
## player plays every fish game and land game at difficulty 0, 5 and 10 and
## skill 0, 5 and 10, three real fights each (BotStress), and the table
## shows how many it caught. A row that stays red at skill 10 is a game even
## a good player can't win in time; one that's green at skill 0 is too easy.
## Press a square for its numbers. It runs a little each frame, so the
## screen stays live.

const ROW := 11.0
const CELL := 12.0
const GROUP_GAP := 3.0
const HEAD := 22.0

var _games: Array = []
var _results := {}          # "game:difficulty:skill" -> BotStress.cell()
var _queue: Array = []      # [game index, difficulty, skill] still to play
var _total := 0
var _started := 0
var _status: Label
var _detail: Label
var _run: Button
var _table: Control


func _ready() -> void:
	set_meta(TapSize.OWN_HEIGHT, true)   # tools packed over the picture: they keep their heights
	theme = UiTheme.build()
	var bg := ColorRect.new()
	bg.color = Color("0d1b2a")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var top := HBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 2
	top.offset_right = -2
	top.offset_top = 2
	top.offset_bottom = 15
	top.add_theme_constant_override("separation", 6)
	add_child(top)
	top.add_child(UiParts.back_button(tr("< Back"), func(): get_tree().change_scene_to_file("res://scenes/debug.tscn")))
	var title := UiParts.line(tr("CPU stress test"), 9, Color("f3e3b3"))
	top.add_child(title)
	_run = UiParts.small_button(tr("Run"), _start)
	top.add_child(_run)

	var column := VBoxContainer.new()
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	column.offset_left = 2
	column.offset_right = -2
	column.offset_top = 18
	column.offset_bottom = -2
	column.add_theme_constant_override("separation", 2)
	add_child(column)
	# A title that wraps (a long language, Larger text) moves the rest down.
	top.resized.connect(func(): column.offset_top = maxf(18.0, top.position.y + top.size.y + 3.0))
	var about := UiParts.paragraph("", 7, Color("c0cbdc"))
	about.text = tr("Each square: fights the CPU caught out of %d, at skill 0, 5 and 10, for each difficulty. Press one for its numbers.") % BotStress.TRIES
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(about)
	_status = UiParts.small_label(Color("ffe08a"))
	_status.text = tr("Press Run to start.")
	column.add_child(_status)
	_detail = UiParts.paragraph("", 7, Color("eef6fa"))
	_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_detail)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	_games = BotStress.games()
	_table = Control.new()
	_table.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_table.custom_minimum_size = Vector2(0, HEAD + ROW * _games.size() + 2.0)
	_table.mouse_filter = Control.MOUSE_FILTER_PASS
	_table.draw.connect(_draw_table)
	_table.gui_input.connect(_on_table_input)
	scroll.add_child(_table)


func _start() -> void:
	_results.clear()
	_queue.clear()
	for i in _games.size():
		for d in BotStress.DIFFICULTIES:
			for s in BotStress.SKILLS:
				_queue.append([i, d, s])
	_total = _queue.size()
	_started = Time.get_ticks_msec()
	_run.disabled = true
	_detail.text = ""
	_table.queue_redraw()


## A slice of the work each frame (about 12 ms), so the screen keeps drawing.
func _process(_delta: float) -> void:
	if _queue.is_empty():
		return
	var until := Time.get_ticks_msec() + 12
	while not _queue.is_empty() and Time.get_ticks_msec() < until:
		var job: Array = _queue.pop_front()
		_results[_key(job[0], job[1], job[2])] = BotStress.cell(_games[job[0]], job[1], job[2])
	var done := _total - _queue.size()
	if _queue.is_empty():
		_status.text = tr("Done: %d fights in %d s.") % [_total * BotStress.TRIES, roundi((Time.get_ticks_msec() - _started) / 1000.0)]
		_run.disabled = false
	else:
		_status.text = tr("Playing... %d of %d") % [done, _total]
	_table.queue_redraw()


func _key(game: int, difficulty: int, skill: int) -> String:
	return "%d:%d:%d" % [game, difficulty, skill]


## Where the first square of difficulty group `g` starts.
func _group_x(g: int) -> float:
	var grid := (CELL * BotStress.SKILLS.size() + GROUP_GAP) * BotStress.DIFFICULTIES.size()
	return _table.size.x - grid + g * (CELL * BotStress.SKILLS.size() + GROUP_GAP)


func _draw_table() -> void:
	var font := ThemeDB.fallback_font
	var dim := Color("9fc3d6")
	_table.draw_string(font, Vector2(0, 8), tr("Difficulty"), HORIZONTAL_ALIGNMENT_LEFT, _group_x(0) - 4.0, 7, dim)
	_table.draw_string(font, Vector2(0, 18), tr("CPU skill"), HORIZONTAL_ALIGNMENT_LEFT, _group_x(0) - 4.0, 7, dim)
	for g in BotStress.DIFFICULTIES.size():
		var gx := _group_x(g)
		_table.draw_string(font, Vector2(gx, 8), str(BotStress.DIFFICULTIES[g]), HORIZONTAL_ALIGNMENT_CENTER, CELL * BotStress.SKILLS.size(), 7, Color("f3e3b3"))
		for k in BotStress.SKILLS.size():
			_table.draw_string(font, Vector2(gx + k * CELL, 18), str(BotStress.SKILLS[k]), HORIZONTAL_ALIGNMENT_CENTER, CELL, 6, dim)
	for i in _games.size():
		var y := HEAD + i * ROW
		var game: Dictionary = _games[i]
		_table.draw_string(font, Vector2(0, y + 8.0), tr(str(game.name)), HORIZONTAL_ALIGNMENT_LEFT, _group_x(0) - 4.0, 7, Color("e8c170") if game.land else Color("eef6fa"))
		for g in BotStress.DIFFICULTIES.size():
			for k in BotStress.SKILLS.size():
				var cell := Rect2(_group_x(g) + k * CELL, y, CELL - 1.0, ROW - 1.0)
				var key := _key(i, BotStress.DIFFICULTIES[g], BotStress.SKILLS[k])
				if not _results.has(key):
					_table.draw_rect(cell, Color("1b2e3f"))
					continue
				var r: Dictionary = _results[key]
				var share := float(r.caught) / float(r.tries)
				var color := Color("ef476f") if share == 0.0 else (Color("06d6a0") if share == 1.0 else Color("ffd166"))
				_table.draw_rect(cell, Color(color, 0.85))
				_table.draw_string(font, cell.position + Vector2(0, 8.0), str(r.caught), HORIZONTAL_ALIGNMENT_CENTER, cell.size.x, 7, Color("0d1b2a"))


## Pressing a square shows its numbers.
func _on_table_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed):
		return
	var at: Vector2 = event.position
	var i := int(floorf((at.y - HEAD) / ROW))
	if at.y < HEAD or i < 0 or i >= _games.size():
		return
	for g in BotStress.DIFFICULTIES.size():
		var k := int(floorf((at.x - _group_x(g)) / CELL))
		if k < 0 or k >= BotStress.SKILLS.size():
			continue
		var key := _key(i, BotStress.DIFFICULTIES[g], BotStress.SKILLS[k])
		if not _results.has(key):
			return
		var r: Dictionary = _results[key]
		var line := tr("%s at difficulty %d, CPU skill %d: caught %d of %d.") % [tr(str(_games[i].name)), BotStress.DIFFICULTIES[g], BotStress.SKILLS[k], r.caught, r.tries]
		if int(r.caught) > 0:
			line += " " + tr("Caught in %d s on average.") % roundi(float(r.time))
		_detail.text = line
		return
