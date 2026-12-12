class_name UiTheme
extends RefCounted
## Placeholder theme until the illustrator's UI kit (9-slice panels and
## buttons) arrives. Sizes are in base pixels (180 x 320 screen).


static func build() -> Theme:
	var theme := Theme.new()
	theme.default_font_size = 9

	# Driftwood (issue #577; Deovandski picked it of three mocks): 9-slice
	# frames from assets/placeholder/ui/button_<state>.png, through Art, so the
	# illustrator's UI kit replaces them by name.
	var normal := _frame("normal")
	var hover := _frame("hover")
	var pressed := _frame("pressed")
	theme.set_stylebox("normal", "Button", normal)
	theme.set_stylebox("hover", "Button", hover)
	theme.set_stylebox("pressed", "Button", pressed)
	theme.set_stylebox("disabled", "Button", _frame("disabled"))
	theme.set_color("font_disabled_color", "Button", Color("b8a89c"))
	theme.set_stylebox("focus", "Button", _box(Color(0, 0, 0, 0), Color("f3e3b3")))
	theme.set_color("font_color", "Button", Color("eef6fa"))
	theme.set_color("font_pressed_color", "Button", Color("f3e3b3"))
	theme.set_font_size("font_size", "Button", 9)

	# Drop-downs (fight-box and fish pickers).
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		theme.set_stylebox(state, "OptionButton", {"normal": normal, "hover": hover, "pressed": pressed, "disabled": _frame("disabled")}.get(state, _box(Color(0, 0, 0, 0), Color("f3e3b3"))))
	theme.set_color("font_color", "OptionButton", Color("f3e3b3"))
	theme.set_color("font_hover_color", "OptionButton", Color("ffffff"))
	theme.set_color("font_pressed_color", "OptionButton", Color("ffd166"))
	theme.set_font_size("font_size", "OptionButton", 8)
	var panel := _box(Color("0d1b2a"), Color("ffd166"))
	panel.content_margin_top = 3
	panel.content_margin_bottom = 3
	theme.set_stylebox("panel", "PopupMenu", panel)
	theme.set_stylebox("hover", "PopupMenu", _box(Color("23415a"), Color("23415a")))
	theme.set_color("font_color", "PopupMenu", Color("c9dbe4"))
	theme.set_color("font_hover_color", "PopupMenu", Color("ffd166"))
	theme.set_font_size("font_size", "PopupMenu", 8)
	theme.set_constant("v_separation", "PopupMenu", 4)
	return theme


const BUTTON_ART := "res://assets/placeholder/ui/button_%s.png"


## A button frame: the picture's 5 px corners kept, its middle stretched.
static func _frame(state: String) -> StyleBoxTexture:
	var box := StyleBoxTexture.new()
	box.texture = Art.tex(BUTTON_ART % state)
	box.set_texture_margin_all(5)
	box.content_margin_left = 6
	box.content_margin_right = 6
	box.content_margin_top = 2
	box.content_margin_bottom = 3   # the lip under the plank
	return box


static func _box(fill: Color, border: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(1)
	box.set_corner_radius_all(2)
	box.content_margin_left = 6
	box.content_margin_right = 6
	box.content_margin_top = 2
	box.content_margin_bottom = 2
	return box
