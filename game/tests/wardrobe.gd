extends Node
## The Wardrobe (Settings › Wardrobe, question 37 of the review, 2026-12-24):
## the looks bought at the tailors, changed on any screen, with a controller's
## own events. Run with the autoloads on:
##   godot --headless --path game res://tests/wardrobe.tscn   # look for WARDROBE OK
## - only what he owns is offered, and nothing for Sinoi to wear;
## - A changes a look, the selection stays put, and what's on the screen
##   follows: buttons, map paper, float, line, boat, fight box, frame, sky;
## - it works over a fight, which waits.

var _failures := 0
var _pad: Node
var _sm: Node


func _ready() -> void:
	await get_tree().process_frame
	_pad = get_node("/root/PadInput")
	_sm = get_node("/root/SaveManager")
	_sm.save_path = "user://wardrobe_save.json"
	Styles.device_path = "user://wardrobe_device.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Styles.device_path))
	get_tree().root.size = Vector2i(1280, 800)
	_sm.data = _sm.default_data()
	_sm.data.location = "Sanbi"
	_sm.data.play.intro_seen = true
	_pad.use("pad")
	await _nothing_bought()
	for id in ["sea_glass", "greenish", "parchment_map", "duck_float", "red_silk", "blue_boat", "wood_frame", "snow_sky", "leather_journal", "red_blanket"]:
		_sm.data.pearls = 100000
		Styles.buy(_sm.data, id)
	await _on_the_map()
	await _over_a_trip()
	await _at_home()
	_pad.use("touch")
	for p in _sm.local_files() + [Styles.device_path]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	if _failures == 0:
		print("WARDROBE OK")
	get_tree().quit(1 if _failures > 0 else 0)


func _nothing_bought() -> void:
	var scene := await _open("play_map")
	var panel := SettingsPanel.show_for(scene)
	panel.show_group("wardrobe")
	await _frames(4)
	_check(_looks(panel).is_empty(), "nothing bought: no looks to pick")
	_check(get_viewport().gui_get_focus_owner() != null, "and a controller still has a way back")
	panel.close()
	await _close(scene)


func _on_the_map() -> void:
	var scene: Control = await _open("play_map")
	var map: MapView = scene.find_children("*", "", true, false).filter(func(n): return n is MapView)[0]
	var panel := SettingsPanel.show_for(scene)
	panel.show_group("wardrobe")
	await _frames(4)
	var ids := _looks(panel)
	_check(ids.has("driftwood") and ids.has("sea_glass") and not ids.has("rope"), "what he owns and the free ones, nothing else (%s)" % str(ids))
	_check(ids.size() == 20, "two of each of the ten kinds (got %d)" % ids.size())
	_check(_selected() == "driftwood", "a controller starts on the look in use (%s)" % _selected())
	var before := scene.theme
	await _pick(panel, "sea_glass")
	_check(Styles.active(_sm.data, Styles.BUTTONS) == "sea_glass", "A puts it in use")
	_check(scene.theme != before and _frame_of(scene.theme).contains("sea_glass"), "the map's buttons change at once")
	_check(_selected() == "sea_glass", "the selection stays on it (%s)" % _selected())
	_check(map._paper.material == null, "a plain map before")
	await _pick(panel, "parchment_map")
	_check(map._paper.material != null, "the map takes its paper at once")
	await _pick(panel, "plain_map")
	_check(map._paper.material == null, "and back")
	panel.back()
	await _frames(3)
	var on := get_viewport().gui_get_focus_owner()
	_check(on != null and str(on.get_meta("group", "")) == "wardrobe", "back to the list, on the Wardrobe")
	panel.show_group("sounds")
	await _frames(3)
	_check(get_viewport().gui_get_focus_owner() is Slider, "Sounds starts on its first slider, not on the way out")
	panel.close()
	await _close(scene)


## Menu opens Settings over a trip, which waits.
func _over_a_trip() -> void:
	_sm.data.play.energy = 5
	Trip.start(_sm.data, "Sanbi", Travel.fishing("Sanbi")[0])
	_sm.data.play.energy = 5
	var scene: Control = await _open("trip")
	var stage: FightStage = scene.find_children("*", "", true, false).filter(func(n): return n is FightStage)[0]
	var water: FishingScene = scene.find_children("*", "", true, false).filter(func(n): return n is FishingScene)[0]
	var line := water._line_color
	_pad.open_settings()
	await _frames(4)
	var panel := TopPanel.find(get_tree()) as SettingsPanel
	_check(panel != null and get_tree().paused, "Settings over the trip, which waits")
	if panel == null:
		return
	panel.show_group("wardrobe")
	await _frames(4)
	await _pick(panel, "red_silk")
	_check(water._line_color != line, "the line changes behind it")
	var float_before := water._bobber.texture
	await _pick(panel, "duck_float")
	_check(water._bobber.texture != float_before, "and the float")
	await _pick(panel, "greenish")
	_check(stage.look_id() == "greenish" and stage._view.material != null, "and the fight box's look")
	await _pick(panel, "blue_boat")
	await _pick(panel, "wood_frame")
	_check(str(Styles.skin("frame").id) == "wood_frame", "and its frame")
	panel.close()
	await _frames(3)
	_check(not get_tree().paused, "the trip goes on")
	await _close(scene)


func _at_home() -> void:
	var scene: Control = await _open("main")
	var sky: MenuScene = scene.find_children("*", "", true, false).filter(func(n): return n is MenuScene)[0]
	var panel := SettingsPanel.show_for(scene)
	panel.show_group("wardrobe")
	await _frames(4)
	await _pick(panel, "snow_sky")
	_check(sky.sheet_path.contains("snow"), "the home screen's sky changes behind it (%s)" % sky.sheet_path)
	panel.close()
	await _close(scene)


# --- Helpers ---------------------------------------------------------------------

func _looks(panel: Node) -> Array:
	return panel.find_children("*", "Button", true, false).filter(func(b): return b.has_meta("pad_id")).map(func(b): return str(b.get_meta("pad_id")))


func _selected() -> String:
	var c := get_viewport().gui_get_focus_owner()
	return str(c.get_meta("pad_id", "")) if c != null else ""


func _frame_of(t: Theme) -> String:
	return str((t.get_stylebox("normal", "Button") as StyleBoxTexture).texture.resource_path)


func _pick(panel: Node, id: String) -> void:
	for b in panel.find_children("*", "Button", true, false):
		if str(b.get_meta("pad_id", "")) == id:
			b.grab_focus()
	await _frames(2)
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = JOY_BUTTON_A
		e.pressed = down
		e.pressure = 1.0 if down else 0.0
		Input.parse_input_event(e)
		await _frames(3)


func _open(scene_name: String) -> Control:
	var scene: Control = load("res://scenes/%s.tscn" % scene_name).instantiate()
	get_tree().root.add_child(scene)
	get_tree().current_scene = scene
	await _frames(8)
	return scene


func _close(scene: Node) -> void:
	get_tree().current_scene = null
	scene.queue_free()
	await _frames(3)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: " + what)
