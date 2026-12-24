extends SceneTree
## Controllers, keyboards and the mouse (issue #520): what the player last
## used, focus for the menus, the fight box's virtual fingers, and the mouse
## helper (the CPU plays the other finger of a two-finger game).
##   godot --headless --path game -s res://tests/test_pad_input.gd
## Exits with code 1 on failure.

const DT := 1.0 / 60.0
const TWO_FINGERS := ["beat_notes", "crab_thieves", "net_sweep", "shadow_taps", "tap_tempo", "twin_drift"]

var _failures := 0
var _pad: Node


func _initialize() -> void:
	await process_frame
	_pad = root.get_node_or_null("PadInput")
	if _pad == null:
		_pad = load("res://scripts/autoload/pad_input.gd").new()
		_pad.name = "PadInput"
		root.add_child(_pad)
		await process_frame
	_kinds()
	_bindings()
	await _focus()
	_one_finger()
	_two_fingers()
	_back_to_touch()
	_mouse_helper()
	_split_play()
	_any_finger()
	_swapped_buttons()
	await _menus()
	await _pointer()
	_banner_fits()
	_remapping()
	_intro_glyphs()
	_any_device()
	_arrows()
	_crank()
	_face_notes()
	_aim_assist()
	_rumble()
	_today_fish_action()
	_no_hold()
	_easier()
	_own_buttons()
	_slingshot()
	_weed_buttons()
	_spear_cursor()
	_fixed_spot()
	_mouse_buttons()
	_mouse_venn()
	_two_sides()
	await _travel_reel()
	await _explain_focus()
	await _folder_tabs()
	await _test_folder_tab_names()
	_pad.fake = {}
	_pad.use("touch")
	if _failures == 0:
		print("All pad input tests passed.")
	quit(1 if _failures > 0 else 0)


## The travel reel on a controller (issues #816, #836): L2 and R2 turn it, A on it
## chooses the card in view, and the legend's A sits on that card.
func _travel_reel() -> void:
	_pad.use("pad")
	var reel := ReelPicker.new()
	reel.triggers = true
	reel.custom_minimum_size = Vector2(150, 0)
	reel.size = Vector2(150, 60)
	root.add_child(reel)
	var cards := []
	for i in 3:
		var l := Label.new()
		l.text = "Way %d" % i
		cards.append(l)
	reel.set_cards(cards, 0)
	await process_frame
	reel.grab_focus()
	var chose := [-1]
	reel.chosen.connect(func(i: int): chose[0] = i)
	var lb := InputEventJoypadButton.new()
	lb.button_index = JOY_BUTTON_RIGHT_SHOULDER
	lb.pressed = true
	reel._input(lb)
	_check(reel.index == 0, "reel: R1 no longer turns it (the triggers do, #836)")
	var pull := func(axis: int):
		for v in [1.0, 0.0]:
			var m := InputEventJoypadMotion.new()
			m.axis = axis
			m.axis_value = v
			reel._input(m)
	var half := InputEventJoypadMotion.new()
	half.axis = JOY_AXIS_TRIGGER_RIGHT
	for v in [0.6, 0.9, 1.0]:
		half.axis_value = v
		reel._input(half)
	_check(reel.index == 1, "reel: R2 turns it to the next way, once a pull however far it goes")
	half.axis_value = 0.0
	reel._input(half)
	pull.call(JOY_AXIS_TRIGGER_LEFT)
	pull.call(JOY_AXIS_TRIGGER_LEFT)
	_check(reel.index == 0, "reel: L2 turns it back, and stops at the first")
	_check(reel._prev.icon != null and reel._prev.text == "", "reel: L2 and R2 glyphs in place of the arrows")
	var a := InputEventJoypadButton.new()
	a.button_index = JOY_BUTTON_A
	a.pressed = true
	_pad._input(a)
	_check(chose[0] == 0, "reel: A on it chooses the way in view")
	var spot: Vector2 = load("res://scripts/autoload/prompts.gd").select_spot(reel, Vector2(9, 9))
	_check(reel._window.get_global_rect().grow(2).has_point(spot), "reel: the legend's A sits on the card in view")
	_pad.use("touch")
	_check(reel._prev.icon == null and reel._prev.text == "‹", "reel: back to touch, the arrows come back")
	reel.free()


## A control that explains itself but isn't a button shows a focus frame
## (issue #816: the route line took focus with nothing to show for it).
func _explain_focus() -> void:
	_pad.use("pad")
	var row := HBoxContainer.new()
	var l := Label.new()
	l.text = "Sanbi > Blood"
	row.add_child(l)
	root.add_child(row)
	Explain.attach(row, "The way there", "Sanbi, Blood")
	await process_frame
	_check(row.focus_mode == Control.FOCUS_ALL, "explained row: a controller can focus it")
	_check(row.draw.is_connected((row.get_meta(Explain.META) as Explain)._draw_focus), "explained row: it draws a focus frame")
	_pad.use("touch")
	row.free()


## Tabs on one panel (issue #820, the Forway embassy): a tap or L1/R1 picks
## a tab, and `changed` says which.
func _folder_tabs() -> void:
	_pad.use("pad")
	var tabs := FolderTabs.new()
	root.add_child(tabs)
	tabs.set_tabs([{"text": "Loan"}, {"text": "Store"}, {"text": "Junk"}], 0)
	await process_frame
	var got := [-1]
	tabs.changed.connect(func(i: int): got[0] = i)
	var r1 := InputEventJoypadButton.new()
	r1.button_index = JOY_BUTTON_RIGHT_SHOULDER
	r1.pressed = true
	tabs._input(r1)
	_check(tabs.selected == 1 and got[0] == 1, "folder tabs: R1 picks the next tab")
	tabs.tab_button(2).pressed.emit()
	_check(tabs.selected == 2 and got[0] == 2, "folder tabs: a tap picks a tab")
	tabs._input(r1)
	_check(tabs.selected == 2, "folder tabs: R1 stops at the last")
	_pad.use("touch")
	tabs.free()


