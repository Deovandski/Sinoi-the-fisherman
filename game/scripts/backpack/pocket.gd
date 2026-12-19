class_name Pocket
extends RefCounted
## The Pocket (issue #510; Deovandski picked option A, 2026-12-11): what
## Sinoi uses by himself, shown at the top of the backpack so the player
## knows nothing needs pressing (Deovandski: "like Steen where it just auto
## consumed as needed for the sake of reducing micro management"). Steen,
## the days it lasts; each carried item with a "use" (junk.json: Cut Bait,
## Rakuja Gel, the Night-Sight Gel), how many; and what's in use right now. Those items stay in
## the grid, with a gold A badge (BackpackView), and still sell.
##
##   var row := Pocket.row(save, bag)     # NoticeChips: Steen, then the items
##   Pocket.now_line(save)                # "Bait on the hook: 2 bites left"
##   Pocket.is_auto("junk_cut_bait")      # true

## Whether `item` is used by himself (it has a "use" in junk.json).
static func is_auto(item: String) -> bool:
	return Junk.is_junk(item) and str(Junk.entry(item).get("use", "")) != ""


## The items he uses by himself in `bag`, in the order of junk.json, with
## how many: [{"item", "count"}].
static func items(bag: Backpack) -> Array:
	var counts := {}
	for p in bag.fish():
		var id := str(p.item)
		if is_auto(id):
			counts[id] = int(counts.get(id, 0)) + 1
	var out := []
	for e in Junk.items():
		if counts.has(str(e.id)):
			out.append({"item": str(e.id), "count": int(counts[str(e.id)])})
	return out


## When he uses `item`, in a sentence.
static func when(item: String) -> String:
	match str(Junk.entry(item).get("use", "")):
		"bait":
			return TranslationServer.translate("Used by himself on a trip, whenever no bait is on the hook: the next 3 bites come sooner.")
		"gel":
			return TranslationServer.translate("Used by himself on a trip when it snows: snow doesn't make fights harder until the trip ends.")
		"night":
			return TranslationServer.translate("Used by himself on a trip once it's night: night bites come a little sooner until the trip ends.")
		"glow":   # issue #966
			return TranslationServer.translate("Used by himself on a trip at dusk or at night: the fish that eat Hotasol bite more often until the trip ends.")
		"torch":   # issue #967
			return TranslationServer.translate("Used by himself on the road, shaken as a torch: the Blue Wozens at night, a Wozen pack and sea fog are easier, and the Wood People guide him past.")
	return ""


## What a craft has on the line now ("" when nothing).
static func now_line(save: Dictionary) -> String:
	var parts := []
	var bait := Crafting.bait_left(save)
	if bait > 0:
		parts.append(TranslationServer.translate_plural("Bait on the hook: %d bite left.", "Bait on the hook: %d bites left.", bait) % bait)
	if Crafting.has_gel(save):
		parts.append(TranslationServer.translate("Rakuja gel on the reel."))
	if Crafting.has_night_gel(save):
		parts.append(TranslationServer.translate("Night-sight gel under his eyes."))
	if Crafting.has_glow(save):   # issue #966
		parts.append(TranslationServer.translate("Lure glow gel on the lure."))
	return " ".join(parts)


## The Pocket's chips: Steen first (the same chip as the map's), then each
## item he uses by himself, gold, with how many he carries. Tap or hold one
## for when he uses it.
static func row(save: Dictionary, bag: Backpack) -> NoticeChips:
	var chips := NoticeChips.new(HudIcons.icon("auto"))
	var sticks := Steen.sticks(save)
	var gone := Steen.without(save)
	var tone := ""
	if Steen.stage_id(save) == "withdrawn":
		tone = "red"
	elif gone > 0 or sticks == 0:
		tone = "orange"
	chips.chip(HudIcons.icon("steen"), {"text": ("%dd" % sticks) if gone == 0 else ("-%dd" % gone), "tone": tone}, Explainers.steen(save))
	for it in items(bag):
		var id := str(it.item)
		var name := TranslationServer.translate(str(Junk.entry(id).get("name", id)))
		chips.chip(HudIcons.icon(id.trim_prefix(Junk.PREFIX)), {"text": str(it.count), "tone": "gold"},
			{"title": name, "text": when(id), "icon": FishCatalog.art(id, 16)})
	return chips
