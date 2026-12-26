extends Node
## The shops and the embassy on their shared shape (ShopFrame, issue #1070),
## played with a controller's own events (the wheels: wheel_menus.gd). Run with the autoloads on:
##   godot --headless --path game res://tests/shop_tabs.tscn   # look for SHOP TABS OK
## - each starts on the first thing to buy or do, never on the way out, and
##   the embassy's loan desk on its name;
## - R1 and L1 turn the tabs, and the selection goes to the first thing there;
## - a deal keeps the tab open and the selection on its button;
## - the picture is on the left of a wide screen, and above on an upright one;
## - every recipe is on a tab of the craft bench.

var _failures := 0
var _pad: Node
var _sm: Node
var _map: Node


func _ready() -> void:
	await get_tree().process_frame
	_pad = get_node("/root/PadInput")
	_sm = get_node("/root/SaveManager")
	_sm.save_path = "user://shop_tabs_save.json"
	for wide in [true, false]:
		get_tree().root.size = Vector2i(1280, 800) if wide else Vector2i(540, 960)
		_fresh()
		_pad.use("pad")
		_map = load("res://scenes/play_map.tscn").instantiate()
		get_tree().root.add_child(_map)
		get_tree().current_scene = _map
		await _frames(6)
		await _gels()
		await _goods()
		get_tree().current_scene = null
		_map.queue_free()
		await _frames(2)
		await _embassy(wide)
		await _tavern()
		await _barter()
		await _guild()
		await _roundie()
	_check(Crafting.recipes().all(func(r): return ["trip", "food", "sell"].has(str(r.get("for", "")))), "every recipe is on a tab")
	_pad.use("touch")
	for p in _sm.local_files():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	if _failures == 0:
		print("SHOP TABS OK")
	get_tree().quit(1 if _failures > 0 else 0)


func _fresh() -> void:
	_sm.data = _sm.default_data()
	_sm.data.location = "Sanbi"
	_sm.data.play.intro_seen = true
	_sm.data.play.energy = 3
	_sm.data.pearls = 5000


func _gels() -> void:
	var p := GelShopPanel.open(_map, "Sanbi")
	await _frames(6)
	_check(_meta("buy") == "night_sight_gel", "gels: starts on Buy")
	var gel: Dictionary = GelShop.gels()[1]
	await _press(JOY_BUTTON_RIGHT_SHOULDER)
	_check(_meta("buy") == str(gel.id), "R1: the next gel's Buy")
	p.close()
	await _frames(2)


func _goods() -> void:
	var p := GoodsShopPanel.open(_map, "Sanbi")
	await _frames(6)
	var item := _meta("buy")
	await _press(JOY_BUTTON_A)
	_check(item != "" and Bags.backpack(_sm.data.play).fish().any(func(f): return str(f.item) == item), "goods: A buys the first one")
	p.close()
	await _frames(2)


func _embassy(wide: bool) -> void:
	_sm.data.play.day = 11   # not Forrday
	var s := EmbassyDesk.open(self, EmbassyDesk.LOAN)
	await _frames(4)
	_shape(s._frame, wide, "embassy")
	_check(_focus() == s._head, "embassy: the loan's desk starts on its name, never on Borrow (%s)" % _focus())
	s.close()
	await _frames(2)
	s = EmbassyDesk.open(self, EmbassyDesk.ESCORT)
	await _frames(4)
	_check(_focus() is Button and s._frame.rows_shown().has(_focus()), "the escort's starts on Book an escort (%s)" % _focus())
	s.close()
	await _frames(2)
	Loans.loans(_sm.data).forway = {"owed": 100.0, "since_day": 1, "borrowed": 100.0, "last_paid": 1}
	s = EmbassyDesk.open(self, EmbassyDesk.LOAN)
	await _frames(4)
	_check(_focus() != null and _focus().has_meta("pad_start"), "owing Forway: starts on paying it back")
	Loans.loans(_sm.data).erase("forway")
	s.close()
	await _frames(2)