func _kinds() -> void:
	var t := InputEventScreenTouch.new()
	t.pressed = true
	t.device = InputEvent.DEVICE_ID_EMULATION
	_pad._input(t)
	_check(_pad.kind == "mouse" and _pad.uses_mouse(), "a touch made by the mouse (device -1) is the mouse")
	t.device = 0
	_pad._input(t)
	_check(_pad.kind == "touch", "a real touch is touch")
	var b := InputEventJoypadButton.new()
	b.button_index = JOY_BUTTON_X
	b.pressed = true
	_pad._input(b)
	_check(_pad.kind == "pad" and _pad.uses_buttons(), "a controller button is the pad")
	var k := InputEventKey.new()
	k.physical_keycode = KEY_W
	k.pressed = true
	_pad._input(k)
	_check(_pad.kind == "keys" and _pad.uses_buttons(), "a key is the keyboard")


func _bindings() -> void:
	for action in ["finger_1", "finger_2"]:
		_check(InputMap.has_action(action), "%s is an action" % action)
	var a := InputEventJoypadButton.new()
	a.button_index = JOY_BUTTON_A
	a.pressed = true
	_check(a.is_action("ui_accept") and a.is_action("finger_1"), "A presses a button, and finger 1 in a fight")
	var b := InputEventJoypadButton.new()
	b.button_index = JOY_BUTTON_B
	b.pressed = true
	_check(b.is_action("ui_cancel"), "B is back")
	var rt := InputEventJoypadMotion.new()
	rt.axis = JOY_AXIS_TRIGGER_RIGHT
	rt.axis_value = 1.0
	_check(rt.is_action("finger_2"), "the right trigger puts finger 2 down")


## Touch players never see focus; a controller or keyboard gets it on every button.
func _focus() -> void:
	var box := VBoxContainer.new()
	var one := UiParts.button("One", func(): pass)
	var two := UiParts.button("Two", func(): pass)
	box.add_child(one)
	box.add_child(two)
	root.add_child(box)
	_pad.use("touch")
	_check(one.focus_mode == Control.FOCUS_NONE, "with touch, a button takes no focus")
	_pad.use("pad")
	_check(one.focus_mode == Control.FOCUS_ALL and two.focus_mode == Control.FOCUS_ALL, "with a controller, every button can take focus")
	_check(_pad._first_focusable(box) == one, "the first button is the one to focus")
	var late := UiParts.button("Late", func(): pass)
	box.add_child(late)
	await process_frame
	_check(late.focus_mode == Control.FOCUS_ALL, "a button made while the controller is in use can take focus")
	_pad.use("touch")
	_check(one.focus_mode == Control.FOCUS_NONE and late.focus_mode == Control.FOCUS_NONE, "back to touch, focus goes again")
	box.free()


func _stage(mode_id: String) -> FightStage:
	var stage := FightStage.new()
	stage.size = Vector2(180, 274)
	root.add_child(stage)
	stage.play(FightCatalog.create(mode_id, stage.pad_side(), {"seed": 1}, 0.5))
	return stage


func _run(stage: FightStage, seconds: float) -> void:
	for i in int(seconds / DT):
		stage._process(DT)


func _one_finger() -> void:
	_pad.use("pad")
	_pad.aim_assist = false
	var stage := _stage("slide_guide")
	_pad.fake = {"stick1": Vector2.ZERO, "stick2": Vector2.ZERO, "down1": false, "down2": false}
	_run(stage, 0.1)
	var home: Vector2 = stage.cursors().get(1, Vector2(-1, -1))
	_check(home.distance_to(Vector2(stage.pad_side(), stage.pad_side()) / 2.0) < 1.0, "a one-finger game's cursor starts in the middle")
	_pad.fake.stick2 = Vector2(1, 0)
	_run(stage, 0.2)
	_check(stage.cursors()[1].x > home.x + 10.0, "either stick moves the one finger")
	_pad.fake.stick2 = Vector2.ZERO
	_pad.fake.down2 = true
	_run(stage, 0.1)
	_check(stage.fingers_left_to_right() == [FightStage.PAD_FINGER], "any finger button puts it down")
	_pad.fake.stick1 = Vector2(0, -1)
	var before: Vector2 = stage.cursors()[1]
	_run(stage, 0.3)
	_check(stage.cursors()[1].y < before.y - 10.0, "held down, it moves with the stick")
	_run(stage, 2.0)
	_check(stage.cursors()[1].y >= 1.0, "it stays on the pad")
	_pad.fake.down2 = false
	_run(stage, 0.1)
	_check(stage.fingers_left_to_right().is_empty(), "letting go lifts it")
	_pad.fake = {}
	_pad.aim_assist = true
	stage.free()


## A game played on arrows (Wake Trail, #588): the stick or d-pad (or the
## arrow keys) holds down the arrow it points at; no cursor.
func _arrows() -> void:
	_pad.use("pad")
	var stage := _stage("wake_trail")
	_pad.fake = {"stick1": Vector2.ZERO, "stick2": Vector2.ZERO, "down1": false, "down2": false}
	_run(stage, 0.1)
	_check(stage.cursors().is_empty(), "arrows: no cursor on the box")
	_pad.fake.stick1 = Vector2(0, -1)
	_run(stage, 0.1)
	_check(stage.mode.held_arrow() == Vector2.UP, "arrows: the stick up holds the up arrow")
	_pad.fake.stick1 = Vector2(0.9, 0.2)
	_run(stage, 0.1)
	_check(stage.mode.held_arrow() == Vector2.RIGHT, "arrows: mostly right is the right arrow")
	_pad.fake.stick1 = Vector2.ZERO
	_run(stage, 0.1)
	_check(stage.mode.held_arrow() == Vector2.ZERO and stage.fingers_left_to_right().is_empty(), "arrows: let go and it lifts")
	_pad.fake = {}
	stage.free()


## Reel Spin on a controller (#590): the stick itself is the crank.
func _crank() -> void:
	_pad.use("pad")
	var stage := _stage("reel_spin")
	_pad.fake = {"stick1": Vector2.ZERO, "stick2": Vector2.ZERO, "down1": false, "down2": false}
	var a := 0.0
	for i in 90:
		a += TAU * 1.2 * DT
		_pad.fake.stick1 = Vector2.from_angle(a)
		stage._process(DT)
	_check(stage.cursors().is_empty() and stage.mode.spin > 0.3, "crank: turning the stick round winds the reel, no cursor (spin %.2f)" % stage.mode.spin)
	_pad.fake.stick1 = Vector2.ZERO
	_run(stage, 0.1)
	_check(stage.fingers_left_to_right().is_empty(), "crank: let go and it eases off")
	_pad.fake = {}
	stage.free()


