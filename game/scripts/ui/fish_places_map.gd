class_name FishPlacesMap
extends MerchantsMap
## The fish on the world map (issue #664; Deovandski: "On journal fish, let's
## have something similar to the merchant version but have a [X | Y] where X is
## the amount of fish discovered and Y is the to be discovered (if a place
## shares a fish, it is double counted)"): the merchants' map, with a badge at
## every place Sinoi can fish: the fish he's found there | the ones still to
## find (FishCatalog.at_place). A fish of two places counts at both. Nothing
## on it can be pressed; the ring is where Sinoi is. The ones still to find
## are red with a (?) after them, for "missing" (Deovandski, 2026-12-13, #781).
##
##   var map := FishPlacesMap.new(save)   # in a VBoxContainer

const FOUND := Color("7fe0a0")
const TO_FIND := Color("8b9bb4")
const MISSING := Color("e43b44")


## How many fish at `place` the journal has, and how many it hasn't.
static func counts(save: Dictionary, place: String) -> Vector2i:
	var journal: Dictionary = save.get("journal", {})
	var found := 0
	var left := 0
	for fish in FishCatalog.at_place(place):
		if int(journal.get(str(fish.id), {}).get("caught", 0)) > 0:
			found += 1
		else:
			left += 1
	return Vector2i(found, left)


func badges() -> Array:
	var out := []
	for id in Travel.places():
		var place := str(id) if typeof(id) == TYPE_STRING else str(id.get("id", ""))
		if Travel.fishing(place).is_empty():
			continue
		var c := counts(_save, place)
		if c.x + c.y == 0:
			continue
		out.append({"place": place, "icon": HudIcons.icon("hook"),
			"parts": parts(c)})
	return out


## A badge's words: found | still to find, the second red with a (?) while
## any are left ("2 | 6(?)"); all found, it's green ("8 | 0").
static func parts(c: Vector2i) -> Array:
	var out := [[str(c.x), FOUND if c.x > 0 else TO_FIND], [" | ", Color("c0cbdc")]]
	if c.y > 0:
		out.append([str(c.y) + "(?)", MISSING])
	else:
		out.append([str(c.y), FOUND])
	return out
