extends Node
## His town as a picture he walks through (issue #1103; white paper chapter 9,
## "The city view"), in every hand. Run with the autoloads on:
##   godot --headless --path game res://tests/city_view.tscn   # look for CITY VIEW OK
## - the map opens in his town, on the pin he left by;
## - a controller: the d-pad and a push of the stick go one pin, A goes in, X
##   goes fishing, Y explains, B and L1 go to the world map, whose pop-up goes
##   back in with A;
## - touch: one tap picks, a second goes in, a hold explains, a drag moves the
##   picture;
## - a mouse: pointing picks, a click goes in, the right button explains;
## - a road out opens the world map on where it goes;
## - the Half-Cruro guild's pin opens its house, and its parcel is handed over
##   as the map opens where it goes.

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
	_sm.save_path = "user://city_view_save.json"
	for wide in [true, false]:
		get_tree().root.size = Vector2i(1280, 800) if wide else Vector2i(540, 960)
		await _controller("wide" if wide else "upright")
		await _touch("wide" if wide else "upright")
	get_tree().root.size = Vector2i(1280, 800)
	await _mouse()
	await _every_pin_shows()
	await _by_night()
	await _shop_doors()
	await _guild_and_parcel()
	_pad.use("touch")
	for p in _sm.local_files():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	if _failures == 0:
		print("CITY VIEW OK")
	get_tree().quit(1 if _failures > 0 else 0)


func _new_game(place := "Sanbi") -> void:
	_sm.data = _sm.default_data()
	_sm.data.location = place
	_sm.data.play.intro_seen = true
	_sm.data.play.guide = FirstCatch.DONE
	_sm.data.pearls = 500
	CityView.last = {}