## Beat Notes on a controller (#590, like Project Diva): each circle is a face
## button; pressing it as the ring closes hits the circle, wherever it is.
func _face_notes() -> void:
	_pad.use("pad")
	var stage := _stage("beat_notes")
	_pad.fake = {"stick1": Vector2.ZERO, "stick2": Vector2.ZERO, "down1": false, "down2": false}
	var m = stage.mode
	var n: Dictionary = {}
	for i in 600:
		stage._process(DT)
		n = m.next_note()
		if not n.is_empty() and n.kind == "tap" and m._now() >= n.t - 0.01:
			break
	_check(m.on_buttons and m.face_buttons(), "face notes: the circles show face buttons on a controller")
	var b: int = m.button_for(int(n.number))
	var other: int = PadInput.FACE[(PadInput.FACE.find(b) + 1) % 4]
	_pad.fake["face%d" % other] = true
	stage._process(DT)
	_check(m.streak == 0, "face notes: the wrong button hits nothing")
	_pad.fake["face%d" % other] = false
	_pad.fake["face%d" % b] = true
	stage._process(DT)
	_check(m.streak == 1, "face notes: its own button, on the beat, hits it")
	_pad.fake["face%d" % b] = false
	_run(stage, 0.1)
	_check(stage.fingers_left_to_right().is_empty(), "face notes: let go and the finger lifts")
	_pad.fake = {}
	stage.free()


## Aim assist (#590): a cursor near Slide Guide's target is drawn onto it;
## off, it stays where the stick left it.
## Rumble (chapter 16, step 7): only for whoever is on a controller, only with
## the setting on, pulse by pulse, on the controller used last.
func _rumble() -> void:
	for id in ["bite", "snap", "catch"]:
		_check(not Rumble.pulses(id).is_empty(), "%s has a rumble" % id)
		var seconds := 0.0
		for p in Rumble.pulses(id):
			seconds += float(p.seconds)
			_check(float(p.weak) <= 1.0 and float(p.strong) <= 1.0, "%s stays in the motors' range" % id)
		_check(seconds <= 0.6, "%s is short (%.2f s)" % [id, seconds])
	_pad.buzzed.clear()
	for how in ["touch", "mouse", "keys"]:
		_pad.use(how)
		_pad.buzz("bite")
	_check(_pad.buzzed.is_empty(), "touch, a mouse and keys never rumble")
	_pad.use("pad")
	_check(_pad.rumble, "on by default")
	_pad.rumble = false
	_pad.buzz("bite")
	_check(_pad.buzzed.is_empty(), "off means off")
	_pad.rumble = true
	_pad.buzz("bite")
	_check(_pad.buzzed == ["bite"] and _pad._pulses.size() == Rumble.pulses("bite").size(), "on a controller it plays")
	_pad._play_pulses(0.0)
	_pad._play_pulses(0.05)
	_check(_pad._pulses.size() == Rumble.pulses("bite").size() - 1, "one pulse at a time")
	_pad.buzz("catch")
	_check(_pad._pulses.size() == Rumble.pulses("catch").size(), "a new one takes over")
	for i in 100:
		_pad._play_pulses(0.02)
	_check(_pad._pulses.is_empty(), "and it ends")
	var e := InputEventJoypadButton.new()
	e.device = 3
	e.button_index = JOY_BUTTON_X
	e.pressed = true
	_pad._input(e)
	_check(_pad._last_device == 3, "it shakes the controller used last")
	_pad._last_device = 0
	var js := Rumble.web_script(1, 0.4, 0.7, 0.14)
	_check(js.contains("getGamepads()[1]") and js.contains("duration: 140") and js.contains("weakMagnitude: 0.40"), "a browser is asked with the same numbers")


func _aim_assist() -> void:
	# A resting stick gets no help (#612): the assist coaches, it doesn't play.
	_pad.use("pad")
	_pad.aim_assist = true
	var still := _stage("slide_guide")
	_pad.fake = {"stick1": Vector2.ZERO, "stick2": Vector2.ZERO, "down1": true, "down2": false}
	_run(still, 0.05)
	var t0: Vector2 = still.mode.target()
	still._cursor[1] = t0 + Vector2(still.pad_side() * 0.15, 0.0)
	var at0: Vector2 = still._cursor[1]
	_run(still, 0.15)
	_check((still._cursor[1] as Vector2).distance_to(at0) < 0.01, "aim assist: a resting stick isn't moved")
	_pad.fake = {}
	still.free()
	# Pushed towards the target, it gets there sooner with the assist on.
	var reached := {}
	for on in [true, false]:
		_pad.aim_assist = on
		var stage := _stage("slide_guide")
		stage.mode.tuning["speed"] = 0.0
		_pad.fake = {"stick1": Vector2.ZERO, "stick2": Vector2.ZERO, "down1": true, "down2": false}
		_run(stage, 0.05)
		var target: Vector2 = stage.mode.target()
		stage._cursor[1] = target + Vector2(stage.pad_side() * 0.2, 0.0)
		_pad.fake.stick1 = Vector2(-0.3, 0.0)
		_run(stage, 0.2)
		reached[on] = (stage._cursor[1] as Vector2).distance_to(stage.mode.target())
		_pad.fake = {}
		stage.free()
	_check(reached[true] < reached[false] and reached[false] - reached[true] < stage_side_fraction(0.05), "aim assist: a push towards the target gets a nudge, not a snap (%.1f vs %.1f)" % [reached[true], reached[false]])
	_pad.aim_assist = true


func stage_side_fraction(f: float) -> float:
	return 274.0 * f


## Twin Drift (#590): both sticks play with no button held.
func _no_hold() -> void:
	_pad.use("pad")
	var stage := _stage("twin_drift")
	_pad.fake = {"stick1": Vector2.ZERO, "stick2": Vector2.ZERO, "down1": false, "down2": false}
	_run(stage, 0.1)
	_check(stage.fingers_left_to_right().size() == 2, "no hold: Twin Drift's two cursors play without a button")
	_pad.fake = {}
	stage.free()


