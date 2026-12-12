extends SceneTree
## Hold to play (issue #541): in the games listed in hold_to_play.json, a
## finger held still plays the tiring part (Shake Rub rubs by itself, Slide
## Guide glides to where the game wants the finger; Wake Trail left in #588). Off, a
## still finger does what it always did.
##   godot --headless --path game -s res://tests/test_hold_to_play.gd
## Exits with code 1 on failure.

const DT := 1.0 / 60.0

var _failures := 0
var _pad: Node


func _initialize() -> void:
	await process_frame
	_pad = root.get_node("PadInput")
	_pad.reset_controls()
	_pad.set_hold_to_play(false)
	_pad.use("touch")
	_data()
	_setting()
	for id in ["shake_rub", "slide_guide"]:
		var off := _still_finger(id, false)
		var on := _still_finger(id, true)
		print("  %s, a finger held still for 8 s: %.2f off, %.2f on" % [id, off, on])
		_check(on > off + 0.25 and on > 0.2, "%s: holding still fills the meter with Hold to play on (%.2f), not without (%.2f)" % [id, on, off])
	_demo()
	_pad.set_hold_to_play(false)
	_pad.reset_controls()
	if _failures == 0:
		print("All hold to play tests passed.")
	quit(1 if _failures > 0 else 0)


func _data() -> void:
	_check(HoldToPlay.kind("shake_rub") == "rub" and HoldToPlay.kind("slide_guide") == "follow" and HoldToPlay.kind("wake_trail") == "", "Shake Rub and Slide Guide have it; Wake Trail left when it became a snake game (#588)")
	_check(HoldToPlay.kind("tap_tempo") == "", "a rhythm game doesn't")
	for id in HoldToPlay.data().games:
		_check(not FightCatalog.entry(str(id)).is_empty(), "%s is a real game" % id)
		_check(str(HoldToPlay.data().games[id]) in ["rub", "follow"], "%s's kind is rub or follow" % id)


## Off by default, kept with the controls, and Reset to default keeps it.
func _setting() -> void:
	_check(not _pad.hold_to_play and HoldToPlay.kind_for("shake_rub") == "", "off by default")
	_pad.set_hold_to_play(true)
	_check(HoldToPlay.kind_for("shake_rub") == "rub", "on, the games get it")
	_pad.load_controls()
	_check(_pad.hold_to_play, "kept on the device")
	_pad.reset_controls()
	_check(_pad.hold_to_play, "Reset to default keeps it (it isn't a control)")
	_pad.set_hold_to_play(false)


## A finger held still in a corner of the box for 8 seconds: how much of the
## catch meter it fills.
func _still_finger(id: String, hold: bool) -> float:
	_pad.set_hold_to_play(hold)
	var stage := FightStage.new()
	stage.size = Vector2(180, 274)
	root.add_child(stage)
	stage.play(FightCatalog.create(id, stage.pad_side(), {"seed": 3}, 0.4))
	var total := [0.0]
	stage.changed.connect(func(amount: float) -> void: total[0] += amount)
	var spot := Vector2(stage.pad_side() * 0.15, stage.pad_side() * 0.85)
	stage._press(0, stage.box_rect().position + spot + Vector2(0.0, stage._gap), true)
	for i in int(8.0 / DT):
		stage._process(DT)
	stage._press(0, stage.box_rect().position + spot + Vector2(0.0, stage._gap), false)
	stage.queue_free()
	return total[0]


## The Demo (the intro card's preview, Debug › Demo) never uses it.
func _demo() -> void:
	_pad.set_hold_to_play(true)
	var stage := FightStage.new()
	stage.size = Vector2(180, 274)
	stage.demo = true
	root.add_child(stage)
	stage.play(FightCatalog.create("shake_rub", stage.pad_side(), {"seed": 3}, 0.4))
	_check(stage.hold_kind() == "", "the Demo plays without it")
	stage.queue_free()
	_pad.set_hold_to_play(false)


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		print("FAIL: ", label)
