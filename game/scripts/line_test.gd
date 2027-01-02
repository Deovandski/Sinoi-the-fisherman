extends Control
## Dev Mode › Games › New fishing fight (Deovandski, 2027-01-02: "1A, 2A, 3A,
## 4A, 5A, 6A, 7A, 8A, 9A. Approved!"; white paper chapter 18):
## step one of the new fight, to play before anything on a trip changes. Pick a
## fish (weakest first, then the legends), a set of gear for its stretch of the
## game, and another rod if you like; the line under them says what you're up
## against. After a fight the card offers the next thing to try.
##
## The save is never touched: nothing is caught, worn or spent.

const TOP := 62.0
const ID := "line_fight"
## How long a lost fish stays on screen before the card.
const AFTER := 0.9

var menus_in_fight := true
var _scene: FishingScene
var _stage: FightStage
var _dialog: CatchDialog
var _said: Label
var _rows: Array = []
var _fish: Array = []        # [{"entry", "line"}], weakest first, then the legends
var _rods: Array = []
var _fish_pick: OptionButton
var _set_pick: OptionButton
var _rod_pick: OptionButton
var _index := 0
var _set := 0
var _rod := {}
var _choices: Array = []     # what each button of the card does
var _placing := false
var _after_left := -1.0
var _carded := false         # the first fight's card (with the lesson) was shown


func _ready() -> void:
	theme = UiTheme.build()
	_list_fish()
	_rods = Gear.rods()
	_scene = FishingScene.new()
	_scene.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scene.scene_top = TOP
	_scene.switchable = false
	_scene.show_name = false
	add_child(_scene)
	_stage = FightStage.new()
	_stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage.offset_top = TOP
	_stage.ticked.connect(_on_ticked)
	add_child(_stage)
	_scene.stage = _stage

	var top := _row(2.0)
	top.add_child(UiParts.back_button(tr("< Back"), func(): go_back()))
	var names := PackedStringArray()
	for f in _fish:
		names.append("%s  (%d)" % [FishCatalog.display_name(f.entry), int(f.line.strength)])
	_fish_pick = _picker(top, names, func(i: int) -> void:
		_index = i
		start())
	var second := _row(20.0)
	var sets := PackedStringArray()
	for s in LineRules.sets():
		sets.append(tr(str(s.name)))
	_set_pick = _picker(second, sets, _pick_set)
	var rods := PackedStringArray()
	for r in _rods:
		rods.append(tr(str(r.name)))
	_rod_pick = _picker(second, rods, func(i: int) -> void:
		_rod = _rods[i]
		start())
	var third := _row(40.0)
	_said = UiParts.line("", 7, Color("ffd166"))
	_said.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	third.add_child(_said)
	resized.connect(_place)
	_dialog = CatchDialog.new()
	add_child(_dialog)
	_dialog.chosen.connect(_on_card)
	_pick_set(0)
	_place.call_deferred()


## Every fish that bites, weakest first, and then the legends.
func _list_fish() -> void:
	var plain := []
	var legends := []
	for e in FishCatalog.entries():
		plain.append({"entry": e, "line": LineRules.fish(e)})
		if FishCatalog.can_be_legend(e):
			var l := FishCatalog.entry(str(e.id) + FishCatalog.LEGEND_SUFFIX)
			legends.append({"entry": l, "line": LineRules.fish(l)})
	for list: Array in [plain, legends]:
		list.sort_custom(func(a, b): return a.line.strength < b.line.strength if a.line.strength != b.line.strength else str(a.entry.id) < str(b.entry.id))
	_fish = plain + legends


func _row(y: float) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_TOP_WIDE)
	row.offset_left = 2
	row.offset_right = -2
	row.offset_top = y
	row.add_theme_constant_override("separation", 4)
	add_child(row)
	row.resized.connect(_place)
	row.minimum_size_changed.connect(func(): _place.call_deferred())
	_rows.append(row)
	return row


func _picker(row: HBoxContainer, names: PackedStringArray, on_pick: Callable) -> OptionButton:
	var p := UiParts.picker(names, on_pick)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_theme_font_size_override("font_size", 7)
	row.add_child(p)
	return p


## The rows one under the other, then the box and the scene under them.
func _place() -> void:
	if _placing or _said == null:
		return
	_placing = true
	var y := 2.0
	for r: Control in _rows:
		r.offset_top = y
		r.offset_bottom = y   # as tall as what it holds: a line that was narrower for a moment left it taller
		y = ceilf(y + r.size.y + 3.0)
	_placing = false
	_stage.offset_top = y
	_scene.scene_top = y
	FightLayout.fit(self, _stage, _scene, y)


# --- Picking ----------------------------------------------------------------------------

func _pick_set(i: int) -> void:
	_set = i
	_rod = Gear.entry(str(LineRules.sets()[i].rod))
	start()


func gear() -> Dictionary:
	return LineRules.set_gear(LineRules.sets()[_set], _rod)


