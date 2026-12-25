extends SceneTree
## Headless tests for the fishing scene above the fight box (issue #43): the
## sprite sheets, the spots, what Sinoi does as the fight goes, and the catch
## dialog. Run from the repo root:
##   godot --headless --path game -s res://tests/test_fishing_scene.gd
## Exits with code 1 on failure.

var _failures := 0


func _initialize() -> void:
	await process_frame
	_test_sheets()
	_test_spots()
	_test_wide_layers()
	_test_every_place_own_background()
	_test_closed_places_drawn()
	await _test_reactions()
	await _test_catch_dialog()
	await _test_mumbles()
	await _test_still_behind_card()
	if _failures == 0:
		print("All fishing scene tests passed.")
	quit(1 if _failures > 0 else 0)


func _test_sheets() -> void:
	var sinoi := Sheet.open("res://assets/placeholder/characters/sinoi")
	var rod := Sheet.open("res://assets/placeholder/characters/sinoi_rod")
	_check(sinoi != null and sinoi.texture != null, "Sinoi's sheet loads (PNG + Aseprite JSON)")
	_check(sinoi.size == Vector2(48, 48), "Sinoi's frames are 48 x 48 (the brief's canvas)")
	for tag in ["idle", "cast", "wait", "hook", "reel", "strain", "shake", "tug", "catch", "fail"]:
		_check(sinoi.has_tag(tag) and rod.has_tag(tag), "Sinoi has the '%s' animation, with a rod layer" % tag)
	_check(sinoi.frames.size() == rod.frames.size(), "the rod layer has a frame for every frame of Sinoi")
	var reel: Vector2i = sinoi.tags["reel"]
	_check(sinoi.frame_at("reel", 0.0) == reel.x and sinoi.frame_at("reel", sinoi.length("reel") + 0.01) == reel.x, "a looping tag wraps around")
	_check(sinoi.frame_at("cast", 99.0, false) == sinoi.tags["cast"].y, "a one-shot holds its last frame")
	var tip := rod.slice("rod_tip", reel.x)
	_check(tip.x >= 0.0 and tip.x < 48.0 and tip.y >= 0.0 and tip.y < 48.0, "every reel frame marks the rod tip")
	var catch_hold := sinoi.slice("hold", sinoi.tags["catch"].y)
	_check(catch_hold.x >= 0.0, "the catch pose marks where the fish is held")
	var bobber := Sheet.open("res://assets/placeholder/fx/bobber")
	_check(bobber != null and bobber.has_tag("bob") and bobber.has_tag("dip"), "the bobber bobs and dips")
	for id in ["karkoi", "bagnazu", "magatum", "sanbi"]:
		var big := FishCatalog.art(id, 32)
		var icon := FishCatalog.art(id, 16)
		var marker := FishCatalog.art(id, 12)
		_check(big != null and big.get_size() == Vector2(32, 32) and icon.get_size() == Vector2(16, 16) and marker.get_size() == Vector2(12, 12), "%s has art at 32, 16 and 12 px" % id)


## A wide layer (#521) puts its middle 180 on the phone's column: on a
## phone it starts 70 to the left, on a 320 screen it fills it exactly, and
## an old 180-wide layer still lines up.
func _test_wide_layers() -> void:
	_check(FishingScene._layer_left(0.0, 320.0) == -70.0, "a phone shows a 320 layer's middle 180")
	_check(FishingScene._layer_left(70.0, 320.0) == 0.0, "a 320-wide screen shows all of it")
	_check(FishingScene._layer_left(10.0, 180.0) == 10.0, "a 180-wide layer still sits on the column")