func _tavern() -> void:
	var s: Node = await _scene("res://scenes/tavern.tscn")
	_check(_focus() is Button and s._frame.tabs.body.is_ancestor_of(_focus()), "tavern: starts on a game")
	await _press(JOY_BUTTON_RIGHT_SHOULDER)
	_check(s._frame.tab == str(s._frame.ids()[1]), "R1: the games for a stake")
	s.queue_free()
	await _frames(2)


## At Cruro, where there are trades (day 3).
func _barter() -> void:
	_sm.data.location = "Cruro"
	_sm.data.play.day = 3
	_sm.data.play.cruro_hearts = {"Cruro": 340}
	var s: Node = await _scene("res://scenes/barter.tscn")
	_check(_focus() != null and s._frame.tabs.is_ancestor_of(_focus()), "barter: starts on the trades, not on the way out (%s)" % _focus())
	await _press(JOY_BUTTON_RIGHT_SHOULDER)
	_check(s._frame.tab == str(s._frame.ids()[1]), "R1: what he likes")
	s.queue_free()
	_sm.data.location = "Sanbi"
	_sm.data.play.day = 11
	await _frames(2)


## The Half-Cruro guild: a stranger with nothing to give, then a friend with a
## parcel to take.
func _guild() -> void:
	_sm.data.play.erase("half_cruros")
	_sm.data.play.erase("guild")
	var s: Node = await _scene("res://scenes/guild.tscn")
	_check(HalfCruros.met(_sm.data) and HalfCruros.points(_sm.data) == 1, "guild: Zico says hi, and it counts")
	_check(_focus() != null and s._frame.tabs.is_ancestor_of(_focus()), "guild: never on the way out (%s)" % _focus())
	await _press(JOY_BUTTON_RIGHT_SHOULDER)
	_check(s._frame.tab == "boats", "R1: where the boats go")
	s.queue_free()
	await _frames(2)
	_sm.data.play.half_cruros = {"points": 9, "met": true}
	s = await _scene("res://scenes/guild.tscn")
	await _press(JOY_BUTTON_A)
	_check(HalfCruros.parcel(_sm.data) != "", "A takes the parcel, the first thing he can do")
	s.queue_free()
	_sm.data.play.erase("half_cruros")
	_sm.data.play.erase("guild")
	await _frames(2)


## A White Roundie on the shore, in winter.
func _roundie() -> void:
	var s: Node = await _scene("res://scenes/roundie.tscn")
	if not s._frame.ids().is_empty():
		_check(_focus() is Button and not _pad.leaves(_focus()), "White Roundie: starts on something to do with it")
	s.queue_free()
	await _frames(2)


## The picture beside the tabs on a wide screen, above them on an upright one.
func _shape(f: ShopFrame, wide: bool, what: String) -> void:
	var art := f._picture.get_global_rect()
	var tabs := (f.tabs if f._rows == null else f._rows).get_global_rect()
	if wide:
		_check(art.end.x <= tabs.position.x and tabs.end.x <= f.size.x, "%s, wide: the picture on the left (%s, %s)" % [what, art, tabs])
	else:
		_check(art.end.y <= tabs.position.y, "%s, upright: the picture above" % what)


func _scene(path: String) -> Node:
	var s: Node = load(path).instantiate()
	get_tree().root.add_child(s)
	get_tree().current_scene = s
	await _frames(6)
	return s


func _focus() -> Control:
	return get_viewport().gui_get_focus_owner()


func _meta(key: String) -> String:
	return str(_focus().get_meta(key, "")) if _focus() != null else ""


func _press(button: int) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = button
		e.pressed = down
		Input.parse_input_event(e)
		await _frames(2)
	await _frames(2)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _check(ok: bool, what: String) -> void:
	if ok:
		print("ok   " + what)
	else:
		_failures += 1
		push_error("FAIL: " + what)
