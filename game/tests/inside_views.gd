extends Node
## Going from one view of a town into another and back out (white paper chapter
## 9, "Inside a town"; issue #1123), in every hand. Run with the autoloads on:
##   godot --headless --path game res://tests/inside_views.tscn   # look for INSIDE OK
## - a controller: A on a door goes in and never starts on the way out, B comes
##   back one view at a time onto that door, then to the world map;
## - Gandew's mountain has another door: out of it he lands on that one;
## - the embassy: each desk opens its own service over the floors, and closing
##   it he's still at that desk; a staff floor doesn't open; his stored balls
##   (the status) lead to the bank, from the map too;
## - Sundeath opens from outside, touch and mouse go in and out too.
## The towns are made up (tests/inside_fixture.gd).

const MAP := "res://scenes/play_map.tscn"

var _failures := 0
var _pad: Node
var _sm: Node
var _map: Node
var _city: CityView


func _ready() -> void:
	await get_tree().process_frame
	_pad = get_node("/root/PadInput")
	_sm = get_node("/root/SaveManager")
	_sm.save_path = "user://inside_views_save.json"
	InsideFixture.on()
	for wide in [true, false]:
		get_tree().root.size = Vector2i(1280, 800) if wide else Vector2i(540, 960)
		await _controller("wide" if wide else "upright")
		await _embassy("wide" if wide else "upright")
		await _touch("wide" if wide else "upright")
	get_tree().root.size = Vector2i(1280, 800)
	await _mouse()
	InsideFixture.off()
	_pad.use("touch")
	for p in _sm.local_files():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	if _failures == 0:
		print("INSIDE OK")
	get_tree().quit(1 if _failures > 0 else 0)


func _new_game(place := "Gandew") -> void:
	_sm.data = _sm.default_data()
	_sm.data.location = place
	_sm.data.play.intro_seen = true
	_sm.data.play.guide = FirstCatch.DONE
	while VrakiDate.is_rest_day(int(_sm.data.play.day)):
		_sm.data.play.day += 1
	_sm.data.pearls = 500
	CityView.last = {}


func _controller(what: String) -> void:
	_new_game()
	_pad.use("pad")
	await _open()
	_check(_map.city_on() and _city.view == "Gandew" and _words() == "Map", "%s: Gandew from outside first (%s, %s)" % [what, _city.view, _words()])
	_go("foot")
	await _press(JOY_BUTTON_A)
	_check(_city.view == "gandew-inside" and _city.trail.size() == 1, "%s: A on the door goes in (%s)" % [what, _city.view])
	_check(str(_city.pin().service) == "market" and _focus() == _city, "the selection is on the market, not the way out (%s)" % _city.pin().id)
	_check(_words() == "Gandew" and _back_says() == "Gandew", "B says where it goes (%s, %s)" % [_words(), _back_says()])
	_go("dungeons")
	_check(_city._go.disabled, "the dungeons' button is off")
	await _press(JOY_BUTTON_A)
	_check(_city.view == "gandew-inside" and TopPanel.find(get_tree()) == null, "and A does nothing there")
	await _press(JOY_BUTTON_B)
	_check(_map.city_on() and _city.view == "Gandew" and str(_city.pin().id) == "foot" and _words() == "Map", "B comes back out onto the door (%s)" % _city.pin().id)
	# In at the foot, out at the top.
	await _press(JOY_BUTTON_A)
	_go("high-gandew")
	await _press(JOY_BUTTON_A)
	_check(_city.view == "Gandew" and str(_city.pin().id) == "high" and _city.trail.is_empty(), "High-Gandew's gate comes out up there (%s)" % _city.pin().id)
	await _press(JOY_BUTTON_B)
	_check(not _map.city_on(), "and B is the world map then")
	_new_game("Sundeath")
	await _open()
	_check(_city.view == "sundeath-outside" and str(_city.pin().service) == "fish", "Sundeath opens from outside, on its water (%s)" % _city.pin().id)
	_go("main-door")
	await _press(JOY_BUTTON_A)
	_check(_city.view == "Sundeath" and _words() == "Outside", "its door goes in (%s)" % _words())
	_go("tunnel")
	await _press(JOY_BUTTON_A)
	_check(_city.view == "sundeath-outside" and _city.trail.is_empty() and str(_city.pin().id) == "main-door", "the tunnel comes back out")


