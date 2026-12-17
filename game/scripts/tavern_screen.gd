class_name TavernScreen
extends Control
## The tavern (issue #744; Tavern): its games, from the inn screen's Tavern
## card. Each game is a card with its prize; Play plays it right here (a
## LandGameRun), once a night, won or lost, and a card says how it went. Back
## goes to the inn.

const SCENE := "res://scenes/tavern.tscn"
const TOP := 18.0

var _save: Dictionary
var _box: VBoxContainer
var _scroll: ScrollContainer
var _top: HBoxContainer
var _back: Button
var _purse: Money
var _run: LandGameRun
var _card: CatchDialog
var _game := ""


func _ready() -> void:
	theme = UiTheme.build()
	_save = get_node("/root/SaveManager").data
	var bg := ColorRect.new()
	bg.color = Color("1a1426")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_top = HBoxContainer.new()
	_top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_top.offset_left = 2
	_top.offset_right = -2
	_top.offset_top = 2
	_top.offset_bottom = 15
	_top.add_theme_constant_override("separation", 4)
	add_child(_top)
	_back = UiParts.back_button(tr("< Inn"), _to_inn)
	_top.add_child(_back)
	var title := UiParts.line(tr("Tavern"), 9, Color("f3e3b3"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_top.add_child(title)
	_purse = Money.new(int(_save.get("pearls", 0)), 8, Color("ffd166"))
	_top.add_child(_purse)
	_scroll = ScrollContainer.new()
	_scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scroll.offset_left = 4
	_scroll.offset_right = -4
	_scroll.offset_top = TOP
	_scroll.offset_bottom = -2
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)
	_box = VBoxContainer.new()
	_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_box.add_theme_constant_override("separation", 4)
	_scroll.add_child(_box)
	_build()


func _build() -> void:
	for c in _box.get_children():
		c.queue_free()
	_box.add_child(UiParts.paragraph(tr("Tavern games, played for a small prize. Each one once a night."), 8, Color("d7e6ec")))
	for g in Tavern.games():
		_box.add_child(_game_card(str(g.game)))


func _game_card(game: String) -> PanelContainer:
	var e := LandGames.entry(game)
	var card := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("241b33")
	style.border_color = Color("8f563b")
	style.set_border_width_all(1)
	style.set_content_margin_all(4)
	card.add_theme_stylebox_override("panel", style)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	card.add_child(col)
	col.add_child(UiParts.line(tr(str(e.get("name", game))), 9, Color("f3e3b3")))
	col.add_child(UiParts.paragraph(tr(str(e.get("hint", ""))), 7, Color("c0cbdc")))
	col.add_child(Money.text(tr("Win: %s"), [Tavern.prize(game)], 7, Color("63c74d")))
	if Tavern.played(_save, game):
		col.add_child(UiParts.paragraph(tr("Played tonight. Come back tomorrow night."), 7, Color("8b9bb4")))
	else:
		col.add_child(UiParts.button(tr("Play"), func(): _play(game)))
	return card


func _play(game: String) -> void:
	_game = game
	Tavern.record(_save, game, false)   # once a night, from the start
	get_node("/root/SaveManager").save_local()
	_scroll.visible = false
	_back.visible = false   # a game, once begun, is played out
	_run = LandGameRun.new()
	add_child(_run)
	_run.stage_top = 40.0
	_run.finished.connect(_on_finished)
	_run.start(game)
	move_child(_top, -1)


func _on_finished(won: bool) -> void:
	var paid := Tavern.record(_save, _game, won)
	if won:   # a land game won, like the road's (achievements)
		Achievements.count(_save, "land_won")
		Achievements.add_to_set(_save, "land_games", _game)
	get_node("/root/SaveManager").save_local()
	_purse.amount = int(_save.get("pearls", 0))
	_result.call_deferred(won, paid)


func _result(won: bool, paid: int) -> void:
	_card = CatchDialog.new()
	add_child(_card)
	var lines := [tr("He won the prize!") if won and paid > 0 else tr("Not his night. Maybe tomorrow.")]
	_card.open(null, tr(str(LandGames.entry(_game).get("name", _game))), lines, [tr("Back to the tavern")])
	_card.chosen.connect(func(_i: int): _after())


func _after() -> void:
	if is_instance_valid(_run):
		_run.queue_free()
	_card = null
	_scroll.visible = true
	_back.visible = true
	_build()


## Back during a game does nothing (play it out); otherwise to the inn.
func go_back() -> bool:
	if _scroll.visible:
		_to_inn()
	return true


func _to_inn() -> void:
	get_tree().change_scene_to_file(InnScreen.SCENE)