## Every fishing place has a background of its own (issue #838): no two
## places share one (the lighthouse villages share a base drawing, not a
## file), each spot a place uses exists, and its boat suits the water.
func _test_every_place_own_background() -> void:
	var seen := {}
	for p in Travel.places():
		var place := str(p.id)
		for f in Travel.fishing(place):
			var id := str(f.get("spot", ""))
			_check(not SpotCatalog.spot(id).is_empty() and str(SpotCatalog.spot(id).get("id", "")) == id, "%s %s: its spot %s exists" % [place, f.kind, id])
			_check(not seen.has(id) or seen[id] == place, "%s %s: its background %s is its own (also %s)" % [place, f.kind, id, seen.get(id, "")])
			seen[id] = place
			var boat := str(SpotCatalog.spot(id).get("boat", "shore"))
			if not f.has("level") and id != "end_lake":   # Waterfall's Upper Docks fish the lake from the docks (#848), End Lake from its bank (#349)
				_check((boat == "shore") == (str(f.kind) in ["shore", "river"]), "%s %s: fished from %s" % [place, f.kind, boat])
	_check((SpotCatalog.spot("endlessboil").get("always", []) as Array).has("steam"), "the Boiling Lake always steams")
	_check((SpotCatalog.spot("old_fuhrair").get("always", []) as Array).has("snow"), "Old Fuhrair is always frozen")


## The places with no water to fish are drawn too (Deovandski, 2026-12-24: "Let's
## still draw them as we can reuse in other games"): scenery, fished from nowhere.
func _test_closed_places_drawn() -> void:
	var used := {}
	for p in Travel.places():
		for f in Travel.fishing(str(p.id)):
			used[str(f.get("spot", ""))] = true
	for place in ["Hifuna", "Bahyum", "Aldemeri", "Gandew"]:
		var s := SpotCatalog.spot(place.to_lower())
		_check(str(s.get("name", "")) == place and bool(s.get("scenery", false)), "%s has its background" % place)
		_check(not used.has(str(s.get("id", ""))), "%s: nobody fishes there" % place)


func _test_spots() -> void:
	var ids := []
	for s in SpotCatalog.spots():
		ids.append(s.id)
		var water := Sheet.open(str(s.art) + "_water")
		_check(water != null and water.size == Vector2(320, 400) and water.frames.size() >= 4, "%s: a 320 x 400 water loop (#521)" % s.id)
		for layer in ["sky", "far"]:
			_check(ResourceLoader.exists("%s_%s.png" % [s.art, layer]), "%s: has its %s layer" % [s.id, layer])
			var tex: Texture2D = load("%s_%s.png" % [s.art, layer]) if ResourceLoader.exists("%s_%s.png" % [s.art, layer]) else null
			_check(tex != null and tex.get_size() == Vector2(320, 400), "%s: its %s layer is 320 x 400 (#521)" % [s.id, layer])
		var boat := SpotCatalog.boat(str(s.boat))
		_check(not boat.is_empty(), "%s: Sinoi fishes from a known boat (%s)" % [s.id, s.boat])
	_check(ids.size() >= 4, "at least four spots")
	_check(SpotCatalog.for_region(str(FishCatalog.entry("karkoi").region)) == "deltacross", "a fish's region picks its spot")
	_check(SpotCatalog.for_region("nowhere") == "sanbi_docks", "an unknown region shows the default spot")
	_check(SpotCatalog.next_after(ids[-1]) == ids[0], "tapping through the spots wraps around")
	var kinds := {}
	for b in SpotCatalog.boats():
		kinds[b.id] = true
	_check(kinds.has("shore") and kinds.has("rowboat") and kinds.has("skiff") and kinds.has("sanbi_boat"), "shore, rowboat, sail skiff and Sanbi boat")


func _make() -> Array:
	var stage := FightStage.new()
	stage.size = Vector2(180, 360)
	stage.position = Vector2(0, 33)
	var scene := FishingScene.new()
	scene.size = Vector2(180, 393)
	scene.scene_top = 33.0
	root.add_child(scene)
	root.add_child(stage)
	scene.stage = stage
	return [scene, stage]