## Slide Guide plays a point easier on a controller, and back on touch (#590).
func _easier() -> void:
	_pad.use("touch")
	var stage := _stage("slide_guide")
	_run(stage, 0.05)
	var base: float = stage.mode.difficulty
	_pad.use("pad")
	_pad.fake = {"stick1": Vector2.ZERO, "stick2": Vector2.ZERO, "down1": false, "down2": false}
	_run(stage, 0.05)
	_check(is_equal_approx(stage.mode.difficulty, maxf(0.0, base - 0.1)), "easier: a point easier on a controller (%.2f -> %.2f)" % [base, stage.mode.difficulty])
	_pad.use("touch")
	_run(stage, 0.05)
	_check(is_equal_approx(stage.mode.difficulty, base), "easier: back to its own on touch")
	_pad.fake = {}
	stage.free()


## River Run on its own buttons (#592): R1 a lane right, A a jump, through
## the stage, with no cursor.
func _own_buttons() -> void:
	_pad.use("pad")
	var stage := _stage("river_run")
	_pad.fake = {"stick1": Vector2.ZERO, "stick2": Vector2.ZERO, "down1": false, "down2": false}
	_run(stage, 0.1)
	var start: int = stage.mode.lane
	_pad.fake["button%d" % JOY_BUTTON_RIGHT_SHOULDER] = true
	_run(stage, 0.1)
	_check(stage.mode.lane == start + 1 and stage.cursors().is_empty(), "own buttons: R1 moves River Run a lane right, no cursor")
	_pad.fake["button%d" % JOY_BUTTON_RIGHT_SHOULDER] = false
	_pad.fake["button%d" % JOY_BUTTON_A] = true
	_run(stage, 0.05)
	_check(stage.mode._air > 0.0, "own buttons: A jumps")
	_check(stage.finger_glyphs(1).size() == 3, "own buttons: the intro card shows L1, R1 and A")
	_pad.fake = {}
	stage.free()


## Slingshot Cast (chapter 16, step 7): the stick pulls the band back, A lets
## fly; a stick let go only eases it; a d-pad walks the pouch and it stays.
func _slingshot() -> void:
	_pad.use("pad")
	var stage := _stage("slingshot_cast")
	var m: FightMode = stage.mode
	var a := "button%d" % JOY_BUTTON_A
	_pad.fake = {"stick1": Vector2.ZERO, "stick2": Vector2.ZERO, "down1": false, "down2": false, a: false}
	_run(stage, 0.1)
	_check(stage.cursors().is_empty(), "slingshot: no cursor")
	_check(stage.finger_glyphs(1).size() == 2, "slingshot: the card shows the stick and A")
	_pad.fake[a] = true
	_run(stage, 0.05)
	_check(not m.flying, "slingshot: A with a slack band does nothing")
	_pad.fake[a] = false
	for want: Vector2 in [Vector2(-0.3, 0.2), Vector2(-0.61, 0.58)]:   # as a stick gets there
		_pad.fake.stick1 = want
		_run(stage, 0.1)
	_check(m.pulling and is_equal_approx(m.drag.length(), want_len(m, Vector2(-0.61, 0.58))), "slingshot: the band follows the stick (%.1f)" % m.drag.length())
	_pad.fake.stick1 = Vector2.ZERO
	_run(stage, 0.3)
	_check(not m.pulling and not m.flying, "slingshot: the stick let go eases the band, nothing flies")
	# A pull worked out for the fish, let go with A: it lands on it.
	var hits := 0
	for i in 6:
		_pad.fake.stick1 = Vector2(-0.2, 0.31)
		_run(stage, 0.05)
		var pull: Vector2 = (m.anchor() + Vector2(m.wind, 0) - m.target) / m.num("reach", 1.6)
		_pad.fake.stick1 = m.iso(pull).normalized() * pull.length() * m.ISO / m.max_drag()
		_run(stage, 0.4)
		_pad.fake[a] = true
		_run(stage, 0.05)
		_check(m.flying, "slingshot: A lets fly")
		_pad.fake[a] = false
		_pad.fake.stick1 = Vector2.ZERO
		if m._land.distance_to(m.target) < 2.0:
			hits += 1
		_run(stage, 1.0)
	_check(hits == 6, "slingshot: it lands where the stick aimed (%d of 6)" % hits)
	# The d-pad: all or nothing, so it walks the pouch, which stays put.
	_pad.fake.stick1 = Vector2.DOWN
	_run(stage, 0.4)
	var half: float = m.drag.length() / m.max_drag()
	_check(half > 0.35 and half < 0.65, "slingshot: half a walk down is half a pull (%.2f)" % half)
	_pad.fake.stick1 = Vector2.ZERO
	_run(stage, 0.1)
	_check(is_equal_approx(m.drag.length() / m.max_drag(), half), "slingshot: the d-pad let go, the pouch stays")
	_pad.fake.stick1 = Vector2.LEFT
	_run(stage, 0.2)
	_check(m.drag.x < -1.0 and m.drag.y > 1.0, "slingshot: then left, from there")
	_pad.fake[a] = true
	_run(stage, 0.05)
	_check(m.flying, "slingshot: and A lets fly")
	_pad.fake = {}
	stage.free()


func want_len(m: FightMode, stick: Vector2) -> float:
	return minf(stick.length(), 1.0) * m.max_drag()


## Weed Cut (chapter 16, step 7): a face button on each strand cuts it.
func _weed_buttons() -> void:
	_pad.use("pad")
	var stage := _stage("weed_cut")
	var m: FightMode = stage.mode
	_pad.fake = {"stick1": Vector2.ZERO, "stick2": Vector2.ZERO, "down1": false, "down2": false}
	for b in PadInput.FACE:
		_pad.fake["button%d" % b] = false
	_run(stage, 0.1)
	_check(stage.cursors().is_empty(), "weed cut: no cursor")
	var buttons: Array = m.pad_buttons()
	_check(buttons.size() == m.strands.size() and m.strands.all(func(r): return buttons.has(int(r.button))), "weed cut: a button for each strand")
	var by_x: Array = m.strands.duplicate()
	by_x.sort_custom(func(a, b): return a.anchor.x < b.anchor.x)
	_check(int(by_x[0].button) == JOY_BUTTON_X and int(by_x[-1].button) == JOY_BUTTON_B, "weed cut: X on the left one, B on the right one")
	_pad.fake["button%d" % JOY_BUTTON_X] = true
	_run(stage, 0.05)
	_check(by_x[0].cut and not by_x[-1].cut, "weed cut: X cuts the left one only")
	_pad.fake["button%d" % JOY_BUTTON_B] = true   # with X still held
	_run(stage, 0.05)
	_check(by_x[-1].cut, "weed cut: B cuts the right one, X still down")
	_check(m.pad_lesson([{"at": Vector2.ZERO, "down": false}]).lit.is_empty(), "weed cut: the lesson lights nothing with the hand up")
	_pad.fake = {}
	stage.free()