## A fresh fight with what's picked. The first one opens on its card, with the
## lesson; after that it starts at once.
func start() -> void:
	_after_left = -1.0
	_dialog.visible = false
	_stage.held = false
	_scene.locked = false
	_scene.release()
	_fish_pick.select(_index)
	_set_pick.select(_set)
	_rod_pick.select(_rods.find(_rod))
	var f: Dictionary = _fish[_index]
	_scene.set_spot(SpotCatalog.for_region(str(f.entry.get("region", ""))))
	var mode := FightCatalog.create(ID, _stage.pad_side(), {"fish": f.line, "gear": gear()}, float(f.line.strength) / 100.0)
	mode.fish_art = FishCatalog.art(_key(f.entry), 32)
	_say()
	var intro := {}
	if not _carded:
		_carded = true
		intro = {"title": FishCatalog.display_name(f.entry), "body": tr(str(FightCatalog.entry(ID).hint))}
	_stage.play(mode, intro)
	_show_meter()


## A fish's own piece: a legend wears its crown.
func _key(e: Dictionary) -> String:
	return str(e.get("item", e.id))


func _say() -> void:
	var f: Dictionary = _fish[_index].line
	_said.text = tr("Strength %d") % int(f.strength) + "  ·  " + LineRules.ways_text(int(f.ways)) + "  ·  " + tr("Bar %d%%") % roundi(LineRules.bar(gear()) / 1.2)


# --- The fight --------------------------------------------------------------------------

func _show_meter() -> void:
	_stage.meter = _stage.mode.segments()
	_stage.meter_current = _stage.mode.segment()
	_stage.meter_start = _stage.mode.segment_start()


func _on_ticked(_delta: float, _judgement: Vector2) -> void:
	_show_meter()
	if _after_left >= 0.0 or _stage.mode.state == "play":
		return
	if _stage.mode.state == "caught":
		_caught()
	else:
		_stage.play_sound("snap" if _stage.mode.state == "snapped" else "escape")
		if _stage.mode.state == "snapped":
			PadInput.buzz("snap")
		_scene.escaped()
		_after_left = AFTER


func _process(delta: float) -> void:
	if _after_left > 0.0:
		_after_left -= delta
		if _after_left <= 0.0:
			_lost()


func _caught() -> void:
	var f: Dictionary = _fish[_index]
	_stage.play_sound("catch")
	_stage.held = true
	_after_left = 0.0
	_scene.locked = true
	_scene.caught(FishCatalog.art(_key(f.entry), 16))
	var how := tr("Perfect: it never left the bar.") if _stage.mode.perfect else tr("In the bar %d%% of the time") % roundi(_stage.mode.kept() * 100.0)
	var lines := [how]
	var reel: LineReel = _stage.mode.reel
	if reel.asked_time > 0.0:
		lines.append(tr("The reel right %d%% of the time") % roundi(100.0 * reel.right_time / reel.asked_time))
	_card(tr("Caught %s!") % FishCatalog.display_name(f.entry), lines, tr("Stronger fish"), _step_fish.bind(1))


func _lost() -> void:
	var f: Dictionary = _fish[_index]
	_stage.held = true
	_scene.locked = true
	if _stage.mode.state == "snapped" and not _stage.mode.missing:
		_card(tr("The line snapped!"), [tr("The line strained for too long. When it turns yellow, and then red, turn the reel the way its arrows go.")], tr("Easier fish"), _step_fish.bind(-1))
		return
	if _stage.mode.state == "snapped":
		var need := LineRules.weight_for(int(_stage.mode.line))
		_card(tr("The line snapped!"), [_snap_words(need)], tr("Use that rod"), _use_rod.bind(need))
		return
	_card(tr("%s got away%s") % [FishCatalog.display_name(f.entry), ""], [tr("A wider bobber or a better reel would help.")], tr("Easier fish"), _step_fish.bind(-1))


func _snap_words(need: String) -> String:
	if need == "":
		return tr("Legends swim any way, in open water. Only a heavy sapphire rod can follow.")
	return tr("It ran on a diagonal. Only a medium rod or a heavy one can follow.") if need == "medium" else tr("It ran on the other diagonal. Only a heavy rod can follow.")


func _card(title: String, lines: Array, other: String, does: Callable) -> void:
	_choices = [start, does]
	_dialog.open(FishCatalog.art(_key(_fish[_index].entry), 32), title, lines, [tr("Again"), other], _stage.position + _stage.box_rect().get_center())


func _on_card(i: int) -> void:
	(_choices[i] as Callable).call()


func _step_fish(by: int) -> void:
	_index = clampi(_index + by, 0, _fish.size() - 1)
	start()


## The same ball on a rod heavy enough, or the legends' rod ("").
func _use_rod(weight: String) -> void:
	if weight == "":
		_rod = Gear.legend_rods()[0]
	for r in _rods:
		if str(r.weight) == weight and str(r.ball) == str(_rod.ball):
			_rod = r
	start()


func prompts() -> Array:
	return [["move", tr("Move")], ["ui_accept", tr("Select")], ["ui_cancel", tr("Back")]]


func go_back() -> bool:
	get_tree().change_scene_to_file("res://scenes/debug.tscn")
	return true
