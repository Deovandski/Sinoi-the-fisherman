extends Node
## The intro quest line on the screens (issue #887). Run with the autoloads on:
##   godot --headless --path game res://tests/intro_line.tscn
## and look for INTRO LINE OK.
## - the first three quests done: the map shows Zico's card, and Thanks puts
##   his gift in the backpack and makes Sanbi's Home button glow;
## - at Home the gift's Give glows, and giving it shows Itanema's Finger Cake card;
## - Let's go!: the map's ring is on Waterfall;
## - ten Finger Cakes given at Home: the end card, with an X.

const SaveManagerScript := preload("res://scripts/autoload/save_manager.gd")

var _failures := 0
var _keep: Dictionary


func _ready() -> void:
	await get_tree().process_frame
	_keep = SaveManager.data
	await _run()
	SaveManager.data = _keep
	if _failures == 0:
		print("INTRO LINE OK")
	get_tree().quit(1 if _failures > 0 else 0)


func _frames(n := 3) -> void:
	for i in n:
		await get_tree().process_frame


func _card(under: Node) -> CatchDialog:
	for d in under.find_children("*", "CatchDialog", true, false):
		if d.visible:
			return d
	return null


func _glows(c: Control) -> bool:
	return c != null and c.get_children().any(func(x): return x is Panel and (x.get_theme_stylebox("panel") as StyleBoxFlat).border_color == Color("ffd166"))


func _run() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	Trip.begin_game(save)
	save.play.intro_seen = true
	save.location = "Sanbi"
	save.play.guide = FirstCatch.DONE
	ItanemaCare.intro_seen(save)
	SaveManager.data = save
	Quests.refresh(save)
	Achievements.record(save).stats["fish_caught"] = 1
	Achievements.record(save).stats["fish_sold"] = 1
	save.play.woke = float(save.play.woke) + 600.0
	var map: Node = load("res://scenes/play_map.tscn").instantiate()
	add_child(map)
	await _frames(6)
	var card := _card(map)
	_check(card != null and card._title.text == tr("Zico Half-Cruro says hi!"), "the map shows Zico's card")
	_check(card != null and not card.find_children("*", "SinoiReaction", true, false).is_empty(), "with Zico waving")
	if card != null:
		card.chosen.emit(0)
	await _frames(4)
	_check(ItanemaCare.carried(Bags.backpack(save.play)).any(func(t): return str(t.gift) == "zico_gift"), "Thanks: his gift is in the backpack")
	map._build_popup()
	await _frames(3)
	_check(map._city.pins.filter(func(p): return p.glow).map(func(p): return p.service) == ["home"], "Sanbi's Home glows, in the town")
	CityViews.off = true
	map._build_popup()
	await _frames(3)
	var home_tile: Control = null
	for b in map.find_children("*", "Button", true, false):
		if b.tooltip_text == tr("Home") or str(b.get("text")) == tr("Home"):
			home_tile = b
	_check(_glows(home_tile), "and on its button, where a town has no picture")
	CityViews.off = false
	var home := HomePanel.open(map)
	await _frames(3)
	_check(home.wheel.options[0].glow, "at Home, Itanema's slice glows")
	home.take("itanema")
	await _frames(3)
	var give: Control = null
	for b in home.find_children("*", "Button", true, false):
		if str(b.get_meta("give", "")) == "zico_gift":
			give = b
	_check(_glows(give), "and in there the gift's Give")
	home._give("zico_gift")
	await _frames(3)
	card = _card(home)
	_check(card != null and card._title.text == tr("Itanema wants Finger Cakes!"), "giving it shows Itanema's Finger Cake card")
	if card != null:
		card.chosen.emit(0)
	await _frames(2)
	home.close()
	map._refresh_status()
	await _frames(2)
	_check(map._map.glow_place == "Waterfall", "the map's ring is on Waterfall")
	save.location = "Waterfall"
	Quests.refresh(save)   # what the map does on arriving
	save.pearls = 300
	Food.take_away(save, Bags.backpack(save.play), Food.dish("finger_cake_pack"))
	for k in 4:
		Food.take_away(save, Bags.backpack(save.play), Food.dish("finger_cake"))
	save.location = "Sanbi"
	map._refresh_status()
	await _frames(2)
	_check(map._map.glow_place == "", "at Waterfall once: the ring goes")
	home = HomePanel.open(map)
	await _frames(3)
	home.take("itanema")
	await _frames(3)
	var cakes: Button = null
	for b in home.find_children("*", "Button", true, false):
		if str(b.get_meta("give", "")) == "finger_cakes":
			cakes = b
	_check(cakes != null and not cakes.disabled, "ten carried: Home offers the Finger Cakes")
	if cakes != null:
		cakes.pressed.emit()
	await _frames(3)
	card = _card(home)
	_check(card != null and card._title.text == tr("What to do next?") and card.has_x(), "given: the end card, with its X")
	if card != null:
		card.close_x()
	await _frames(2)
	_check(IntroQuests.finished(save), "the line is over")
	home.queue_free()
	map.queue_free()
	await _frames(2)


func _check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		_failures += 1