func _embassy(what: String) -> void:
	_new_game()
	_pad.use("pad")
	await _open()
	_go("gandew-gandew-embassy")
	await _press(JOY_BUTTON_A)
	_check(_city.view == "test-embassy" and str(_city.pin().part) == "bounties", "%s: into the embassy, on the first floor's desk (%s)" % [what, _city.pin().id])
	_go("f4")
	_check(_city._go.disabled and str(_city.pin().shut) != "", "a staff floor is closed")
	_go("f2-embassy-store")
	await _press(JOY_BUTTON_A)
	await _frames(4)
	var there := _desk()
	_check(there != null and there.kind == "store" and there._frame.ids().is_empty(), "a desk opens its own service, with no tabs (%s)" % there)
	_check(there != null and _focus() == there._head, "the bank starts on its name, never on a deal (%s)" % _focus())
	await _press(JOY_BUTTON_A)
	await _frames(3)
	var said := get_tree().root.find_children("*", "ExplainDialog", true, false)
	_check(said.size() == 1 and _desk() == there, "A on its name says what it's for (%d)" % said.size())
	await _press(JOY_BUTTON_B)
	await _frames(3)
	_check(_desk() == there and _focus() == there._head, "and B closes only that")
	if there != null:
		there._store(100)
		await _frames(4)
		_check(Bank.stored(_sm.data) == 100 and there.is_ancestor_of(_focus()), "a deal keeps the selection at the desk (%s)" % _focus())
	await _press(JOY_BUTTON_B)
	await _frames(4)
	_check(_desk() == null and _map.city_on() and _city.view == "test-embassy" and str(_city.pin().id) == "f2-embassy-store" and _focus() == _city, "B leaves the desk, and he's still on that floor (%s, %s)" % [_city.view, _focus()])
	_go("f1-embassy-junk")
	await _press(JOY_BUTTON_A)
	await _frames(4)
	_check(_desk() != null and _desk().kind == "junk" and _focus() != null and _desk().is_ancestor_of(_focus()), "a desk with nothing to do today still has a selection (%s)" % _focus())
	await _press(JOY_BUTTON_B)
	await _frames(4)
	_go("front-door")
	await _press(JOY_BUTTON_A)
	_check(_city.view == "Gandew" and str(_city.pin().id) == "gandew-gandew-embassy", "the front door comes out in the town he came from")
	# From the world map: his stored balls on the status go straight to the bank.
	await _press(JOY_BUTTON_B)
	_check(not _map.city_on(), "out on the world map")
	_map._sinoi_actions("bank")[0][1].call()
	await _frames(4)
	_check(_map.city_on() and _city.view == "test-embassy" and str(_city.pin().part) == "store", "his stored balls lead to the bank (%s, %s)" % [_city.view, _city.pin().get("part")])
	_check(_map.go_back() and _city.view == "Gandew" and str(_city.pin().id) == "gandew-gandew-embassy", "and back is the embassy's door in town")
	# Closed, or a town without a picture of it: the guard at the door.
	CityViews.off = true
	_map.open_service("embassy")
	await _frames(4)
	var desks: Array = _desk()._frame.rows_shown() if _desk() != null else []
	_check(desks.size() == EmbassyDesk.SERVICES.size() and _focus() == desks[0], "without a picture the guard points to every desk (%d)" % desks.size())
	if not desks.is_empty():
		desks[3].pressed.emit()
		await _frames(4)
		_check(_desk() != null and _desk().kind == "store", "and each opens")
		await _press(JOY_BUTTON_B)
		await _frames(4)
		_check(_desk() != null and _desk().kind == "", "back to the guard")
		await _press(JOY_BUTTON_B)
		await _frames(4)
	CityViews.off = false
	while not VrakiDate.is_rest_day(int(_sm.data.play.day)):
		_sm.data.play.day += 1
	_map._go_to_embassy()
	await _frames(4)
	_check(_desk() != null and _desk()._frame.rows_shown().is_empty() and _city.view == "Gandew", "on Forrday he's not let in")
	await _press(JOY_BUTTON_B)
	await _frames(4)
	_check(_desk() == null, "and B leaves")


