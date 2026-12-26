extends "res://tests/radial_menu.gd"
## The places that open as a wheel around their pin (WheelMenu, white paper
## chapter 16, "The wheel"): the loan shark, home, the craft bench, the
## restaurant, the tailor and the beds, in every hand. Run with the autoloads on:
##   godot --headless --path game res://tests/wheel_menus.tscn   # look for WHEEL MENUS OK
## - each opens around its pin, wholly on the screen, with its sign off the wheel;
## - a slice's dialog opens on something to press, never on signing a loan; a
##   deal keeps it open, on its button; B closes it, back on the slice;
## - the beds are a wheel of their own, with a way back, and the middle shows
##   the picked one; a tap lights a bed and a second one sleeps in it;
## - a slice there's nothing to do in says why; one thing to do needs no wheel;
## - the tavern, the market and a trip's end open the beds over his town;
## - every name fits its slice in every language, in every town.

const PLACES := {"shark": "Sanbi", "home": "Sanbi", "craft": "Sanbi", "eat": "Sanbi", "styles": "Forway", "inn": "Freeish"}


func _ready() -> void:
	await get_tree().process_frame
	_pad = get_node("/root/PadInput")
	_sm = get_node("/root/SaveManager")
	_sm.save_path = "user://wheel_menus_save.json"
	AccessSettings.calm = true
	for s in [Vector2i(1280, 800), Vector2i(540, 960), Vector2i(960, 720)]:
		get_tree().root.size = s
		await _around(str(s))
	for s in [Vector2i(1280, 800), Vector2i(540, 960)]:
		get_tree().root.size = s
		await _restaurant(str(s))
		await _shark(str(s))
		await _home(str(s))
		await _craft(str(s))
		await _tailor(str(s))
		await _beds(str(s))
		await _beds_by_hand(str(s))
	await _ways_in()
	await _all_names()
	_pad.use("touch")
	for p in _sm.local_files():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	if _failures == 0:
		print("WHEEL MENUS OK")
	get_tree().quit(1 if _failures > 0 else 0)


## The wheel of `service` open in its town, as A on its pin opens it.
func _go(service: String, hand := "pad", town := "") -> WheelMenu:
	await _open_map(hand, town if town != "" else str(PLACES[service]))
	_sm.data.play.day = 11
	_sm.data.play.energy = 3
	Awake.slept(_sm.data)
	for d in _map.get_children():
		if d is RoadEventCard:   # a caravan's offer comes before anything else
			d.queue_free()
	_map._city.pick(maxi(_map._city.pins.find_custom(func(p): return str(p.service) == service), 0), true)
	await _frames(3)
	_map.open_service(service)
	await _frames(6)
	return _top()


func _top() -> WheelMenu:
	return TopPanel.find(get_tree()) as WheelMenu


func _dialog() -> WheelDialog:
	return TopPanel.find(get_tree()) as WheelDialog


## The stick at slice `id`, then A.
func _into(menu: WheelMenu, id: String) -> void:
	await _tilt(menu.wheel.way(menu.wheel.index(id)) * 0.95)
	await _tilt(Vector2.ZERO)
	await _press(JOY_BUTTON_A)
	await _frames(4)


func _around(what: String) -> void:
	for service in PLACES:
		var menu := await _go(service)
		if menu == null:
			_check(false, "%s: %s opens a wheel" % [what, service])
			continue
		var w := menu.wheel
		var spot: Vector2 = _map._city.pin_spot(service)
		var r := w.rim + RadialMenu.MARGIN
		_check(Rect2(Vector2.ZERO, w.size).grow(0.5).encloses(Rect2(w.centre - Vector2(r, r), Vector2(r, r) * 2.0)), "%s: %s's wheel is all on the screen" % [what, service])
		# Words beside it may push it off the pin, by as much as they need.
		_check((w.global_position + w.centre).distance_to(spot) <= r + maxf(w.spare.x, w.spare.y), "%s: near its pin (%s, %s)" % [what, w.global_position + w.centre, spot])
		_check(_focus() == w and w.at >= 0, "%s: with the selection on a slice (%s)" % [what, _focus()])
		var sign: Rect2 = menu._sign.get_global_rect()
		_check(not menu._sign.visible or get_viewport().get_visible_rect().grow(0.5).encloses(sign), "%s: its sign is on the screen (%s)" % [what, sign])
		var near := (w.global_position + w.centre).clamp(sign.position, sign.end)
		_check(not menu._sign.visible or near.distance_to(w.global_position + w.centre) >= w.rim, "%s: and off the wheel" % what)
		await _press(JOY_BUTTON_B)
		await _frames(4)
		_check(TopPanel.find(get_tree()) == null and _focus() == _map._city, "%s: B closes %s, back on the pin (%s)" % [what, service, _said_by(_focus())])


