class_name MapFish
extends RefCounted
## Today's fish on the world map (Deovandski, 2026-12-13, #785: "move them
## under the location they appear in in the world map? Right below a
## travelable spot name"): under every place Sinoi can travel to and fish,
## one row of the fish biting more there today, from its weather and the
## season, each fish once (his pick: "One row, no repeats"), and only fish
## that live there. Tapping one opens its pop-up, which says whether it's
## the weather or the season.
##
##   var rows := MapFish.all(save)          # {place: [{"id", "dark", "reasons"}]}
##   var row := MapFish.at(save, "Sanbi")


## Every travelable place with water to fish and something biting more today.
static func all(save: Dictionary) -> Dictionary:
	var out := {}
	for p in Travel.places():
		var id := str(p.id) if typeof(p) == TYPE_DICTIONARY else str(p)
		if Travel.off_limits(id) or Travel.fishing(id).is_empty():
			continue
		var row := at(save, id)
		if not row.is_empty():
			out[id] = row
	return out


## The fish biting more at `place` today: [{"id", "dark" (not caught or
## sensed yet: a silhouette), "reasons": [{"icon", "title", "mark"}]}],
## the weather's first, then the season's.
static func at(save: Dictionary, place: String) -> Array:
	var lives := {}
	var has_hash := false
	for f in FishCatalog.at_place(place):
		lives[str(f.id)] = true
		has_hash = has_hash or f.has("hash_of")
	var day := int(save.get("play", {}).get("day", 1))
	var kind := Weather.at(day, place)
	var season := Seasons.now(save)
	var sources := [
		{"changes": Weather.changes(kind), "icon": Weather.icon(kind), "title": TranslationServer.translate("%s today") % Weather.label(kind)},
		{"changes": Seasons.changes(season), "icon": Seasons.icon(season), "title": Seasons.label(season)},
	]
	var out := []
	var seen := {}
	for s in sources:
		for id in (s.changes as Dictionary).get("more", []):
			var fish := str(id)
			if not (lives.has(fish) or (fish == "hash" and has_hash)):
				continue
			var reason := {"icon": s.icon, "title": s.title, "mark": 1}
			if seen.has(fish):
				(out[seen[fish]].reasons as Array).append(reason)
				continue
			seen[fish] = out.size()
			out.append({"id": fish, "dark": not FishChips._known(save, fish), "reasons": [reason]})
	return out