## Glow Spear (chapter 16, step 7): a cursor twice as fast, a point easier.
func _spear_cursor() -> void:
	_pad.use("pad")
	var far := {}
	for id in ["glow_spear", "net_sweep"]:
		var stage := _stage(id)
		var hard: float = stage.mode.difficulty
		_pad.fake = {"stick1": Vector2(1, 0), "stick2": Vector2.ZERO, "down1": false, "down2": false}
		_run(stage, 0.05)
		var from: float = stage.cursors()[1].x
		_run(stage, 0.1)
		far[id] = stage.cursors()[1].x - from
		if id == "glow_spear":
			_check(is_equal_approx(stage.mode.difficulty, maxf(hard - 0.1, 0.0)) and stage.mode.difficulty < hard, "glow spear: a point easier on a controller (%.2f from %.2f)" % [stage.mode.difficulty, hard])
		_pad.fake = {}
		stage.free()
	_check(is_equal_approx(PadPlay.cursor_speed("glow_spear"), 2.0) and is_equal_approx(PadPlay.cursor_speed("net_sweep"), 1.0), "glow spear: its cursor is twice as fast")
	_check(far.glow_spear > far.net_sweep * 1.7, "glow spear: and moves that much further (%.1f, %.1f)" % [far.glow_spear, far.net_sweep])


## The fixed-spot games (#600): no cursor; A presses where the player is
## fixed (Harpoon Swing: its Launch harpoon button since #614), and a mouse
## click lands there too.
func _fixed_spot() -> void:
	_pad.use("pad")
	var stage := _stage("harpoon_swing")
	_pad.fake = {"stick1": Vector2(1, 0), "stick2": Vector2.ZERO, "down1": false, "down2": false}
	_run(stage, 0.2)
	_check(stage.cursors().is_empty(), "fixed spot: no cursor to move")
	_pad.fake.down1 = true
	_run(stage, 0.05)
	var at: Vector2 = stage._touches.get(FightStage.PAD_FINGER, Vector2.INF)
	_check(at.distance_to(stage.box_rect().position + stage.mode.button().get_center()) < 3.0, "fixed spot: A presses Harpoon Swing's Launch harpoon")
	_pad.fake.down1 = false
	_run(stage, 0.05)
	stage.free()
	_pad.use("mouse")
	var cast := _stage("cast_length")
	_run(cast, 0.05)
	cast._press(0, cast.box_rect().position + Vector2(5, 5), true)
	_check((cast._touches[0] as Vector2).distance_to(cast.fixed_spot()) < 0.5, "fixed spot: a mouse click lands on Cast Length's rod")
	cast._press(0, cast.box_rect().position + Vector2(5, 5), false)
	_pad.fake = {}
	_pad.use("pad")
	cast.free()


## Tap Tempo on a mouse (#604): the left click plays the centre, the right
## click the edge, wherever the pointer is; no CPU second finger.
func _mouse_buttons() -> void:
	_pad.use("mouse")
	var stage := _stage("tap_tempo")
	_run(stage, 0.05)
	_check(not stage.helper_on(), "mouse buttons: no helper in Tap Tempo")
	var m = stage.mode
	stage._press(0, stage.box_rect().position + Vector2(3, 3), true)
	var left: Vector2 = stage._to_pad(stage._touches[0])
	_check(m.region(left) == m.Kind.CENTER, "mouse buttons: a left click anywhere plays the centre")
	stage._press(0, stage.box_rect().position + Vector2(3, 3), false)
	var right := InputEventMouseButton.new()
	right.button_index = MOUSE_BUTTON_RIGHT
	right.pressed = true
	right.position = stage.global_position + Vector2(5, 5)
	stage._input(right)
	_check(stage._touches.has(FightStage.MOUSE_RIGHT) and m.region(stage._to_pad(stage._touches[FightStage.MOUSE_RIGHT])) == m.Kind.EDGE, "mouse buttons: a right click anywhere plays the edge")
	right = right.duplicate()
	right.pressed = false
	stage._input(right)
	_check(not stage._touches.has(FightStage.MOUSE_RIGHT), "mouse buttons: letting go lifts it")
	_pad.use("pad")
	stage.free()


## Tap Tempo on a controller (#1059): L1 plays L and R1 plays R wherever the
## stick points, the card and the drum show those two, and a remap changes them.
func _two_sides() -> void:
	_pad.reset_controls()
	_pad.use("pad")
	var stage := _stage("tap_tempo")
	var m = stage.mode
	_pad.fake = {"stick1": Vector2(1, 1), "stick2": Vector2(-1, 0), "down1": false, "down2": false}
	_run(stage, 0.3)
	_check(stage.cursors().is_empty(), "two sides: no cursor for a stick to move off the drum")
	_pad.fake.down1 = true
	_run(stage, 0.05)
	_check(m.region(stage._to_pad(stage._touches[FightStage.PAD_FINGER])) == m.Kind.CENTER, "two sides: finger 1 plays L")
	_pad.fake.down2 = true
	_run(stage, 0.05)
	_check(m.region(stage._to_pad(stage._touches[FightStage.PAD_FINGER + 1])) == m.Kind.EDGE and stage._pad_touches.size() == 2, "two sides: finger 2 plays R, both at once")
	_pad.fake.down1 = false
	_pad.fake.down2 = false
	_run(stage, 0.05)
	_check(stage._pad_touches.is_empty(), "two sides: letting go lifts them")
	var shows := func(n: int, input: Variant) -> bool:
		var g: Array = stage.finger_glyphs(n)
		return g.size() == 1 and g[0].get_image().get_data() == ButtonGlyph.draw(input, ButtonGlyph.style()).get_data()
	_check(shows.call(1, ["button", JOY_BUTTON_LEFT_SHOULDER]) and shows.call(2, ["button", JOY_BUTTON_RIGHT_SHOULDER]), "two sides: the card shows L1 and R1, not A")
	_pad.remap("finger_1", "pad", ["button", JOY_BUTTON_X])
	_check(shows.call(1, ["button", JOY_BUTTON_X]), "two sides: a remapped finger shows its own button")
	_pad.use("keys")
	_check(shows.call(1, KEY_Q) and shows.call(2, KEY_E), "two sides: Q and E on keys")
	_pad.remap("finger_2", "key", KEY_M)
	_check(shows.call(2, KEY_M) and _pad.side_key(2) == KEY_NONE, "two sides: or the player's own key")
	_pad.remap("finger_1", "key", KEY_E)
	_check(shows.call(1, KEY_E), "two sides: E given to the left plays only the left")
	_pad.reset_controls()
	_pad.fake = {}
	_pad.use("pad")
	stage.free()


