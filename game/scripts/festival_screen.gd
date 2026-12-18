extends Control
## A festival's games in town (issue #765; Festival, FestivalRun): the
## festival on at Sinoi's place today, three land games with a combined
## score, once a year. A card at the end gives the score, the record and
## the prize. Back to the map from the card.

const TOP := 40.0

var _run: FestivalRun
var _back: Button
var _card: CatchDialog
var _top: HBoxContainer
var _id := ""


func _ready() -> void:
	theme = UiTheme.build()
	var bg := ColorRect.new()
	bg.color = Color("0d1b2a")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var save: Dictionary = SaveManager.data
	_id = Festival.on_today(save, str(save.get("location", "")))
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
	var title := UiParts.line(tr(str(Festival.entry(_id).get("name", ""))) if _id != "" else tr("Festival"), 9, Color("ffd166"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	if _id == "":
		_note_card([tr("There's no festival here today.")])
		return
	if not Festival.can_play(save, _id):
		_note_card([tr("Sinoi already took part this year. Come back next year."), tr("His record: %d points.") % Festival.record(save, _id)])
		return
	_back.visible = false   # once it starts, the games are played out
	_run = FestivalRun.new()
	_run.stage_top = TOP
	add_child(_run)
	_run.finished.connect(_on_finished)
	_run.start(_id, save)
	move_child(_top, -1)   # the header over the games


## Back during the games does nothing; after, to the map.
func go_back() -> bool:
	if _card == null:
		return true
	_to_map()
	return true


func _on_finished(total: int, scores: Array) -> void:
	var save: Dictionary = SaveManager.data
	var got := Festival.finish(save, _id, total)
	var games := Festival.games(_id)
	for i in scores.size():   # a game won counts like the road's (achievements)
		if int(scores[i]) >= int(Festival.config_rules().get("win", 100)):
			Achievements.count(save, "land_won")
			Achievements.add_to_set(save, "land_games", str(games[i]))
	SaveManager.save_local()
	var lines := [tr("Score: %d (%s)") % [total, " + ".join(scores.map(func(s): return str(s)))]]
	if bool(got.record):
		lines.append(tr("A new record!"))
	else:
		lines.append(tr("His record: %d points.") % int(got.best))
	lines.append(tr("Prize: %d pearls.") % int(got.prize))
	_run.queue_free()
	_note_card(lines)


func _note_card(lines: Array) -> void:
	_back.visible = true
	_card = CatchDialog.new()
	add_child(_card)
	_card.open(null, tr(str(Festival.entry(_id).get("name", ""))) if _id != "" else tr("Festival"), lines, [tr("Back to the map")])
	_card.chosen.connect(func(_i: int): _to_map())


func _to_map() -> void:
	get_tree().change_scene_to_file("res://scenes/play_map.tscn")
