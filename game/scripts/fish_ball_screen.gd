extends Control
## A day at a Fried Fish Balls stall in Sanbi (issue #763; FishBallStall):
## once a day, the land game "fish_ball_stall". It counts as worked as soon as
## it starts, and a timehunk of his time goes then. Every stick sold pays, won
## or lost: a card says how much. Back to the map from the card.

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
	var title := UiParts.line(tr("Fish Ball Stall"), 9, Color("ffd166"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	var save: Dictionary = SaveManager.data
	if FishBallStall.done_today(save):
		_done_card(false, FishBallStall.paid_today(save), true)
		return
	if FishBallStall.tired(save):
		_tired_card()
		return
	_back.visible = false   # a shift, once begun, is worked out
	FishBallStall.begin(save)   # once a day, and its timehunk, from the start
	SaveManager.save_local()
	_run = LandGameRun.new()
	add_child(_run)
	_run.stage_top = TOP
	_run.finished.connect(_on_finished)
	var lead := tr("The stall's owner needs a hand: grind, roll, fry and skewer, ten balls a stick, 5 pearls a stick.")
	_run.start(FishBallStall.game(), "", -1.0, "", lead, "", 0.0)
	move_child(_top, -1)   # the header over the run's own background


## Back during the day's work does nothing (work it out); after, to the map.
func go_back() -> bool:
	if _card == null:
		return true
	_to_map()
	return true


func _on_finished(won: bool) -> void:
	var save: Dictionary = SaveManager.data
	var mode := _run.game_mode()
	var takings: int = mode.takings() if mode != null and mode.has_method("takings") else 0
	var paid := FishBallStall.finish(save, won, takings)
	if won:   # a land game won, like the road's (achievements)
		Achievements.count(save, "land_won")
		Achievements.add_to_set(save, "land_games", FishBallStall.game())
	SaveManager.save_local()
	_done_card.call_deferred(won, paid, false)


## The card after the shift, or on coming back the same day.
func _done_card(won: bool, paid: int, again: bool) -> void:
	_back.visible = true
	_card = CatchDialog.new()
	add_child(_card)
	var lines := []
	if again:
		lines.append(tr("Sinoi already worked the stall today. Come back tomorrow."))
		lines.append(tr("Today's takings: %d pearls.") % paid)
	elif won:
		lines.append(tr("A happy queue all day. His takings: %d pearls.") % paid)
	else:
		lines.append(tr("The queue gave up and the stall closed early. His takings: %d pearls.") % paid)
	_card.open(null, tr("Fish Ball Stall"), lines, [tr("Back to the map")])
	_card.chosen.connect(func(_i: int): _to_map())


func _tired_card() -> void:
	_card = CatchDialog.new()
	add_child(_card)
	_card.open(null, tr("Fish Ball Stall"), [tr("Sinoi is too tired to work the stall. Rest or eat first.")], [tr("Back to the map")])
	_card.chosen.connect(func(_i: int): _to_map())


func _to_map() -> void:
	get_tree().change_scene_to_file("res://scenes/play_map.tscn")