## The scene and the weather hold still behind the intro card (issue #964).
func _test_still_behind_card() -> void:
	var made := _make()
	var scene: FishingScene = made[0]
	var stage: FightStage = made[1]
	stage.play(FightCatalog.create("tap_tempo", stage.pad_side(), {"seed": 1}), {"title": "Tap Tempo", "body": "", "footer": ""})
	var t0: float = scene._time
	for i in 10:
		scene._process(0.05)
	_check(is_equal_approx(scene._time, t0), "the water, clouds and float hold still while the intro card shows (Sinoi goes on)")
	stage._intro_left = 0.0
	scene._process(0.05)
	_check(scene._time > t0, "they move again once the fight starts")
	var sky := WeatherOverlay.new()
	sky.kind = "rain"
	sky.still = true
	sky._process(0.5)
	_check(is_equal_approx(sky._t, 0.0), "the rain holds still")
	sky.still = false
	sky._process(0.5)
	_check(sky._t > 0.0, "and falls again")
	sky.free()


func _test_reactions() -> void:
	var made := _make()
	var scene: FishingScene = made[0]
	var stage: FightStage = made[1]
	stage.play(FightCatalog.create("slide_guide", stage.pad_side(), {"seed": 1}), {"title": "Slide Guide", "body": "", "footer": ""})
	scene._process(0.05)
	_check(scene.current_tag() == "wait", "while the intro card shows, Sinoi waits with his line out")
	_check(scene._stand_y() < stage.position.y + stage.box_rect().position.y, "Sinoi stands above the fight box")
	_check(scene._stand_y() > 60.0, "with room above him for the spot")
	# The player touches the box: Sinoi strikes, then reels.
	stage._intro_left = 0.0
	scene._process(0.05)
	_check(scene.current_tag() == "hook", "the fight starts: Sinoi strikes (hook)")
	for i in 20:
		scene._process(0.05)
	_check(scene.current_tag() == "reel", "then reels")
	# The meter falling: Sinoi strains.
	for i in 40:
		stage.meter = [maxf(0.6 - i * 0.01, 0.0)]
		scene._process(0.05)
	_check(scene.current_tag() == "strain", "the fish pulling away (meter falling): Sinoi strains")
	# Mode-specific poses.
	stage.play(FightCatalog.create("shake_rub", stage.pad_side(), {"seed": 1}))
	scene._process(0.05)
	_check(scene.current_tag() == "shake", "Shake: Sinoi shakes the rod")
	stage.play(FightCatalog.create("tap_tempo", stage.pad_side(), {"seed": 1}))
	scene._process(0.05)
	_check(scene.current_tag() == "tug", "Tap Tempo: Sinoi tugs to the beat")
	stage.switch_to(FightCatalog.create("reel_spin", stage.pad_side(), {"seed": 1}), "Section 2/2")
	scene._process(0.05)
	_check(scene.current_tag() == "strain", "the warning between sections: Sinoi braces")
	stage._warn_left = 0.0
	scene._process(0.05)
	_check(scene.current_tag() == "reel", "Reel Spin: Sinoi reels")
	# Caught: he holds it up until the dialog closes, then casts again.
	scene.caught(FishCatalog.art("magatum", 16))
	for i in 40:
		scene._process(0.05)
	_check(scene.current_tag() == "catch", "caught: Sinoi holds the fish up, and keeps holding it")
	scene.release()
	_check(scene.current_tag() == "cast", "the dialog closes: Sinoi casts again")
	scene.escaped()
	_check(scene.current_tag() == "fail", "got away: Sinoi stumbles")
	# Tapping the view switches spot.
	var before := scene.spot_id
	var tap := InputEventMouseButton.new()
	tap.button_index = MOUSE_BUTTON_LEFT
	tap.pressed = true
	tap.position = Vector2(90, 60)
	scene._gui_input(tap)
	_check(scene.spot_id != before, "tapping the view shows the next spot")
	var below := tap.duplicate()
	below.position = Vector2(90, scene._stand_y() + 40.0)
	var same := scene.spot_id
	scene._gui_input(below)
	_check(scene.spot_id == same, "a tap lower down (the fight box) doesn't")
	scene.locked = true
	var locked_spot := scene.spot_id
	scene._gui_input(tap)
	_check(scene.spot_id == locked_spot, "not while a dialog is open")
	scene.queue_free()
	stage.queue_free()
	await process_frame