func _restaurant(what: String) -> void:
	var menu := await _go("eat")
	_check(str(menu.wheel.options[menu.wheel.at].id) == "here", "%s: hungry, the restaurant starts on Eat here" % what)
	await _into(menu, "here")
	_check(_dialog() != null and str(_focus().get_meta("eat", "")) != "", "%s: and its dialog on the first dish (%s)" % [what, _focus()])
	var dish := str(_focus().get_meta("eat", ""))
	var purse := int(_sm.data.pearls)
	await _press(JOY_BUTTON_A)
	await _frames(3)
	_check(int(_sm.data.pearls) < purse and int(menu._purse.amount) == int(_sm.data.pearls), "%s: A eats it, and the purse says so" % what)
	_check(_dialog() != null and str(_focus().get_meta("eat", "")) == dish, "%s: still open, on that dish (%s)" % [what, _focus()])
	await _press(JOY_BUTTON_B)
	await _frames(3)
	_check(_top() == menu and _focus() == menu.wheel and str(menu.wheel.options[menu.wheel.at].id) == "here", "%s: B is back on the slice" % what)
	await _into(menu, "away")
	_check(str(_focus().get_meta("take", "")) != "", "%s: Take away starts on its first dish" % what)
	_close_all()
	await _frames(3)
	_sm.data.play.energy = 999
	menu = RestaurantPanel.open(_map, "Sanbi")
	await _frames(4)
	_check(str(menu.wheel.options[menu.wheel.at].id) == "away", "%s: full of energy, he came for the road" % what)
	_close_all()
	await _frames(3)


func _shark(what: String) -> void:
	var menu := await _go("shark")
	await _into(menu, "loan")
	_check(_dialog() != null and _focus() == _dialog()._x, "%s: the loan starts on the X, never on signing (%s)" % [what, _focus()])
	await _press(JOY_BUTTON_A)
	await _frames(3)
	_check(_top() == menu and Loans.shark_total(_sm.data) == 0, "%s: so A twice borrows nothing" % what)
	await _into(menu, "gel")
	_check(_top() == menu and menu.note != "" and int(_sm.data.pearls) == 500, "%s: Fake Skin with no debt says why it's no use" % what)
	Loans.borrow_shark(_sm.data, menu._region, Loans.shark_amounts()[0])
	menu.refresh()
	await _frames(3)
	await _into(menu, "loan")
	_check(_focus() != null and _focus().has_meta("pad_start"), "%s: owing him, it starts on paying him back (%s)" % [what, _focus()])
	await _press(JOY_BUTTON_A)
	await _frames(3)
	_check(Loans.shark_total(_sm.data) == 0, "%s: which A does" % what)
	_check(_dialog() != null and _focus() == _dialog()._x, "%s: and then it's on the X, not on a new loan (%s)" % [what, _said_by(_focus())])
	_close_all()
	await _frames(3)


func _home(what: String) -> void:
	var menu := await _go("home")
	_check(str(menu.wheel.options[menu.wheel.at].id) == "itanema", "%s: home starts on Itanema" % what)
	_check(str(_pad.shortcut()[0]) == tr("Sleep"), "%s: X sleeps" % what)
	var seen := {}
	for i in menu.wheel.options.size():
		menu.wheel.pick(i)
		await _frames(1)
		seen[menu.wheel.middle] = true
	_check(seen.size() == 4, "%s: the middle shows each one (%d)" % [what, seen.size()])
	await _into(menu, "tank")
	_check(_dialog() != null and _focus().has_meta("tank_upgrade"), "%s: the tank, on the bigger one (%s)" % [what, _focus()])
	await _press(JOY_BUTTON_B)
	await _frames(3)
	await _into(menu, "bed")
	var beds := _top() as SleepMenu
	_check(beds != null and beds.level == SleepMenu.BEDS and not menu.visible, "%s: the bed opens the beds' wheel, in home's place" % what)
	_check(beds != null and beds.wheel.options.map(func(o): return str(o.id)) == ["home", "rest", "up"], "%s: his bed, a rest until dusk and the way back" % what)
	await _into(beds, "up")
	_check(_top() == menu and menu.visible and _focus() == menu.wheel and str(menu.wheel.options[menu.wheel.at].id) == "bed", "%s: Back is home again, on the bed (%s)" % [what, _focus()])
	_close_all()
	await _frames(3)