## Tap Tempo on a mouse draws L and R circles, not the drum (#682): the left
## click lands in L (the centre), the right in R (the edge).
func _mouse_venn() -> void:
	_pad.use("mouse")
	var stage := _stage("tap_tempo")
	_run(stage, 0.05)
	var m = stage.mode
	_check(m.on_mouse, "Venn: the mode knows a mouse plays it")
	var l: Vector2 = m.mouse_spots()[MOUSE_BUTTON_LEFT]
	var r: Vector2 = m.mouse_spots()[MOUSE_BUTTON_RIGHT]
	_check(l.distance_to(m.venn_left()) < m.venn_radius() and l.distance_to(m.venn_right()) > m.venn_radius(), "Venn: the left click lands in L, outside R")
	_check(r.distance_to(m.venn_right()) < m.venn_radius() and r.distance_to(m.venn_left()) > m.venn_radius(), "Venn: the right click lands in R, outside L")
	_check(m.region(l) == m.Kind.CENTER and m.region(r) == m.Kind.EDGE, "Venn: L plays the centre's notes, R the edge's")
	_pad.use("pad")
	stage.free()


func _two_fingers() -> void:
	_pad.use("pad")
	_pad.aim_assist = false   # the sticks alone here (aim assist is _aim_assist's)
	var stage := _stage("twin_drift")
	_pad.fake = {"stick1": Vector2.ZERO, "stick2": Vector2.ZERO, "down1": true, "down2": true}
	_run(stage, 0.1)
	var c: Dictionary = stage.cursors()
	_check(c.size() == 2 and c[1].x < c[2].x, "a two-finger game has two cursors, finger 1 on the left")
	_check(stage.fingers_left_to_right() == [FightStage.PAD_FINGER, FightStage.PAD_FINGER + 1], "both buttons put both fingers down")
	_pad.fake.stick2 = Vector2(0, 1)
	var left: Vector2 = c[1]
	_run(stage, 0.3)
	_check(stage.cursors()[1] == left and stage.cursors()[2].y > c[2].y + 10.0, "the right stick moves only finger 2")
	_pad.fake = {}
	_pad.aim_assist = true
	stage.free()


func _back_to_touch() -> void:
	_pad.use("pad")
	var stage := _stage("slide_guide")
	_pad.fake = {"stick1": Vector2.ZERO, "down1": true}
	_run(stage, 0.1)
	_check(not stage.fingers_left_to_right().is_empty(), "the pad's finger is down")
	_pad.fake = {}
	_pad.use("touch")
	_run(stage, 0.1)
	_check(stage.fingers_left_to_right().is_empty() and stage.cursors().is_empty(), "touching again lifts the pad's finger and hides the cursors")
	stage.free()


## With a mouse, the CPU plays the other half of a two-finger game.
func _mouse_helper() -> void:
	_pad.use("mouse")
	var one := _stage("slide_guide")
	_check(not one.helper_on(), "a one-finger game has no helper")
	one.free()
	for id in TWO_FINGERS:
		var stage := _stage(id)
		if PadPlay.no_helper(id):
			# #600: Crab Thieves, Net Sweep and Shadow Taps play alone.
			_check(not stage.helper_on(), "%s: no helper (the mouse plays alone)" % id)
			stage.free()
			continue
		_check(stage.helper_on(), "%s: the mouse gets a helper" % id)
		stage._mouse_at = Vector2(5.0, 60.0)
		var seen := 0
		for i in int(6.0 / DT):
			stage._process(DT)
			if stage._helper != null:
				for index in stage._helper.fingers:
					seen += 1
					_check(int(index) >= FightStage.HELPER_FINGER, "%s: the helper's touches don't take the mouse's index" % id)
		_check(stage._helper != null and stage._helper.share == "second" and stage._helper.index_offset == FightStage.HELPER_FINGER, "%s: the helper plays the second finger" % id)
		print("  helper %s: %d finger-frames" % [id, seen])
		stage.free()
	_pad.use("touch")


## Sharing a two-finger game: a stand-in person plays every first finger,
## the helper every second one (one autoplay feeds both). The fish still
## lands.
func _split_play() -> void:
	for id in TWO_FINGERS:
		var caught := 0
		for seed in [101, 102, 103]:
			var mode := FightCatalog.create(id, 120.0, {"seed": seed}, 0.5)
			var person := CpuPlayer.new(mode, 10.0, seed)
			person.share = "first"
			var helper := CpuPlayer.new(mode, 10.0, seed + 7)
			helper.share = "second"
			helper.index_offset = FightStage.HELPER_FINGER
			person.person_at = func() -> Vector2: return person.last_at
			helper.person_at = person.person_at
			var meter := BotStress.FISH_START
			var t := 0.0
			while t < BotStress.FISH_TIME and meter > 0.0 and meter < 1.0:
				var input: Dictionary = mode.autoplay(DT)
				meter += person.play_input(DT, input.duplicate(true))
				meter += helper.play_input(DT, input.duplicate(true))
				var fingers := {}
				fingers.merge(person.fingers)
				fingers.merge(helper.fingers)
				meter += mode.step(DT, fingers)
				mode.sounds.clear()
				meter = clampf(meter, 0.0, 1.0)
				t += DT
			if meter >= 1.0:
				caught += 1
		print("  shared %s: %d / 3" % [id, caught])
		_check(caught >= 2, "%s: the person and the helper together land the fish (%d of 3)" % [id, caught])