func _controller(what: String) -> void:
	_new_game()
	_pad.use("pad")
	await _open()
	_check(_map.city_on() and _focus() == _city, "%s: the map opens in his town, the selection on it (%s)" % [what, _focus()])
	_check(str(_city.pin().service) == "fish", "on a dock (%s)" % _city.pin().id)
	_check(_words() == "Map" and _legend() == ["move", "ui_accept", "ui_explain", "tabs", "ui_cancel"], "the strip says what works (%s, %s)" % [_words(), _legend()])
	# The d-pad: one pin a press. The stick: one pin a push, as a real one reports it.
	for dir in [[JOY_BUTTON_DPAD_LEFT, Vector2.LEFT], [JOY_BUTTON_DPAD_UP, Vector2.UP], [JOY_BUTTON_DPAD_RIGHT, Vector2.RIGHT]]:
		var to := _city.toward(_city.at, dir[1])
		if to >= 0:
			await _press(dir[0])
			_check(_city.at == to and _focus() == _city, "%s: the d-pad goes to the pin that way (%s)" % [what, _city.pin().id])
	var hops: Array = [_city.at]
	var dir := Vector2.LEFT if _city.toward(_city.at, Vector2.LEFT) >= 0 else Vector2.RIGHT
	var want := _city.toward(_city.at, dir)
	for v in [0.2, 0.45, 0.62, 0.8, 0.97, 1.0, 0.98, 1.0, 0.7, 0.58, 0.61, 0.4, 0.15, 0.0]:
		await _tilt(dir * v)
		if _city.at != hops.back():
			hops.append(_city.at)
	_check(hops.size() == 2 and hops.back() == want, "%s: a push of the stick is one pin (%s)" % [what, hops])
	# A goes in, B comes back to the same pin.
	await _go("eat")
	_check(_legend().has("ui_fish"), "away from the docks the strip has X, Go fishing (%s)" % [_legend()])
	await _press(JOY_BUTTON_A)
	await _frames(5)
	_check(TopPanel.find(get_tree()) is RestaurantPanel, "A on the restaurant opens it (%s)" % TopPanel.find(get_tree()))
	var at := _city.at
	await _press(JOY_BUTTON_DPAD_LEFT)
	await _tilt(Vector2.LEFT)
	await _tilt(Vector2.ZERO)
	_check(_city.at == at, "the town behind it hears nothing")
	await _press(JOY_BUTTON_B)
	await _frames(5)
	_check(TopPanel.find(get_tree()) == null and _focus() == _city and _city.at == at, "B: back in town, at its door (%s)" % _focus())
	# Y says what it is.
	await _press(JOY_BUTTON_Y)
	await _frames(5)
	_check(TopPanel.find(get_tree()) is ExplainDialog, "Y explains it (%s)" % TopPanel.find(get_tree()))
	await _press(JOY_BUTTON_B)
	await _frames(5)
	# X, from anywhere in town: the docks, on Go fishing.
	await _press(JOY_BUTTON_X)
	await _frames(5)
	_check(_map._fishing != null and _focus() == _map._go and str(_city.pin().service) == "fish", "X: the fishing, on Go fishing (%s)" % _focus())
	await _press(JOY_BUTTON_B)
	await _frames(5)
	_check(_map._fishing == null and _map.city_on() and _focus() == _city, "B closes it")
	# Back from another screen: on the door he left by.
	await _go("craft")
	var left := str(_city.pin().id)
	await _open()
	_check(_map.city_on() and _focus() == _city and str(_city.pin().id) == left, "%s: back from a shop, on its door (%s)" % [what, _city.pin().id])
	# B: the world map, his town's pop-up on it, and A goes back in.
	await _press(JOY_BUTTON_B)
	await _frames(5)
	_check(not _map.city_on() and not _city.visible and _map._strip.visible and _map._selected == "Sanbi", "%s: B is the world map" % what)
	_check(_focus() == null and _map._strip.go.text.contains("Sanbi") and _words() == "Home", "with Go into Sanbi in the strip, and B is Home now (%s, %s)" % [_focus(), _words()])
	await _press(JOY_BUTTON_A)
	await _frames(5)
	_check(_map.city_on() and _focus() == _city, "%s: A goes back into town" % what)
	# The shoulders: world, his town, Sinoi, and round.
	await _press(JOY_BUTTON_LEFT_SHOULDER)
	_check(_map._tab == "world" and not _map.city_on(), "L1: the world map, to choose where to travel")
	await _press(JOY_BUTTON_A)
	await _frames(3)
	_check(_map.city_on() and _focus() == _city, "A: his town again")
	await _press(JOY_BUTTON_RIGHT_SHOULDER)
	await _frames(3)
	_check(_map._tab == "sinoi" and _focus() == _map._battery, "R1: his own cards (%s)" % _focus())
	await _press(JOY_BUTTON_LEFT_SHOULDER)
	await _frames(3)
	# A road out.
	await _go("road")
	var leads: Array = _city.pin().leads
	await _press(JOY_BUTTON_A)
	await _frames(5)
	_check(not _map.city_on() and _map._selected == str(leads[0]), "%s: a road out opens the map on %s (%s)" % [what, leads[0], _map._selected])
	await _press(JOY_BUTTON_B)
	await _frames(5)
	_check(_map._selected == "Sanbi", "and B comes back to his town")
	_pad.use("touch")


