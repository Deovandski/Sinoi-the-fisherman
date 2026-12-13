class_name MapFishPanel
extends OverlayPanel
## A place's fish chips as a group (Deovandski, 2026-12-13, #789: with a
## controller, "instead of a step by step thing, it opens the fish chips
## within a city as a group"): the map's row under the place's name, in a
## panel the controller can move through. A opens a fish's pop-up, B closes.
## Opened from the map with Today's fish (X, or F on the keyboard).
##
##   OverlayPanel.open(MapFishPanel.new("Sanbi"), self)

var place := ""
var _chips: Array = []


func _init(p_place := "") -> void:
	place = p_place


func build() -> void:
	super.build()
	var save: Dictionary = SaveManager.data
	var town := tr(str(Travel.place(place).get("name", place)))
	box.add_child(UiParts.line(tr("Today's fish at %s") % town, 9, Color("ffd166")))
	var rows := MapFish.at(save, place)
	if rows.is_empty():
		box.add_child(UiParts.paragraph(tr("Nothing biting more than usual here today."), 7, Color("c0cbdc")))
		return
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 2)
	flow.add_theme_constant_override("v_separation", 2)
	box.add_child(flow)
	for f in rows:
		var id := str(f.id)
		var chip := FishChips.Chip.new(FishCatalog.art("hash_sanbi" if id == "hash" else id, 12), 1, bool(f.dark))
		chip.focus_mode = Control.FOCUS_ALL
		chip.tapped.connect(_open.bind(id, f.reasons))
		flow.add_child(chip)
		_chips.append(chip)
	box.add_child(UiParts.paragraph(tr("Biting more here today, from the weather and the season."), 6, Color("8b9bb4")))
	(func():
		if not _chips.is_empty() and is_instance_valid(_chips[0]):
			_chips[0].grab_focus()).call_deferred()


func _open(id: String, reasons: Array) -> void:
	FishPopup.show_for(self, id, {"save": SaveManager.data, "place": place, "mark": 1, "reasons": reasons, "journal": true})


## A presses the focused chip (its tap).
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept"):
		for c in _chips:
			if is_instance_valid(c) and c.has_focus():
				c.tapped.emit()
				get_viewport().set_input_as_handled()
				return