func _test_catch_dialog() -> void:
	var made := _make()
	var stage: FightStage = made[1]
	var holder := Control.new()
	holder.size = Vector2(180, 393)
	root.add_child(holder)
	var dialog := CatchDialog.new()
	holder.add_child(dialog)
	await process_frame
	_check(not dialog.visible, "the dialog starts hidden")
	var picked := [-1]
	dialog.chosen.connect(func(i: int) -> void: picked[0] = i)
	stage.play(FightCatalog.create("slide_guide", stage.pad_side(), {"seed": 1}))
	stage.held = true
	dialog.open(FishCatalog.art("magatum", 32), "Caught Magatum!", ["Great, 142.0 cm", "+14 pearls"], ["OK"], Vector2(90, 200))
	await process_frame
	await process_frame
	_check(dialog.visible and dialog.size == holder.size, "it opens over the whole screen")
	_check(dialog._panel.get_rect().has_point(Vector2(90, 200)) and dialog._panel.position.x >= 0.0, "the panel sits over the fight box")
	_check(dialog._buttons.get_child_count() == 1 and dialog._art.visible, "one button (OK) and the fish's picture")
	var before := stage.mode.time
	stage._process(0.5)
	_check(stage.mode.time == before, "the fight waits while the dialog is open")
	(dialog._buttons.get_child(0) as Button).pressed.emit()
	_check(picked[0] == 0 and not dialog.visible, "OK closes it")
	stage.held = false
	stage._process(0.5)
	_check(stage.mode.time > before, "then the fight goes on")
	dialog.open(null, "Caught!", ["Caught in 7.9 s"], ["Keep", "Throw back"])
	await process_frame
	_check(dialog._buttons.get_child_count() == 2 and not dialog._art.visible, "the game's version: Keep and Throw back, picture optional")
	holder.queue_free()
	made[0].queue_free()
	stage.queue_free()


## Sinoi mumbles (issue #210).
func _test_mumbles() -> void:
	var made := _make()
	var scene: FishingScene = made[0]
	var stage: FightStage = made[1]
	await process_frame
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/sinoi_lines.json"))
	for moment in ["cast", "wait", "hook", "strain", "catch", "big", "lost"]:
		_check(not (data.lines.get(moment, []) as Array).is_empty(), "he has lines for %s" % moment)
		for line in data.lines[moment]:
			_check(str(line.say).contains("’") or str(line.say).begins_with("*"), "'%s' is mumbled (apostrophes)" % line.say)
			_check(str(line.get("means", "")) != "", "'%s' says what it means, for translators" % line.say)
		scene._quiet = 0.0
		var said := scene.say(moment, true)
		var known := false
		for line in data.lines[moment]:
			known = known or said == str(line.say)
		_check(known, "%s: he says one of its lines (got '%s')" % [moment, said])
	# Not too often: a line, then quiet for the cooldown.
	scene._quiet = 0.0
	scene._say = ""
	scene.say("hook", true)
	_check(scene.say("hook") == "", "no second line during the cooldown")
	# The bubble goes away after a while, and catches and losses always speak.
	for i in 80:
		scene._process(0.05)
	_check(scene.saying() == "", "the bubble goes away")
	scene.caught(null, true)
	var big_lines := (data.lines.big as Array).map(func(l): return str(l.say))
	_check(big_lines.has(scene.saying()), "a Great or Prime catch gets a 'big' line")
	scene.escaped()
	var lost_lines := (data.lines.lost as Array).map(func(l): return str(l.say))
	_check(lost_lines.has(scene.saying()), "losing one gets a 'lost' line")
	# Watching the bobber, he mumbles now and then.
	stage.play(FightCatalog.create("slide_guide", stage.pad_side(), {"seed": 1}), {"title": "Slide Guide", "body": "", "footer": ""})
	scene._say = ""
	scene._quiet = 0.0
	scene._one_shot = false
	var heard := false
	for i in 400:
		scene._process(0.05)
		if scene.current_tag() == "wait" and (data.lines.wait as Array).map(func(l): return str(l.say)).has(scene.saying()):
			heard = true
			break
	_check(heard, "waiting, he mumbles now and then")
	scene.queue_free()
	stage.queue_free()
	await process_frame


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: " + what)