func _touch(what: String) -> void:
	_new_game()
	_pad.use("touch")
	await _open()
	_check(_map.city_on() and _focus() == null, "%s, touch: his town, nothing selected" % what)
	var i := _find("craft")
	_city.pick(i, true)
	await get_tree().create_timer(1.0).timeout
	var j := _find("eat")
	var at: Vector2 = _city.on_view(_city.pins[j].at)
	if not _city.room().grow(-8.0).has_point(at) or _city.hit(at) != j:
		_city.pan_by(_city.room().get_center() - at)
		await _frames(2)
		at = _city.on_view(_city.pins[j].at)
	await _tap(at)
	_check(_city.at == j and TopPanel.find(get_tree()) == null, "%s: a tap picks a pin (%s)" % [what, _city.pin().id])
	await get_tree().create_timer(1.0).timeout
	at = _city.on_view(_city.pins[j].at)
	await _tap(at)
	await _frames(4)
	_check(TopPanel.find(get_tree()) is RestaurantPanel, "%s: a second tap goes in (%s)" % [what, TopPanel.find(get_tree())])
	TopPanel.find(get_tree()).close()
	await _frames(4)
	# A hold explains it, and letting go doesn't open it.
	_finger(at, true)
	await get_tree().create_timer(CityView.HOLD + 0.2).timeout
	_check(TopPanel.find(get_tree()) is ExplainDialog, "a hold explains it (%s)" % TopPanel.find(get_tree()))
	_finger(at, false)
	await _frames(3)
	_check(not TopPanel.find(get_tree()) is RestaurantPanel, "and doesn't go in")
	if TopPanel.find(get_tree()) != null:
		TopPanel.find(get_tree()).queue_free()
	await _frames(3)
	# A drag moves the picture and picks nothing.
	var cam: Vector2 = _city._cam
	var was := _city.at
	var from := _city.room().get_center()
	_finger(from, true)
	for k in 8:
		_drag(from + Vector2(-6.0 * k, -5.0 * k), Vector2(-6, -5))
		await _frames(1)
	_finger(from + Vector2(-48, -40), false)
	await _frames(2)
	_check(_city._cam != cam and _city.at == was, "a drag moves the picture (%s, %s)" % [cam, _city._cam])
	# The card's button.
	_city.pick(j, true)
	_city._go.pressed.emit()
	await _frames(4)
	_check(TopPanel.find(get_tree()) is RestaurantPanel, "the card's button goes in too")
	TopPanel.find(get_tree()).close()
	await _frames(3)
	# < Map, then his marker on it.
	_map._home.pressed.emit()
	await _frames(3)
	_check(not _map.city_on() and _map._strip.visible, "< Map: the world map")
	_map._on_picked("Sanbi")
	await _frames(3)
	_check(_map.city_on(), "a tap on his town goes back in")
	_check(_map.go_back() and not _map.city_on(), "the phone's back leaves the town first")


func _mouse() -> void:
	_new_game()
	_pad.use("mouse")
	await _open()
	var j := _find("eat")
	_city.pick(_find("craft"), true)
	await get_tree().create_timer(1.0).timeout
	var at: Vector2 = _city.on_view(_city.pins[j].at)
	var cam: Vector2 = _city._cam
	_move(at)
	await _frames(3)
	_check(_city.at == j and _city._cam == cam, "a mouse picks what it points at, and the picture stays (%s)" % _city.pin().id)
	_button(at, MOUSE_BUTTON_RIGHT, true)
	_button(at, MOUSE_BUTTON_RIGHT, false)
	await _frames(4)
	_check(TopPanel.find(get_tree()) is ExplainDialog, "the right button explains (%s)" % TopPanel.find(get_tree()))
	if TopPanel.find(get_tree()) != null:
		TopPanel.find(get_tree()).queue_free()
	await _frames(3)
	_button(at, MOUSE_BUTTON_LEFT, true)
	_button(at, MOUSE_BUTTON_LEFT, false)
	await _frames(4)
	_check(TopPanel.find(get_tree()) is RestaurantPanel, "one click goes in (%s)" % TopPanel.find(get_tree()))


## On any screen, the picked pin is never under a card, in every town.
func _every_pin_shows() -> void:
	_pad.use("pad")
	AccessSettings.calm = true   # the picture is there at once
	for wide in [true, false]:
		get_tree().root.size = Vector2i(1280, 800) if wide else Vector2i(540, 960)
		for place in ["Sanbi", "Forway", "Waterfall", "Deltacross", "Endlessfog"]:
			_new_game(place)
			await _open()
			for i in _city.pins.size():
				_city.pick(i, true)
				await _frames(3)
				var at: Vector2 = _city.on_view(_city.pins[i].at)
				var pin := Rect2(at - Vector2(CityPoints.PIN, CityPoints.PIN) / 2.0, Vector2(CityPoints.PIN, CityPoints.PIN))
				_check(Rect2(Vector2.ZERO, _city.size).encloses(pin), "%s: %s is on the screen (%s)" % [place, _city.pins[i].id, pin])
				_check(not Rect2(_city._card.position, _city._card.size).intersects(pin), "%s: %s isn't under its card" % [place, _city.pins[i].id])
				for card in _city.over:
					_check(not card.intersects(pin), "%s: %s isn't under %s" % [place, _city.pins[i].id, card])
	AccessSettings.calm = false