func _craft(what: String) -> void:
	await _open_map("pad")
	_sm.data.play.energy = 3
	var bag := Bags.backpack(_sm.data.play)
	for i in 2:
		var piece := bag.add_to_hand("junk_rubbery_vine", 0, Junk.catch_data(Junk.entry("junk_rubbery_vine"), 1, "Sanbi"))
		bag.place(piece, bag.first_fit(piece))
	_sm.data.play.backpack = bag.to_dict()
	_map.open_service("craft")
	await _frames(6)
	var menu := _top()
	var o: Dictionary = menu.wheel.options[menu.wheel.at]
	_check(str(o.id) == "sell" and str(o.count) == "1", "%s: two vines, so the bench starts where he can make something, with a 1 on it (%s)" % [what, o.id])
	await _press(JOY_BUTTON_A)
	await _frames(3)
	_check(str(_focus().get_meta("recipe", "")) == "braided_rope", "%s: and its dialog on Braided Rope (%s)" % [what, _focus()])
	await _press(JOY_BUTTON_A)
	await _frames(4)
	_check(menu._run != null and not menu.wheel.visible and not menu.dialog.visible, "%s: A plays its game, with the wheel out of the way" % what)
	_close_all()
	await _frames(3)


func _tailor(what: String) -> void:
	var menu := await _go("styles")
	_check(menu.wheel.options.size() == 6, "%s: Forway's tailor has a slice for each kind of look (%d)" % [what, menu.wheel.options.size()])
	await _into(menu, "minigames")
	var b := _focus()
	_check(_dialog() != null and _dialog().box.is_ancestor_of(b), "%s: its looks are in a dialog (%s)" % [what, b])
	var id := str(b.get_meta("pad_id", ""))
	_sm.data.pearls = 5000
	menu.refresh()
	await _frames(3)
	await _press(JOY_BUTTON_A)
	await _frames(3)
	_check(Styles.active(_sm.data, "minigames") == id, "%s: A puts it on (%s)" % [what, id])
	_check(_dialog() != null, "%s: and the dialog stays" % what)
	_close_all()
	await _frames(3)
	# One kind of look: no wheel to go through.
	menu = await _go("styles", "pad", "Sundeath")
	_check(_dialog() != null and TopPanel.find(get_tree()) == _dialog(), "%s: with one kind of look, its dialog at once" % what)
	await _press(JOY_BUTTON_B)
	await _frames(4)
	_check(TopPanel.find(get_tree()) == null, "%s: and B leaves the shop" % what)


func _beds(what: String) -> void:
	_night(false)
	var menu := await _go("inn")
	_check(menu.wheel.options.map(func(o): return str(o.id)) == ["bed", "rest", "tavern"], "%s: sleep by day: a bed, a rest, the tavern (%s)" % [what, menu.wheel.options.map(func(o): return o.id)])
	await _into(menu, "bed")
	_check(_top() == menu and menu.level == SleepMenu.BEDS, "%s: the bed is a wheel of its own" % what)
	_check(menu.wheel.options.size() == Inn.options(_sm.data).size() + 1 and str(menu.wheel.options.back().id) == "up", "%s: with every bed and the way back" % what)
	_check(_focus() == menu.wheel and str(menu.wheel.options[menu.wheel.at].id) != "up", "%s: on a bed" % what)
	var rooms := {}
	var signs := {}
	for i in menu.wheel.options.size() - 1:
		await _tilt(menu.wheel.way(i) * 0.95)
		if menu.wheel.middle is RoomArt:
			rooms[menu.wheel.middle] = true
		signs["".join(menu._said.get_children().map(func(l): return l.text))] = true
	await _tilt(Vector2.ZERO)
	_check(rooms.size() == menu.wheel.options.size() - 1, "%s: the middle shows each bed's room (%d)" % [what, rooms.size()])
	_check(signs.size() == rooms.size(), "%s: and the sign what it gives" % what)
	await _into(menu, "up")
	_check(_top() == menu and menu.level == "" and str(menu.wheel.options[menu.wheel.at].id) == "bed", "%s: Back is the first wheel, on the bed" % what)
	await _into(menu, "bed")
	await _press(JOY_BUTTON_B)
	await _frames(3)
	_check(_top() == menu and menu.level == "", "%s: and so does B" % what)
	# A bed he can't pay for.
	_sm.data.pearls = 0
	menu.enter(SleepMenu.BEDS)
	await _frames(3)
	var day := int(_sm.data.play.day)
	await _into(menu, "sapphire")
	_check(_top() == menu and int(_sm.data.play.day) == day and menu.note == tr("Not enough balls."), "%s: a bed he can't pay for says so" % what)
	_close_all()
	await _frames(3)


