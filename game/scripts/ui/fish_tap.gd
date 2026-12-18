class_name FishTap
extends RefCounted
## A tap on a fish picture opens the fish pop-up (issue #940; the same tap
## as on the fish chips, #290): in the calendar's catch lists, the market's
## requests, the embassy's bounties, the Cruros' barter, the scientist's
## requests and the catch card. A drag (scrolling a list) isn't a tap. A
## controller reaches the picture and A taps it (PadInput's "pad_focus").
## Junk, gear and toys aren't fish: nothing happens.
##
##   FishTap.attach(art, "sanbi")                    # the market here, the Journal button on
##   FishTap.attach(art, fish_id, place, false)      # no Journal: leaving would lose something

const SLOP := 6.0   # pixels a finger may move and still tap


static func attach(pic: Control, fish: String, place := "", journal := true) -> void:
	var id := species(fish)
	if id == "":
		return
	pic.mouse_filter = Control.MOUSE_FILTER_STOP
	pic.focus_mode = Control.FOCUS_ALL
	pic.set_meta("pad_focus", true)
	pic.set_meta("fish_tap", id)
	pic.gui_input.connect(func(event: InputEvent) -> void:
		if not (event is InputEventMouseButton) or event.button_index != MOUSE_BUTTON_LEFT:
			return
		if event.pressed:
			pic.set_meta("fish_tap_at", event.position)
		elif pic.has_meta("fish_tap_at"):
			var at: Vector2 = pic.get_meta("fish_tap_at")
			pic.remove_meta("fish_tap_at")
			if at.distance_to(event.position) <= SLOP:
				open(pic, id, place, journal)
				pic.accept_event())


## Opens the fish pop-up for `fish` over `from`'s screen.
## `save` defaults to the game's (SaveManager).
static func open(from: Node, fish: String, place := "", journal := true, save: Dictionary = {}) -> FishPopup:
	if save.is_empty():
		var sm := from.get_node_or_null("/root/SaveManager")
		save = sm.data if sm != null else {}
	return FishPopup.show_for(from, species(fish), {
		"save": save,
		"place": place if place != "" else str(save.get("location", "")),
		"mark": 0,
		"say": false,   # no "none of those today": it isn't about today's chips
		"reasons": [],
		"journal": journal,
	})


## The fish a picture's id is ("" for anything else): without "_shiny",
## "_young" or "_legend".
static func species(fish: String) -> String:
	var id := FishCatalog.plain_item(fish).trim_suffix(FishCatalog.YOUNG_SUFFIX).trim_suffix(FishCatalog.LEGEND_SUFFIX)
	if id == "" or Junk.is_junk(id) or Gear.is_gear(id) or FishCatalog.entry(id).is_empty():
		return ""
	return id
