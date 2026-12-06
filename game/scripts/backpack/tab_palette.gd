class_name TabPalette
extends OverlayPanel
## Paints a backpack tab (issue #307; Deovandski, 2026-12-05: "paint the
## tabs to whatever color they want"): the eight colours of the tab palette
## and the plain one. Tapping the open tab in the tab bar opens it.
##
##   TabPalette.show_for(view, 1, func(colour: int): ...)   # -1 = plain

var tab := 0
var _on_pick: Callable


static func show_for(from: Node, p_tab: int, on_pick: Callable) -> TabPalette:
	var p := TabPalette.new()
	p.tab = p_tab
	p._on_pick = on_pick
	p.border = Color("ffd166")
	OverlayPanel.open(p, from)
	return p


func build() -> void:
	super.build()
	box.add_child(label(tr("Paint tab %d") % (tab + 1), 9, Color("ffd166")))
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 3)
	grid.add_theme_constant_override("v_separation", 3)
	box.add_child(grid)
	for i in range(-1, BackpackView.TAB_COLOURS.size()):
		var b := Button.new()
		b.custom_minimum_size = Vector2(24, 18)
		b.focus_mode = Control.FOCUS_NONE
		b.tooltip_text = tr("Plain") if i < 0 else tr("Colour %d") % (i + 1)
		var style := StyleBoxFlat.new()
		style.bg_color = BackpackView.tab_colour(i)
		style.border_color = Color("eef6fa")
		style.set_border_width_all(1)
		for state in ["normal", "hover", "pressed", "focus"]:
			b.add_theme_stylebox_override(state, style)
		b.pressed.connect(func():
			_on_pick.call(i)
			close())
		grid.add_child(b)
