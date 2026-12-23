extends Node
## The first press counts on every screen (the controls proposal, 2026-12-22;
## white paper chapter 15). Opens every scene in res://scenes for a
## controller, wide and upright, and checks what a player meets there:
## - the focus is on something already, and never on the way out while the
##   screen has anything else to press (Forway's window and a loan shark may:
##   signing for a loan by accident is worse, SAFE);
## - the button strip covers nothing that can be pressed;
## - it lists Back only where B does something, and Move only with more than
##   one thing to move between.
## Run with the autoloads on:
##   godot --headless --path game res://tests/first_press.tscn          # look for FIRST PRESS OK
##   ... -- market,inn                                                  # only those, with what's on them

const SIZES := [Vector2i(1280, 800), Vector2i(540, 960)]
## Where starting on the way out is the safe choice.
const SAFE := ["shark"]

var _failures := 0
var _pad: Node
var _prompts: Node


func _ready() -> void:
	await get_tree().process_frame
	_pad = get_node("/root/PadInput")
	_prompts = get_node("/root/Prompts")
	var saves := get_node("/root/SaveManager")
	saves.save_path = "user://first_press_save.json"   # never touch a real save
	var only := OS.get_cmdline_user_args()
	for size in SIZES:
		get_window().size = size
		for f in ResourceLoader.list_directory("res://scenes"):
			var id := f.get_basename()
			if f.ends_with(".tscn") and (only.is_empty() or id in only[0].split(",")):
				_set_save(saves, id)
				await _open(id, size, not only.is_empty())
	if only.is_empty():
		await _sell_in_two(saves)
	_pad.use("touch")
	for p in saves.local_files():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	if _failures == 0:
		print("FIRST PRESS OK")
	get_tree().quit(1 if _failures > 0 else 0)


func _open(id: String, size: Vector2i, tell: bool) -> void:
	_pad.use("touch")
	var scene: Node = load("res://scenes/%s.tscn" % id).instantiate()
	get_tree().root.add_child(scene)
	get_tree().current_scene = scene
	for panel in get_tree().get_nodes_in_group("closes_on_back"):
		if panel is ReportPanel:
			panel.queue_free()   # the last session's crash, if there was one
	_pad.use("pad")
	await _frames(30)
	scene = get_tree().current_scene
	if scene.has_method("finish_zoom"):
		scene.finish_zoom()   # the world map, on its place tab
		scene.set_tab("place")
		await _frames(20)
	_prompts.update()
	await _frames(3)
	var where := "%s at %dx%d" % [id, size.x, size.y]
	var scope: Node = _pad._scope()
	var focus := get_viewport().gui_get_focus_owner()
	var all: Array = _pad._reachable(scope).filter(func(c): return not c is ScrollBar)
	var others := all.filter(func(c): return not _pad.leaves(c) and not c.has_meta("pad_focus"))
	if tell:
		print("%s: starts on %s\n  can reach: %s\n  strip: %s" % [where, _name(focus), ", ".join(all.map(_name)), _prompts.shown])
	if not _pad._fighting() and not _pad._waits(scope):
		_check(focus != null or all.is_empty(), "%s: something has the focus" % where)
		_check(focus == null or not _pad.leaves(focus) or others.is_empty() or id in SAFE, "%s: the first press doesn't leave (%s)" % [where, _name(focus)])
		_check(focus == null or not _name(focus).begins_with("Borrow"), "%s: nor signs a loan" % where)
	var strip: Array = _prompts.shown.map(func(e): return e[0])
	var bar: Control = _prompts._bar
	if bar.visible:
		var hit := all.filter(func(c): return _seen(c).intersects(bar.get_global_rect()))
		_check(hit.is_empty(), "%s: the strip covers nothing (%s)" % [where, ", ".join(hit.map(_name))])
		_check(not strip.has("ui_cancel") or get_node("/root/BackNav").can_go_back(), "%s: Back is listed only where it works" % where)
		if scope != null and not scope.has_method("prompts"):
			_check(not strip.has("move") or all.size() > 1 or (focus != null and focus.has_meta("pad_handles")), "%s: Move only with something to move to" % where)
	if is_instance_valid(scene):
		scene.queue_free()
	await _frames(2)


## Everything he caught, sold with X then A (it took 14 presses).
func _sell_in_two(saves: Node) -> void:
	_set_save(saves, "market")
	_pad.use("touch")
	var scene: Node = load("res://scenes/market.tscn").instantiate()
	get_tree().root.add_child(scene)
	get_tree().current_scene = scene
	_pad.use("pad")
	await _frames(30)
	var pearls: int = saves.data.pearls
	_check(_fish(saves) == 3, "three fish to sell")
	for button in [JOY_BUTTON_X, JOY_BUTTON_A]:
		for down in [true, false]:
			var b := InputEventJoypadButton.new()
			b.button_index = button
			b.pressed = down
			Input.parse_input_event(b)
			await _frames(4)
	await _frames(20)
	_check(_fish(saves) == 0 and int(saves.data.pearls) > pearls, "X then A sells all three (%d left, %d to %d pearls)" % [_fish(saves), pearls, saves.data.pearls])
	scene.queue_free()
	await _frames(2)


func _fish(saves: Node) -> int:
	return Bags.backpack(saves.data.play).pieces.filter(func(p): return str(p.get("data", {}).get("fish", "")) != "").size()


## The part of `c` that shows: a list cuts what's scrolled out of it.
func _seen(c: Control) -> Rect2:
	var r := c.get_global_rect()
	var n := c.get_parent()
	while n is Control:
		if (n as Control).clip_contents or n is ScrollContainer:
			r = r.intersection((n as Control).get_global_rect())
		n = n.get_parent()
	return r


func _name(c: Control) -> String:
	if c == null:
		return "(nothing)"
	var t := (c as Button).text if c is Button else ""
	if t == "":
		t = c.tooltip_text
	for l in c.find_children("*", "RichTextLabel", true, false) if t == "" else []:
		t += (l as RichTextLabel).get_parsed_text()
	if t == "":
		t = c.get_script().resource_path.get_file() if c.get_script() != null else c.get_class()
	return t.strip_edges().replace("\n", " ").left(24)


## A few days in: fish and gear in the backpack, a purse, a trip under way.
func _set_save(saves: Node, id: String) -> void:
	saves.data = saves.default_data()
	var save: Dictionary = saves.data
	save.play.intro_seen = true
	save.pearls = 182
	save.location = "Sanbi"
	save.play.day = 11
	save.play.energy = 7
	Awake.slept(save)
	var bag := Bags.backpack(save.play)
	for f in [["sanbi", 52.0], ["magatum", 118.0], ["karkoi", 34.0]]:
		var piece := bag.add_to_hand(f[0], 0, {"fish": f[0], "value": 20, "quality": 1, "size_cm": f[1], "caught_at": "test"})
		bag.place(piece, bag.first_fit(piece))
		Journal.record(save.journal, {"fish": f[0], "pearls": 9, "quality": 1, "size_cm": f[1], "streak": 0, "caught_at": "2026-12-01T09:00:00", "day": 2, "place": "Sanbi", "night": false})
	save.play.backpack = bag.to_dict()
	Trip.start(save, "Sanbi", {"kind": "shore", "spot": "sanbi_docks"})
	if id == "journey":
		save.play.journey = {"from": "Sanbi", "to": "Forway", "day": 11, "at": 2, "slips": 0, "nights": 0, "back": false, "walked": 0, "sleep": "", "camp": "", "way": "private", "slept": {}}
	PhotoScreen.fish = "magatum"


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		push_error("FAIL: " + what)