## A finger: the first tap shows the room, the second sleeps in it.
func _beds_by_hand(what: String) -> void:
	for hand in ["touch", "mouse"]:
		var menu := await _go("inn", hand)
		menu.enter(SleepMenu.BEDS)
		await _frames(4)
		var w := menu.wheel
		var taken := []
		w.chosen.disconnect(menu._chosen)
		w.chosen.connect(func(id): taken.append(id))
		var far := (w.hub + w.rim) / 2.0
		var i := w.index(Inn.ROUGH)
		var p := w.global_position + w.centre + w.way(i) * far
		if hand == "touch":
			_finger(p, true)
			_finger(p, false)
			await _frames(2)
			_check(taken.is_empty() and w.at == i, "%s, touch: a tap shows the bed (%s)" % [what, taken])
			_finger(p, true)
			_finger(p, false)
		else:
			_move(p)
			await _frames(2)
			_check(w.at == i, "%s, mouse: pointing shows the bed" % what)
			_click(p, MOUSE_BUTTON_LEFT)
		await _frames(2)
		_check(taken == [Inn.ROUGH], "%s, %s: then a press sleeps in it (%s)" % [what, hand, taken])
		_close_all()
		await _frames(3)


## From another screen the beds open over his town; asleep, a new day.
func _ways_in() -> void:
	await _open_map("pad", "Freeish")
	SleepMenu.reopen = SleepMenu.TAVERN
	await _load_map()
	await _frames(6)
	var menu := _top() as SleepMenu
	_check(menu != null and str(menu.wheel.options[menu.wheel.at].id) == "tavern", "back from the tavern, on the tavern")
	_check(SleepMenu.reopen == "", "once")
	if menu == null:
		return
	menu.enter(SleepMenu.BEDS)
	await _frames(3)
	var day := int(_sm.data.play.day)
	await _into(menu, Inn.ROUGH)
	await _frames(4)
	_check(int(_sm.data.play.day) == day + 1, "A on a bed sleeps in it: the next day")
	await _frames(4)


func _all_names() -> void:
	_pad.use("touch")
	_sm.data = _sm.default_data()
	_sm.data.pearls = 5000
	_sm.data.play.day = 11
	var opens := []
	var seen := {}
	for p in Travel.places():
		var at := str(p.id)
		_sm.data.location = at
		for make: Callable in [
				func(): return TailorMenu.open(self, at),
				func(): return RestaurantPanel.open(self, at),
				func(): return SleepMenu.open(self),
				func(): return SleepMenu.open(self, SleepMenu.BEDS),
				func(): return SharkMenu.open(self, at),
				func(): return CraftPanel.open(self),
				func(): return HomePanel.open(self)]:
			var menu: WheelMenu = make.call()
			var key := str(menu.wheel.options.map(func(o): return [o.name, o.get("price", 0)]))
			if not seen.has(key) and menu.wheel.options.size() > 1:
				seen[key] = true
				opens.append(func() -> WheelMenu:
					_sm.data.location = at
					return make.call())
			menu.free()
	print("  %d different wheels" % opens.size())
	await _names_fit(opens, "every slice")


func _said_by(c: Control) -> String:
	return "nothing" if c == null else "%s \"%s\"" % [c, c.get("text")]


func _night(on: bool) -> void:
	_sm.data.play.clock = 1290.0 if on else TimeKeeper.start()


func _close_all() -> void:
	for panel in get_tree().get_nodes_in_group("closes_on_back"):
		if is_instance_valid(panel):
			panel.queue_free()