## A game plays the same whatever its finger's number is: a controller's
## virtual fingers and the mouse helper's aren't number 0 (Slingshot Cast and
## Weed Cut only listened to 0, so they couldn't be won on a controller).
func _any_finger() -> void:
	for e in FightCatalog.entries():
		var id := str(e.id)
		var meters := []
		for offset in [0, 100]:
			var mode := FightCatalog.create(id, 120.0, {"seed": 11}, 0.3)
			var cpu := CpuPlayer.new(mode, 10.0, 11)
			cpu.index_offset = offset
			var gained := 0.0
			for i in 600:
				gained += cpu.play(DT)
				gained += mode.step(DT, cpu.fingers)
				mode.sounds.clear()
			meters.append(gained)
		_check(absf(float(meters[0]) - float(meters[1])) < 0.01, "%s: any finger plays it (%.2f with finger 0, %.2f with another)" % [id, meters[0], meters[1]])


## A button given to one action leaves the action that had it, which gets the
## other's in exchange (Settings › Controls). Fingers and menus share buttons
## on purpose (A, Space).
func _swapped_buttons() -> void:
	_pad.reset_controls()
	_pad.remap("ui_cancel", "pad", ["button", JOY_BUTTON_A])
	_check(_pad.names("ui_cancel", "pad") == "A" and _pad.names("ui_accept", "pad") == "B", "Back on A puts Select on B")
	_check(_pad.names("finger_1", "pad") == "A / L1 / L2", "and finger 1 keeps A")
	_pad.reset_controls()
	_pad.remap("finger_2", "pad", ["button", JOY_BUTTON_LEFT_SHOULDER])
	_check(_pad.names("finger_1", "pad") == "A / L2", "a button taken from an action with more just leaves it")
	_pad.reset_controls()


## The home screen with a controller: the first direction focuses a button,
## and B there does nothing (it never quits the game). A story page with no
## buttons: A turns it.
func _menus() -> void:
	var home: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(home)
	current_scene = home
	await process_frame
	await process_frame
	_pad.use("pad")
	_pad._input(_button(JOY_BUTTON_DPAD_DOWN))
	var owner := root.gui_get_focus_owner()
	_check(owner is BaseButton, "home: the d-pad focuses a button (%s)" % owner)
	_pad._input(_button(JOY_BUTTON_B))
	_check(current_scene == home and is_instance_valid(home), "home: B doesn't leave the game")
	home.free()
	var intro: Node = load("res://scenes/intro.tscn").instantiate()
	root.add_child(intro)
	current_scene = intro
	await process_frame
	await process_frame
	root.gui_release_focus()
	var before: int = intro.shown()
	_pad._input(_button(JOY_BUTTON_A))
	await process_frame
	_check(intro.shown() > before or intro.now() > 0.0, "intro: A turns the page (%d -> %d)" % [before, intro.shown()])
	intro.free()
	current_scene = null
	_pad.use("touch")


## The right stick outside a fight (issue #560): no pointer; it scrolls the
## list the focus is in, and pans a map.
func _pointer() -> void:
	var sc := ScrollContainer.new()
	sc.size = Vector2(180, 100)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(170, 600)
	sc.add_child(col)
	var b := Button.new()
	b.text = "x"
	col.add_child(b)
	root.add_child(sc)
	await process_frame
	_pad.use("pad")
	b.focus_mode = Control.FOCUS_ALL
	b.grab_focus()
	_pad.fake = {"stick2": Vector2(0, 1)}
	for i in 10:
		_pad._process(0.05)
	_check(sc.scroll_vertical > 0, "the right stick scrolls the list the focus is in (%d)" % sc.scroll_vertical)
	_check(not ("pointer_at" in _pad), "no pointer any more")
	b.release_focus()
	sc.free()
	var map := MapView.new()
	map.size = Vector2(180, 200)
	root.add_child(map)
	current_scene = map   # the map is found on the screen
	await process_frame
	map.zoom = 3.0
	map.offset = Vector2(-300, -300)
	var was := map.offset
	_pad.fake = {"stick2": Vector2(1, 0)}
	_pad._process(0.1)
	_check(map.offset != was, "the right stick pans a map")
	_pad.fake = {}
	_pad.use("touch")
	current_scene = null
	map.free()


## The helper's banner is a sentence: in any language it fits the card,
## smaller first, then on two lines (the "Text fits" rule).
func _banner_fits() -> void:
	var font := ThemeDB.fallback_font
	for line in ["The CPU plays your other finger", "Die CPU spielt deinen zweiten Finger", "CPU main jari anda yang satu lagi"]:
		var fit: Array = FightStage._fit_banner_line(line, 10, 110.0)
		var ok: bool = int(fit[0]) >= 6
		for l in fit[1]:
			ok = ok and font.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, int(fit[0])).x <= 110.0
		_check(ok, "the banner fits: %s (size %d, %d lines)" % [line, fit[0], (fit[1] as Array).size()])
	_check(FightStage._fit_banner_line("Twin Drift", 10, 110.0) == [10, ["Twin Drift"]], "a short banner stays as it was")