## Every shop's door opens that shop: its stalls of the market, or its counter;
## the square, every stall at once. A trip's first fish goes to the fishmonger's.
func _shop_doors() -> void:
	_pad.use("pad")
	for id in ["market", "fishmonger", "fishing_store", "camping", "steen", "eguas"]:
		_new_game("Tolerideme")   # a square, and every shop by itself
		await _open()
		await _go(id)
		await _press(JOY_BUTTON_A)
		await _frames(5)
		var shop := get_tree().current_scene
		_check(shop != null and shop.scene_file_path == "res://scenes/market.tscn", "%s: A goes to its stalls (%s)" % [id, shop])
		_check(Market.section == str(TownShops.SECTIONS.get(id, "")), "%s: only its own (%s)" % [id, Market.section])
		_check(str(CityView.last.get("pin", "")) != "", "%s: and the town remembers its door (%s)" % [id, CityView.last])
		Market.section = ""
	for id in {"toys": ItanemaPanel, "gels": GelShopPanel, "goods": GoodsShopPanel, "styles": TailorMenu, "shark": SharkMenu}:
		_new_game("Sanbi" if id in ["goods", "shark"] else "Forway")
		ItanemaCare.intro_seen(_sm.data)
		await _open()
		await _go(id)
		await _press(JOY_BUTTON_A)
		await _frames(5)
		var kind: Script = {"toys": ItanemaPanel, "gels": GelShopPanel, "goods": GoodsShopPanel, "styles": TailorMenu, "shark": SharkMenu}[id]
		_check(is_instance_of(TopPanel.find(get_tree()), kind), "%s: A opens it over the town (%s)" % [id, TopPanel.find(get_tree())])
		await _press(JOY_BUTTON_B)
		await _frames(5)
		_check(_focus() == _city and str(_city.pin().service) == id, "%s: B is back at its door (%s)" % [id, _focus()])
	_new_game()
	TownShops.go_to = "fishmonger"
	await _open()
	_check(CityPoints.offers(_city.pin(), "fishmonger") and TownShops.go_to == "", "sent to sell his first fish: on the fishmonger's door, once")


func _by_night() -> void:
	_new_game()
	await _open()
	_check(not _city._light.visible, "by day the lamps are off")
	_sm.data.play.clock = 1290.0
	_city.refresh(_sm.data)
	_check(_city._light.visible, "by night they're on")


# --- Hands ---------------------------------------------------------------------------

func _find(service: String) -> int:
	for i in _city.pins.size():
		if str(_city.pins[i].service) == service:
			return i
	return -1


func _go(service: String) -> void:
	_city.pick(_find(service), true)
	await _frames(3)


func _guild_and_parcel() -> void:
	_new_game()
	await _open()
	_map.open_service("guild")
	await _frames(4)
	var house := get_tree().current_scene
	_check(house != null and house.scene_file_path == "res://scenes/guild.tscn" and HalfCruros.met(_sm.data), "the guild's pin opens its house, and Zico says hi")
	_new_game("Tastyleaf")
	_sm.data.play.half_cruros = {"points": 9, "met": true}
	ItanemaCare.intro_seen(_sm.data)
	_sm.data.play.guild = {"week": HalfCruros.week(_sm.data), "done": ["parcel"], "parcel": "Tastyleaf"}
	if house != null:
		house.queue_free()
		await _frames(2)
	_map = load(MAP).instantiate()
	get_tree().root.add_child(_map)
	get_tree().current_scene = _map
	await _frames(6)
	_check(TopPanel.find(get_tree()) is GuildParcelPanel, "the guild's parcel is handed over as he gets there (%s)" % TopPanel.find(get_tree()))
	_check(HalfCruros.points(_sm.data) == 11 and HalfCruros.parcel(_sm.data) == "", "and it counts")


func _open() -> void:
	var was := get_tree().current_scene
	if was != null and was != self:
		was.queue_free()
		await _frames(2)
	_map = load(MAP).instantiate()
	get_tree().root.add_child(_map)
	get_tree().current_scene = _map
	await _frames(6)
	while TopPanel.find(get_tree()) != null:   # what the day brings isn't what this is about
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
