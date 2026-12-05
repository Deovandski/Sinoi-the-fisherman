class_name BuffChips
extends RefCounted
## Small chips for what gear does (issue #245): an icon and a number, so
## the market shows buffs instead of sentences. Each chip's `about` is the
## one line shown when the chip is tapped.
##
##   for chip in BuffChips.of(Gear.entry("rod_light_amethyst")):
##       row.add_child(BuffChips.make(chip, func(about): info.text = about))


## The chips for a gear entry: [{"icon", "text", "about"}].
static func of(e: Dictionary) -> Array:
	var out := []
	if e.has("weight"):
		out.append({"icon": HudIcons.icon("weight"), "text": TranslationServer.translate(Gear.weight_name(str(e.weight))), "about": Gear.lands_text(str(e.weight))})
		var ease := roundi(float(e.get("ease", 0.0)) * 100.0)
		if ease > 0:
			out.append({"icon": HudIcons.icon("ease"), "text": "%d%%" % ease, "about": TranslationServer.translate("Fights %d%% easier.") % ease})
	if e.has("energy"):
		out.append({"icon": HudIcons.icon("energy"), "text": "%d%%" % roundi(float(e.energy) * 100.0), "about": TranslationServer.translate("Sinoi wakes with at least %d%% energy after a night in it.") % roundi(float(e.energy) * 100.0)})
	if e.has("head_start"):
		out.append({"icon": HudIcons.icon("head_start"), "text": "+%d%%" % roundi(float(e.head_start) * 100.0), "about": Gear.about(e)})
	var said := TranslationServer.translate(str(e.get("about", "")))
	if float(e.get("quality", 0.0)) > 0.0:
		out.append({"icon": HudIcons.icon("quality"), "text": "+%d%%" % roundi(float(e.quality) * 100.0), "about": said})
	if float(e.get("pearls_bonus", 0.0)) > 0.0:
		out.append({"icon": Money.icon("pearl", 9), "text": "+%d%%" % roundi(float(e.pearls_bonus) * 100.0), "about": said})
	if float(e.get("rarity", 0.0)) > 0.0:
		out.append({"icon": HudIcons.icon("rarity"), "text": "+%d%%" % roundi(float(e.rarity) * 100.0), "about": said})
	return out


## A chip: a flat button with the icon and the text; pressing it calls
## `on_about` with the chip's line.
static func make(chip: Dictionary, on_about: Callable, color := Color("9fc3d6")) -> Button:
	var b := Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 11)
	var box := StyleBoxFlat.new()
	box.bg_color = Color("121a2c")
	box.set_corner_radius_all(3)
	box.content_margin_left = 2
	box.content_margin_right = 3
	for state in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(state, box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 2
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	if chip.get("icon") != null:
		var pic := TextureRect.new()
		pic.texture = chip.icon
		pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(pic)
	if str(chip.get("text", "")) != "":
		var label := UiParts.small_label(color)
		label.text = str(chip.text)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(label)
	b.add_child(row)
	var about := str(chip.get("about", ""))
	b.tooltip_text = about
	b.pressed.connect(func(): on_about.call(about))
	# The button sizes to what it holds.
	row.resized.connect(func(): b.custom_minimum_size = Vector2(row.get_combined_minimum_size().x + 5, maxf(11.0, row.get_combined_minimum_size().y)))
	return b
