extends SceneTree
## Tests for the touch standard (issue #333, white paper chapter 14): every
## mode names its kind, Timing modes have no gap, the modes that know where a
## finger belongs agree with a good player, and Tap modes point at spots to
## tap. Run:
##   godot --headless --path game -s res://tests/test_touch_standard.gd

const SIDE := 120.0
const DT := 1.0 / 60.0
## Modes that judge where a finger is (Follow and Slide); Ice Jig and
## Slingshot Cast have no spot to point at.
const AIMED := ["slide_guide", "twin_drift", "line_guard", "reel_spin", "deep_drop", "coral_spiral", "depth_lane", "knot_tying"]

var _failures := 0


func _init() -> void:
	_test_kinds()
	_test_slide_guide()
	_test_twin_drift()
	_test_good_play_is_ok()
	_test_tap_spots()
	_test_zone_lights()
	_test_preview_speed()
	if _failures == 0:
		print("All touch standard tests passed.")
	quit(1 if _failures > 0 else 0)


## Issue #381: some demos play slower ("preview" "speed" in fight_modes.json).
func _test_preview_speed() -> void:
	for id in ["coral_spiral", "reef_slide", "knot_tying", "wake_trail"]:
		var preview := ModePreview.new()
		preview.size = Vector2(96, 96)
		preview.show_mode(FightCatalog.create(id, SIDE, {"seed": 1}), SIDE)
		var want := 0.5 if id != "wake_trail" else 1.0
		_check(is_equal_approx(preview._speed(), want), "%s's demo plays at %.0f%% speed" % [id, want * 100.0])
		preview.free()


func _test_kinds() -> void:
	for e in FightCatalog.entries():
		var kind := FightCatalog.kind(str(e.id))
		_check(kind in FightCatalog.KINDS, "%s names its kind (got '%s')" % [e.id, kind])
		if kind == "timing":
			_check(FightCatalog.gap(str(e.id)) == 0.0, "%s is a Timing mode, so it has no gap" % e.id)
	for g in LandGames.entries():
		_check(FightCatalog.kind(str(g.engine)) in FightCatalog.KINDS, "land game %s gets its kind from %s" % [g.id, g.engine])


func _test_slide_guide() -> void:
	var mode := FightCatalog.create("slide_guide", SIDE, {"seed": 3})
	mode.step(0.5, {})
	var target: Vector2 = mode.call("target")
	var on := mode.finger_aim(target)
	_check(not on.is_empty() and on.ok, "Slide Guide: on the ring is right")
	var off := mode.finger_aim(target + Vector2(40, 0))
	_check(not off.is_empty() and not off.ok and (off.to as Vector2).distance_to(target) < 0.1, "Slide Guide: off the ring points back at it")


func _test_twin_drift() -> void:
	var mode := FightCatalog.create("twin_drift", SIDE, {"seed": 3})
	mode.step(0.5, {})
	var boxes: Array = mode.get("boxes")
	_check(mode.finger_aim(boxes[0], 0, 2).ok and mode.finger_aim(boxes[1], 1, 2).ok, "Twin Drift: each finger on its own square is right")
	_check(not mode.finger_aim(boxes[1], 0, 2).ok, "Twin Drift: the left finger on the right square is off")
	var lone := mode.finger_aim(boxes[1] + Vector2(1, 1), 0, 1)
	_check(lone.ok, "Twin Drift: a lone finger counts on either square")


## A good player (the mode's autoplay) is mostly where the mode says a finger
## belongs: the aim and the play agree.
func _test_good_play_is_ok() -> void:
	for id in AIMED:
		var mode := FightCatalog.create(id, SIDE, {"seed": 11}, 0.3)
		var fingers := {}
		var said := 0
		var ok := 0
		while mode.time < 20.0:
			var input: Dictionary = mode.autoplay(DT)
			for t in input.get("touches", []):
				if t[2]:
					fingers[t[0]] = t[1]
				else:
					fingers.erase(t[0])
				mode.touch(t[0], t[1], t[2])
			if input.has("fingers"):
				fingers = (input.fingers as Dictionary).duplicate()
			mode.step(DT, fingers)
			var keys := fingers.keys()
			keys.sort_custom(func(a, b): return (fingers[a] as Vector2).x < (fingers[b] as Vector2).x)
			for i in keys.size():
				var aim := mode.finger_aim(fingers[keys[i]], i, keys.size())
				if not aim.is_empty():
					said += 1
					ok += int(aim.ok)
		_check(said > 0, "%s says where a finger belongs" % id)
		if said > 0:
			var share := float(ok) / said
			_check(share > 0.6, "%s: a good player is mostly right (%d%%)" % [id, int(share * 100.0)])
		# No finger at all far off: always says where to go.
		var far := mode.finger_aim(Vector2(-50, -50))
		if not far.is_empty():
			_check(far.has("to"), "%s: off the pad, it says where to go" % id)


## Tap modes point at spots to tap at some point in play, inside the pad.
func _test_tap_spots() -> void:
	for e in FightCatalog.entries():
		if FightCatalog.kind(str(e.id)) != "tap":
			continue
		var mode := FightCatalog.create(str(e.id), SIDE, {"seed": 5}, 0.3)
		if mode.dpad():
			# Played on its arrows (#588): the spots to tap are under the box.
			var rects := mode.dpad_rects(FightCatalog.box_gap())
			var under := rects.size() == 4
			for r in rects.values():
				under = under and (r as Rect2).position.y >= SIDE and (r as Rect2).end.y <= SIDE + FightCatalog.box_gap()
			_check(under, "%s's four arrows sit in the band under the box" % e.id)
			continue
		var seen := 0
		var inside := true
		while mode.time < 15.0:
			mode.step(DT, {})
			for t in mode.targets():
				seen += 1
				var at: Vector2 = t.at
				inside = inside and at.x >= -1.0 and at.y >= -1.0 and at.x <= SIDE + 1.0 and at.y <= SIDE + 1.0 and float(t.radius) > 0.0
		_check(seen > 0, "%s points at spots to tap" % e.id)
		_check(inside, "%s: its spots are inside the pad" % e.id)


## Issue #411: Tap Tempo lights up the part of the drum to hit (a zone)
## instead of corner arrows: the centre for a cyan note, the whole rim ring
## for a black one.
func _test_zone_lights() -> void:
	var mode := FightCatalog.create("tap_tempo", SIDE, {"seed": 5}, 0.3)
	var shapes := {}
	var every := true
	while mode.time < 20.0:
		mode.step(DT, {})
		for t in mode.targets():
			every = every and t.has("zone")
			if t.has("zone"):
				shapes[(t.zone as Dictionary).keys()[0]] = true
	_check(every, "every Tap Tempo target lights a zone")
	_check(shapes.has("circle") and shapes.has("ring"), "the centre lights as a circle and the rim as a ring (%s)" % str(shapes.keys()))


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: " + what)
