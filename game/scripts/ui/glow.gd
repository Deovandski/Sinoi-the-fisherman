class_name Glow
extends RefCounted
## A yellow glow that says "press this" (issue #724, then #854): a yellow
## frame round each control, and the control glowing yellow on and off. With
## several, the glow moves from one to the next in turn (Deovandski: "cycle
## the highlight through them, same one used on the fishing on the game start
## screen"). With Reduce flashing and motion it holds still: every one lit,
## steady.
##
##   Glow.on([go_fishing])            # Sanbi's Go fishing button in a new game
##   Glow.on([fish, market, sleep])   # the first fish card's three tiles, in turn

const LIT := Color(1.7, 1.45, 0.55)
const STEP := 0.4   # seconds up, and seconds down again


static func on(controls: Array) -> void:
	var list := controls.filter(func(c): return c is Control and is_instance_valid(c))
	if list.is_empty():
		return
	for c in list:
		_frame(c)
	if AccessSettings.calm:
		for c in list:
			(c as Control).self_modulate = LIT
		return
	var t := (list[0] as Control).create_tween().set_loops()
	for c in list:
		t.tween_property(c, "self_modulate", LIT, STEP)
		t.tween_property(c, "self_modulate", Color.WHITE, STEP)


static func _frame(c: Control) -> void:
	var frame := Panel.new()
	var style := StyleBoxFlat.new()
	style.draw_center = false
	style.border_color = Color("ffd166")
	style.set_border_width_all(1)
	style.set_corner_radius_all(2)
	style.set_expand_margin_all(2)
	frame.add_theme_stylebox_override("panel", style)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.add_child(frame)