## Settings › Controls (#528): a new button or key replaces the old, is
## saved on the device apart from the save, comes back after a restart, and
## Reset puts the defaults back.
func _remapping() -> void:
	_pad.reset_controls()
	_check(_pad.names("finger_1", "pad") == "A / L1 / L2" and _pad.names("ui_cancel", "key") == "Escape", "the defaults read A / L1 / L2 and Escape")
	var x := InputEventJoypadButton.new()
	x.button_index = JOY_BUTTON_X
	x.pressed = true
	_check(not x.is_action("finger_1"), "X isn't finger 1 yet")
	_pad.capture("pad", func(input): _pad.remap("finger_1", "pad", input))
	_check(_pad.capturing(), "waiting for the new button")
	_pad._input(x)
	_check(not _pad.capturing() and _pad.names("finger_1", "pad") == "X", "the next button pressed is finger 1's now")
	_check(x.is_action("finger_1"), "and X puts finger 1 down")
	var a := InputEventJoypadButton.new()
	a.button_index = JOY_BUTTON_A
	_check(not a.is_action("finger_1") and a.is_action("ui_accept"), "A isn't finger 1 any more, and still selects")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_J
	key.pressed = true
	_pad.capture("key", func(input): _pad.remap("finger_2", "key", input))
	_pad._input(x)
	_check(_pad.capturing(), "waiting for a key, a button doesn't count")
	_pad._input(key)
	_check(_pad.names("finger_2", "key") == "J" and key.is_action("finger_2"), "J is finger 2's key")
	_pad.set_swap_sticks(true)
	_check(FileAccess.file_exists(_controls_path()), "kept on the device, in its own file")
	_pad.load_controls()
	_check(_pad.names("finger_1", "pad") == "X" and _pad.swap_sticks, "read back after a restart")
	_pad.fake = {}
	_pad.reset_controls()
	_check(_pad.names("finger_1", "pad") == "A / L1 / L2" and not _pad.swap_sticks and not FileAccess.file_exists(_controls_path()), "Reset puts the defaults back")
	_check(not x.is_action("finger_1") and a.is_action("finger_1"), "and A is finger 1 again")


## The intro card shows each finger's stick and button for a controller
## (issue #540), and makes room for them; never for touch or the Demo.
func _intro_glyphs() -> void:
	_pad.reset_controls()
	var stage := FightStage.new()
	stage.size = Vector2(180, 274)
	root.add_child(stage)
	stage.play(FightCatalog.create("twin_drift", stage.pad_side(), {"seed": 1}, 0.5), {"title": "Twin Drift", "footer": "x"})
	_pad.use("touch")
	var touch_side: float = stage._card_layout().preview.size.x
	_check(not stage.pad_glyphs_shown(), "no finger glyphs for touch")
	_pad.use("pad")
	_check(stage.pad_glyphs_shown(), "a controller sees which stick and button each finger is")
	var lay: Dictionary = stage._card_layout()
	_check(lay.preview.size.x < touch_side and lay.glyph_y > lay.preview.end.y and lay.glyph_y + ButtonGlyph.H < lay.footer_y, "room is made for them between the preview and the footer")
	_check(stage.finger_glyphs(1).size() == 2 and stage.finger_glyphs(2).size() == 2, "each finger is its stick and its button")
	_pad.remap("finger_2", "pad", ["button", JOY_BUTTON_PADDLE1])
	_check(stage.finger_glyphs(2)[1].get_image().get_data() == ButtonGlyph.draw(["button", JOY_BUTTON_PADDLE1], ButtonGlyph.style()).get_data(), "a remapped finger shows its new button")
	_pad.set_swap_sticks(true)
	_check(stage.finger_glyphs(1)[0].get_image().get_data() == ButtonGlyph.tex("rstick").get_image().get_data(), "and Swap the sticks puts finger 1 on the right stick")
	_pad.reset_controls()
	stage.demo = true
	_check(not stage.pad_glyphs_shown(), "the Demo shows none")
	stage.queue_free()
	_pad.use("touch")


func _controls_path() -> String:
	return _pad.CONTROLS_PATH


func _button(b: int) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = b
	e.pressed = true
	return e


## Every controller, not just the first (issue #560: in the browser on
## Windows, A did nothing on controller 1).
func _any_device() -> void:
	for dev in [0, 1, 2, 5]:
		for want in [["ui_accept", JOY_BUTTON_A], ["ui_cancel", JOY_BUTTON_B], ["finger_1", JOY_BUTTON_LEFT_SHOULDER], ["finger_2", JOY_BUTTON_RIGHT_SHOULDER]]:
			var e := InputEventJoypadButton.new()
			e.device = dev
			e.button_index = want[1]
			e.pressed = true
			_check(e.is_action_pressed(want[0]), "controller %d: %s works" % [dev, want[0]])
		var t := InputEventJoypadMotion.new()
		t.device = dev
		t.axis = JOY_AXIS_TRIGGER_RIGHT
		t.axis_value = 1.0
		_check(t.is_action_pressed("finger_2"), "controller %d: the right trigger is finger 2" % dev)


## Today's fish (issue #789): X on a controller, F on the keyboard, opens a
## place's fish chips on the map as a group; it can be remapped like the rest.
func _today_fish_action() -> void:
	_check(_pad.ACTIONS.has("ui_fish") and InputMap.has_action("ui_fish"), "Today's fish is an action")
	var pad_binds: Array = _pad.DEFAULTS.ui_fish.pad
	_check(pad_binds[0] == ["button", JOY_BUTTON_X] and (_pad.DEFAULTS.ui_fish.key as Array).has(KEY_F), "X on a controller, F on the keyboard")
	_check(ControlsPanel.titles().has("ui_fish"), "and Settings › Controls names it")


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		print("FAIL: " + label)


## Every tab shows its name when the names fit, again once the window grows,
## and it settles at any width (issue #1060).
func _test_folder_tab_names() -> void:
	var box := Control.new()
	root.add_child(box)
	var tabs := FolderTabs.new()
	box.add_child(tabs)
	tabs.size = Vector2(120, 40)
	tabs.set_tabs([{"text": "Loan"}, {"text": "Store"}, {"text": "Bounties"}, {"text": "Junk"}, {"text": "Escort"}], 2)
	for i in 3:
		await process_frame
	var named := func() -> int: return range(5).filter(func(i): return tabs.tab_button(i).text != "").size()
	_check(named.call() == 1 and tabs.tab_button(2).text == "Bounties", "too narrow: the picked tab keeps its name (%d)" % named.call())
	tabs.size = Vector2(300, 40)
	for i in 3:
		await process_frame
	_check(named.call() == 5, "wide enough: every tab shows its name (%d)" % named.call())
	var restyled := [0]
	tabs.tab_button(0).theme_changed.connect(func(): restyled[0] += 1)
	for w in range(300, 100, -7) + range(100, 300, 7):
		tabs.size.x = w
		for i in 3:
			await process_frame
	_check(named.call() == 5 and restyled[0] < 200, "and it settles at every width (%d restyles)" % restyled[0])
	box.queue_free()
	await process_frame
