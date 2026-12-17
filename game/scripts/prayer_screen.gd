extends Control
## The Safe Fishing Prayer at the Sanbi docks (issue #752; Prayer): once a
## day, the village drums a call to the sea and Sinoi drums it back (the land
## game "safe_fishing_prayer", Tap Tempo's code in call and response). It
## counts as prayed as soon as it starts, so leaving halfway is a day's
## prayer lost. Won, the sea listened: a card says so, and every fish fight
## that day starts a little fuller. Back to the map from the card.

const TOP := 40.0

var _run: LandGameRun
var _back: Button
var _card: CatchDialog
var _top: HBoxContainer


func _ready() -> void:
	theme = UiTheme.build()
	var bg := ColorRect.new()
	bg.color = Color("0d1b2a")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var top := HBoxContainer.new()
	_top = top
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 2
	top.offset_right = -2
	top.offset_top = 2
	top.add_theme_constant_override("separation", 4)
	add_child(top)
	_back = UiParts.back_button(tr("< Map"), _to_map)
	top.add_child(_back)
	var title := UiParts.line(tr("Safe Fishing Prayer"), 9, Color("ffd166"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	var save: Dictionary = SaveManager.data
	if Prayer.done_today(save):
		_done_card(Prayer.blessed(save), true)
		return
	_back.visible = false   # a prayer, once begun, is played out
	Prayer.record(save, false)   # once a day, from the start
	SaveManager.save_local()
	_run = LandGameRun.new()
	add_child(_run)
	_run.stage_top = TOP
	_run.finished.connect(_on_finished)
	var lead := tr("Every day, people dance on the docks and chant to the sea, hoping it listens.")
	_run.start(Prayer.game(), "", -1.0, "", lead, "", 0.0, Prayer.overrides(save))
	move_child(_top, -1)   # the header over the run's own background


## Back during the prayer does nothing (play it out); after, to the map.
func go_back() -> bool:
	if _card == null:
		return true
	_to_map()
	return true


func _on_finished(won: bool) -> void:
	var save: Dictionary = SaveManager.data
	Prayer.record(save, won)
	if won:   # a land game won, like the road's (achievements)
		Achievements.count(save, "land_won")
		Achievements.add_to_set(save, "land_games", Prayer.game())
	SaveManager.save_local()
	_done_card.call_deferred(won, false)


## The card after the prayer, or on coming back the same day.
func _done_card(won: bool, again: bool) -> void:
	_back.visible = true
	_card = CatchDialog.new()
	add_child(_card)
	var lines := []
	if won:
		lines.append(tr("The sea listened. Every fish fight starts a little fuller until he sleeps."))
	else:
		lines.append(tr("The sea didn't hear him today."))
	if again:
		lines.append(tr("The docks pray once a day. Come back tomorrow."))
	_card.open(null, tr("Safe Fishing Prayer"), lines, [tr("Back to the map")])
	_card.chosen.connect(func(_i: int): _to_map())


func _to_map() -> void:
	get_tree().change_scene_to_file("res://scenes/play_map.tscn")
