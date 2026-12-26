class_name TavernScreen
extends Control
## The tavern (issues #744, #743, #742; Tavern): its games, from the inn's
## wheel (SleepMenu). The ones played for a prize are on one tab and the ones
## that ask for a stake on another (ShopFrame, white paper chapter 16). Play
## plays it right here (a LandGameRun), once a night, won or lost, and a card
## says how it went. Back goes to the inn.

const SCENE := "res://scenes/tavern.tscn"

var _save: Dictionary
var _frame: ShopFrame
var _run: LandGameRun
var _card: CatchDialog
var _game := ""


func _ready() -> void:
	theme = UiTheme.build()
	_save = get_node("/root/SaveManager").data
	_frame = ShopFrame.new(tr("Tavern"), tr("< Inn"), _to_inn, Color("f3e3b3"), Color("1a1426"))
	_frame.fill = _fill
	add_child(_frame)
	var counter := CounterArt.new()   # nobody drawn behind it yet: the town's own food and drink
	counter.show_things([mark()] + Food.menu(str(_save.get("location", ""))).map(func(d): return Food.icon(d)))
	_frame.picture(counter)
	_build()


## The tavern's own picture, for its tabs: a mug of beer.
static func mark() -> Texture2D:
	return Art.tex("res://assets/placeholder/food/food_bread_beer_icon16.png")


func pad_first() -> Control:
	return _frame.first()


func _build() -> void:
	_frame.clear_side()
	_frame.say(tr("Tavern games, played for a small prize. Each one once a night."))
	var list := []
	var stakes := _games(true)
	if not _games(false).is_empty():
		list.append({"id": "prize", "icon": HudIcons.icon("trophy"), "text": tr("For a prize"), "color": Color("8fd3ff"), "badge": _open_tonight(false)})
	if not stakes.is_empty():
		list.append({"id": "stake", "icon": Money.icon("pearl"), "text": tr("For a stake"), "color": Color("ffd166"), "badge": _open_tonight(true)})
	_frame.show_tabs(list)


## This tavern's games that ask for a stake, or the ones that don't.
func _games(staked: bool) -> Array:
	return Tavern.games_here(_save).filter(func(g): return (Tavern.stake(str(g.game)) > 0) == staked)


## How many of them he can still play tonight.
func _open_tonight(staked: bool) -> String:
	var n := _games(staked).filter(func(g): return Tavern.can_play(_save, str(g.game))).size()
	return str(n) if n > 0 else ""


func _fill(id: String, body: VBoxContainer) -> void:
	for g in _games(id == "stake"):
		if body.get_child_count() > 0:
			body.add_child(ShopFrame.rule())
		_game_row(body, str(g.game))


func _game_row(body: VBoxContainer, game: String) -> void:
	var e := LandGames.entry(game)
	body.add_child(ShopFrame.heading(null, tr(str(e.get("name", game)))))
	body.add_child(UiParts.paragraph(tr(str(e.get("hint", ""))), 7, Color("c0cbdc")))
	if Tavern.stake(game) > 0:
		body.add_child(Money.text(tr("Stake: %s. Win it back twice."), [Tavern.stake(game)], 7, Color("ffd166")))
	else:
		body.add_child(Money.text(tr("Win: %s"), [Tavern.prize(game)], 7, Color("63c74d")))
	if Tavern.played(_save, game):
		body.add_child(UiParts.paragraph(tr("Played tonight. Come back tomorrow night."), 7, Color("8b9bb4")))
	elif not Tavern.can_play(_save, game):
		body.add_child(UiParts.paragraph(tr("Not enough in his purse for the stake."), 7, Color("e43b44")))
	else:
		var play := UiParts.button(tr("Play"), func(): _play(game))
		play.set_meta("pad_id", game)   # every game's button says Play
		body.add_child(play)


func _play(game: String) -> void:
	_game = game
	Tavern.start(_save, game)   # once a night, from the start, the stake put up
	get_node("/root/SaveManager").save_local()
	_frame.bare(true)   # a game, once begun, is played out: only the title and the purse stay
	_run = LandGameRun.new()
	add_child(_run)
	_run.stage_top = 40.0
	_run.finished.connect(_on_finished)
	_run.start(game, "", -1.0, "", "", "", 0.0, Tavern.overrides(_save, game))
	move_child(_frame, -1)


func _on_finished(won: bool) -> void:
	var paid := Tavern.finish(_save, _game, won)
	if won:   # a land game won, like the road's (achievements)
		Achievements.count(_save, "land_won")
		Achievements.add_to_set(_save, "land_games", _game)
	get_node("/root/SaveManager").save_local()
	_frame.bare(true)   # his purse, with what he won
	_result.call_deferred(won, paid)


func _result(won: bool, paid: int) -> void:
	_card = CatchDialog.new()
	add_child(_card)
	var lines := [(tr("He won the prize!") if Tavern.stake(_game) == 0 else tr("He won the pot!")) if won and paid > 0 else tr("Not his night. Maybe tomorrow.")]
	_card.open(null, tr(str(LandGames.entry(_game).get("name", _game))), lines, [tr("Back to the tavern")])
	_card.chosen.connect(func(_i: int): _after())


func _after() -> void:
	if is_instance_valid(_run):
		_run.queue_free()
	_run = null
	_card = null
	_frame.bare(false)
	_build()


## Back during a game does nothing (play it out); otherwise to the inn.
func go_back() -> bool:
	if not is_instance_valid(_run):
		_to_inn()
	return true


func _to_inn() -> void:
	SleepMenu.reopen = SleepMenu.TAVERN
	get_tree().change_scene_to_file(SleepMenu.MAP)
