extends Control
## Debug › Minigame matrix (#616; Deovandski: "add 'Minigame matrix' where we
## will visualize by each minigame to what fishes it is assigned. You can use
## the chip fish and a # to show which section of the fish fight it is
## assigned to"): every fish game, its light (Ready, Testing, Needs work) and
## how many fish use it, then a chip per fish: its picture and the sections
## of its fight the game plays (#1 is the first). Hold or hover a chip for
## the fish's name. Read from fish.json's `sections`, so it's never typed in.


func _ready() -> void:
	theme = UiTheme.build()
	var bg := ColorRect.new()
	bg.color = Color("0d1b2a")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var top := HBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 2
	top.offset_right = -2
	top.offset_top = 2
	top.offset_bottom = 15
	top.add_theme_constant_override("separation", 6)
	add_child(top)
	top.add_child(UiParts.back_button(tr("< Back"), func(): get_tree().change_scene_to_file("res://scenes/debug.tscn")))
	top.add_child(UiParts.line(tr("Minigame matrix"), 9, Color("f3e3b3")))

	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.offset_top = 18
	scroll.offset_left = 3
	scroll.offset_right = -3
	TapSize.under_bar(scroll)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 3)
	scroll.add_child(column)
	column.add_child(UiParts.paragraph(tr("Each fish game and the fish that fight with it. The number is the section of the fight it plays: #1 is the first.")))

	var uses := matrix()
	for e in FightCatalog.entries():
		var id := str(e.id)
		var fish: Array = uses.get(id, [])
		var head := HBoxContainer.new()
		head.add_theme_constant_override("separation", 3)
		var light := TextureRect.new()
		light.texture = GameStatus.icon(GameStatus.state(id))
		light.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		head.add_child(light)
		var name_label := UiParts.line(tr(str(e.name)), 8, Color("f3e3b3"))
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(name_label)
		head.add_child(UiParts.line(tr_n("%d fish", "%d fish", fish.size()) % fish.size(), 7, Color("8b9bb4")))
		column.add_child(head)
		var chips := HFlowContainer.new()
		chips.add_theme_constant_override("h_separation", 2)
		chips.add_theme_constant_override("v_separation", 2)
		if fish.is_empty():
			chips.add_child(UiParts.small_label(Color("ff9aae")))
			(chips.get_child(0) as Label).text = tr("No fish yet")
		for f in fish:
			chips.add_child(_chip(f))
		column.add_child(chips)


## Every fish game -> [{id, name, sections: [1-based section numbers]}], in
## the fish list's order.
static func matrix() -> Dictionary:
	var out := {}
	for f in FishCatalog.entries():
		var sections: Array = f.get("sections", [])
		var by_mode := {}
		for i in sections.size():
			var mode := str(sections[i].get("mode", ""))
			if not by_mode.has(mode):
				by_mode[mode] = []
			by_mode[mode].append(i + 1)
		for mode in by_mode:
			if not out.has(mode):
				out[mode] = []
			out[mode].append({"id": str(f.id), "name": str(f.get("name", f.id)), "sections": by_mode[mode]})
	return out


## One fish: its picture and "#1" (or "#1 #3"), on a dark tile.
func _chip(f: Dictionary) -> Control:
	var tile := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color("1b2b3c")
	box.border_color = Color("3a5a73")
	box.set_border_width_all(1)
	box.content_margin_left = 2
	box.content_margin_right = 2
	box.content_margin_top = 1
	box.content_margin_bottom = 1
	tile.add_theme_stylebox_override("panel", box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 1)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(row)
	var pic := TextureRect.new()
	pic.texture = FishCatalog.art(str(f.id), 12)
	pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	pic.custom_minimum_size = Vector2(12, 12)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(pic)
	var marks := PackedStringArray()
	for n in f.sections:
		marks.append("#%d" % int(n))
	var label := UiParts.line(" ".join(marks), 7, Color("ffd166"))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(label)
	tile.tooltip_text = tr(str(f.name))
	Explain.attach(tile, tr(str(f.name)), "")
	return tile
