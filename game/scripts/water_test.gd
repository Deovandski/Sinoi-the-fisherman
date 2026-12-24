extends Control
## Dev Mode › Games › Read the water (Deovandski, 2026-12-24, on Read the
## Water, #1068: "Can you add this into debug menu so that I can review it over
## and over? Something about is not quite there yet"). The trip's own pieces,
## in the same places: WaterRead in the fight box, then BiteWatch's float from
## where he cast, then the bite. Then a new day's water, for as long as the
## screen is open.
##
## - The switch picks how hard the water reads: by day, at night, or at night on
##   Hash water (WaterRead.difficulty_for).
## - Again shows the same water once more, Next a new one.
## - The line under them counts the good reads.
## The save is never touched, and nothing is caught.

const TOP := 46.0
## The wait for a bite here: long enough to see the float settle.
const WAIT := Vector2(2.0, 3.5)
const AFTER := 1.2                   # seconds on the bite's end before the next water

var menus_in_fight := true
var _scene: FishingScene
var _stage: FightStage
var _read: WaterRead
var _float: BiteWatch
var _said: Label
var _rows: Array = []
var _level := 0        # 0 day, 1 night, 2 night on Hash water
var _day := 1
var _reads := 0
var _good := 0
var _wait_left := -1.0
var _next_left := -1.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	theme = UiTheme.build()
	_rng.randomize()
	_scene = FishingScene.new()
	_scene.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scene.scene_top = TOP
	_scene.switchable = false
	_scene.show_name = false
	add_child(_scene)
	_stage = FightStage.new()
	_stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage.offset_top = TOP
	add_child(_stage)
	_scene.stage = _stage
	_float = BiteWatch.new()
	_stage.box_view().add_child(_float)
	_float.hooked.connect(func(_seconds: float) -> void: _end())
	_float.missed.connect(func() -> void:
		_float.slip()
		_end())
	_read = WaterRead.new()
	_stage.box_view().add_child(_read)
	_read.landed.connect(_on_landed)
	_read.chose.connect(_on_chose)
	_read.skipped.connect(func() -> void: _wait(Vector2.INF))

	var top := HBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 2
	top.offset_right = -2
	top.offset_top = 2
	top.offset_bottom = 15
	top.add_theme_constant_override("separation", 4)
	add_child(top)
	top.add_child(UiParts.back_button(tr("< Back"), func(): go_back()))
	var names := PackedStringArray([tr("Daytime"), tr("Nighttime"), tr("Hash waters at night")])
	var level := UiParts.picker(names, func(i: int) -> void:
		_level = i
		start())
	level.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	level.add_theme_font_size_override("font_size", 7)
	top.add_child(level)
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_TOP_WIDE)
	row.offset_left = 2
	row.offset_right = -2
	row.offset_top = 20
	row.add_theme_constant_override("separation", 4)
	add_child(row)
	top.resized.connect(func(): row.offset_top = maxf(20.0, top.position.y + top.size.y + 3.0))
	var buttons := UiParts.flow_row()
	buttons.add_child(UiParts.small_button(tr("Again"), start))
	buttons.add_child(UiParts.small_button(tr("Next"), next))
	row.add_child(buttons)
	_said = UiParts.line("", 8, Color("ffd166"))
	_said.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_said.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(_said)
	_rows = [top, row]
	row.resized.connect(_place)
	resized.connect(_place)
	_place.call_deferred()
	start()


## The box and the scene where the trip puts them, under the rows.
func _place() -> void:
	var under := TOP
	for r in _rows:
		under = maxf(under, ceilf(r.position.y + r.size.y + 3.0))
	_stage.offset_top = under
	_scene.scene_top = under
	FightLayout.fit(self, _stage, _scene, under)


## This day's water, from the start.
func start() -> void:
	_wait_left = -1.0
	_next_left = -1.0
	_float.stop()
	_stage.clear()
	_scene.waiting = true
	_scene.modulate = FishingScene.tint_at(0.0 if _level > 0 else 720.0, "clear")
	_read.start(WaterRead.key(_day, {"place": "Sanbi", "kind": "shore"}), WaterRead.difficulty_for(_level > 0, 1 if _level == 2 else 0))
	_say()


func next() -> void:
	_day += 1
	start()


func _on_landed(good: bool) -> void:
	_reads += 1
	_good += 1 if good else 0
	Sound.play("splash")
	if good:
		Sound.play("hit")
	_say()


## As on a trip: a good read brings the bite sooner.
func _on_chose(good: bool) -> void:
	_wait(_read.picked, float(TimeKeeper.rules().get("water_read", {}).get("wait", 0.6)) if good else 1.0)


func _wait(from: Vector2, times := 1.0) -> void:
	_wait_left = _rng.randf_range(WAIT.x, WAIT.y) * times
	_float.start_wait(from)


func _end() -> void:
	_next_left = AFTER


func _process(delta: float) -> void:
	_float.tick(delta)
	if _wait_left > 0.0:
		_wait_left -= delta
		if _wait_left <= 0.0:
			Sound.play("bite")
			_float.bite(float(TimeKeeper.rules().get("bite_watch", {}).get("window", 4.0)))
	if _next_left > 0.0:
		_next_left -= delta
		if _next_left <= 0.0:
			next()


func _say() -> void:
	_said.text = "%s  %d / %d" % [tr("Good reads"), _good, _reads]


## The button strip, as on a trip.
func prompts() -> Array:
	if _read.is_open():
		if _read.state != WaterRead.State.READING:
			return []
		return [["move", tr("Move")], ["ui_accept", tr("Cast here")], ["ui_cancel", tr("Skip")]]
	if _float.is_biting():
		return [["ui_accept", tr("Hook it!")]]
	return [["move", tr("Move")], ["ui_accept", tr("Select")], ["ui_cancel", tr("Back")]]


## B skips the read first, as on a trip, then goes back to Dev Mode.
func go_back() -> bool:
	if _read.state == WaterRead.State.READING and _pad_plays():
		_read.skip()
		return true
	get_tree().change_scene_to_file("res://scenes/debug.tscn")
	return true


func _pad_plays() -> bool:
	var pad := get_node_or_null("/root/PadInput")
	return pad != null and pad.uses_buttons()