func _touch(what: String) -> void:
	_new_game()
	_pad.use("touch")
	await _open()
	_check(_words() == "< Map", "%s, touch: < Map (%s)" % [what, _words()])
	_city.pick(_find("foot"), true)
	_city._go.pressed.emit()
	await _frames(3)
	_check(_city.view == "gandew-inside" and _words() == "< Gandew", "the card's button goes in (%s, %s)" % [_city.view, _words()])
	_map._home.pressed.emit()
	await _frames(3)
	_check(_map.city_on() and _city.view == "Gandew", "the top left button comes out")
	_city.pick(_find("foot"), true)
	_city.enter()
	_check(_map.go_back() and _city.view == "Gandew" and _map.city_on(), "so does the phone's back")
	_check(_map.go_back() and not _map.city_on(), "and then it leaves the town")


func _mouse() -> void:
	_new_game()
	_pad.use("mouse")
	await _open()
	_city.pick(_find("foot"), true)
	await get_tree().create_timer(1.0).timeout
	var at: Vector2 = _city.on_view(_city.pins[_city.at].at)
	_button(at, MOUSE_BUTTON_LEFT, true)
	_button(at, MOUSE_BUTTON_LEFT, false)
	await _frames(4)
	_check(_city.view == "gandew-inside", "one click goes in (%s)" % _city.view)


# --- Hands ---------------------------------------------------------------------------

## The desk that's open, the topmost one.
func _desk() -> EmbassyDesk:
	var all := _map.find_children("*", "EmbassyDesk", true, false).filter(func(d): return not d.is_queued_for_deletion())
	return all[-1] if not all.is_empty() else null


func _find(id: String) -> int:
	for i in _city.pins.size():
		if str(_city.pins[i].id) == id:
			return i
	return -1


func _go(id: String) -> void:
	_check(_find(id) >= 0, "%s has a pin %s" % [_city.view, id])
	_city.pick(_find(id), true)


func _back_says() -> String:
	for e in _map.prompts():
		if e[0] == "ui_cancel":
			return str(e[1])
	return ""


func _open() -> void:
	var was := get_tree().current_scene
	if was != null and was != self:
		was.queue_free()
		await _frames(2)
	_map = load(MAP).instantiate()
	get_tree().root.add_child(_map)
	get_tree().current_scene = _map
	await _frames(6)
	while TopPanel.find(get_tree()) != null:
		TopPanel.find(get_tree()).free()
		await _frames(2)
	await _frames(3)
	_city = _map._city


func _focus() -> Control:
	return get_viewport().gui_get_focus_owner()


func _words() -> String:
	return str(_map._home.text)


func _legend() -> Array:
	return _map.prompts().map(func(e): return e[0])


func _press(button: int) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = button
		e.pressed = down
		Input.parse_input_event(e)
		await _frames(2)


func _tilt(at: Vector2) -> void:
	for axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
		var e := InputEventJoypadMotion.new()
		e.axis = axis
		e.axis_value = at.x if axis == JOY_AXIS_LEFT_X else at.y
		Input.parse_input_event(e)
	await _frames(2)


## A finger, as the mouse events Godot makes of it for the menus.
func _finger(at: Vector2, down: bool) -> void:
	_button(at, MOUSE_BUTTON_LEFT, down, InputEvent.DEVICE_ID_EMULATION)


func _tap(at: Vector2) -> void:
	_finger(at, true)
	await _frames(1)
	_finger(at, false)
	await _frames(2)


func _button(at: Vector2, button: int, down: bool, device := 0) -> void:
	var e := InputEventMouseButton.new()
	e.device = device
	e.button_index = button
	e.pressed = down
	e.position = at
	_city._gui_input(e)


func _drag(at: Vector2, by: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.device = InputEvent.DEVICE_ID_EMULATION
	e.position = at
	e.relative = by
	_city._gui_input(e)


func _move(at: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = at
	_city._gui_input(e)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("  FAIL ", what)
