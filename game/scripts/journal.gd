class_name Journal
extends RefCounted
## The fishing journal: one entry per fish species caught, kept in the save
## ("journal"). Decided by Deovandski (2026-11-22): the journal shows, for
## each fish caught, how many, the biggest catch, and the average payoff in
## pearls. Each entry also keeps the totals needed to update it, so the
## journal stays right even if the catch log is trimmed one day.
##
## Entry: {"caught", "pearls_total", "biggest_cm", "biggest_quality",
##         "best_quality", "first_caught_at", "last_caught_at"(, "shiny",
##         "first_day", "biggest", "waters", "places")}
##
## "places" (issue #954): its records at each place it was caught, by place id:
## {"caught", "biggest_cm", "best_quality", "first_day"}. news() says which
## records a catch is about to break, for the catch card's "New record!".
##
## "waters" (issue #923): the World Lore water regions (waters.json ids) it was
## caught in, in the order first caught there: the Journal's water chips show
## those in gold.
##
## "biggest" (issue #727, the Journal's photo): where and when the biggest one
## was caught: {"day", "place", "spot", "night", "shiny", "legend"}, as far as
## its catch said.
##
## It outlives a game over (issue #726): a new game keeps the Journal, so
## each entry keeps its own first day ("first_day", the game day), which the
## catch log, cleared for a new game, can't give any more.


## Adds one catch (a catch-log entry) to `journal` in place.
static func record(journal: Dictionary, catch_entry: Dictionary) -> void:
	var id := str(catch_entry.get("fish", ""))
	if id.is_empty():
		return
	var when := str(catch_entry.get("caught_at", ""))
	var e: Dictionary = journal.get(id, {
		"caught": 0, "pearls_total": 0, "biggest_cm": 0.0, "biggest_quality": 0,
		"best_quality": 0, "first_caught_at": when, "last_caught_at": when,
	})
	var size := float(catch_entry.get("size_cm", 0.0))
	var quality := int(catch_entry.get("quality", 0))
	e.caught = int(e.caught) + 1
	e.pearls_total = int(e.pearls_total) + int(catch_entry.get("pearls", 0))
	if size > float(e.biggest_cm):
		e.biggest_cm = size
		e.biggest_quality = quality
		e["biggest"] = biggest_of(catch_entry)
	e.best_quality = maxi(int(e.best_quality), quality)
	if bool(catch_entry.get("shiny", false)):   # Fost Run's shiny version (issue #360)
		e["shiny"] = int(e.get("shiny", 0)) + 1
	if str(e.first_caught_at).is_empty():
		e.first_caught_at = when
	var water := str(catch_entry.get("water", ""))
	if water != "":
		var waters: Array = e.get("waters", [])
		if not waters.has(water):
			waters.append(water)
		e["waters"] = waters
	if catch_entry.has("day") and not e.has("first_day"):   # the first one, even across games
		e["first_day"] = int(catch_entry.day)
	var place := str(catch_entry.get("place", ""))
	if place != "":   # its record at this place (#954)
		var places: Dictionary = e.get("places", {})
		var p: Dictionary = places.get(place, {"caught": 0, "biggest_cm": 0.0, "best_quality": 0})
		p.caught = int(p.caught) + 1
		p.biggest_cm = maxf(float(p.biggest_cm), size)
		p.best_quality = maxi(int(p.best_quality), quality)
		if catch_entry.has("day") and not p.has("first_day"):
			p["first_day"] = int(catch_entry.day)
		places[place] = p
		e["places"] = places
	e.last_caught_at = when
	journal[id] = e


## The records a catch breaks (issue #954), before it's recorded: "biggest"
## (bigger than any before), "place_biggest" (the biggest at this place, not
## the biggest ever), "first_here" (the first of its kind at this place).
## None for the first of a kind at all: that's its own moment.
static func news(journal: Dictionary, catch_entry: Dictionary) -> Array:
	var e: Dictionary = journal.get(str(catch_entry.get("fish", "")), {})
	if e.is_empty() or int(e.get("caught", 0)) == 0:
		return []
	var size := float(catch_entry.get("size_cm", 0.0))
	if size > float(e.get("biggest_cm", 0.0)):
		return ["biggest"]
	var place := str(catch_entry.get("place", ""))
	if place == "":
		return []
	var p: Dictionary = (e.get("places", {}) as Dictionary).get(place, {})
	if p.is_empty():
		return ["first_here"]
	if size > float(p.get("biggest_cm", 0.0)):
		return ["place_biggest"]
	return []


## A record in words for the catch card: "New record! The biggest Sanbi yet."
static func news_text(kind: String, fish_name: String, place_name: String) -> String:
	match kind:
		"biggest":
			return TranslationServer.translate("New record! The biggest %s yet.") % fish_name
		"place_biggest":
			return TranslationServer.translate("New record! The biggest %s at %s.") % [fish_name, place_name]
		"first_here":
			return TranslationServer.translate("The first %s at %s!") % [fish_name, place_name]
	return ""


## A fish's records at each place it was caught (issue #954), for the
## explain box: a line a place, biggest first: how many, the biggest and the
## best quality.
static func records_info(fish: Dictionary, e: Dictionary) -> Dictionary:
	var names: Array = FishCatalog.rewards().get("quality_names", ["Normal"])
	var places: Dictionary = e.get("places", {})
	var ids := places.keys()
	ids.sort_custom(func(a, b): return float(places[a].get("biggest_cm", 0.0)) > float(places[b].get("biggest_cm", 0.0)))
	var lines := []
	for id in ids:
		var p: Dictionary = places[id]
		var best := TranslationServer.translate(str(names[clampi(int(p.get("best_quality", 0)), 0, names.size() - 1)]))
		lines.append(TranslationServer.translate("%s: %d caught, biggest %.1f cm, best %s") % [TranslationServer.translate(str(Travel.place(str(id)).get("name", id))),
			int(p.get("caught", 0)), float(p.get("biggest_cm", 0.0)), best])
	return {"title": TranslationServer.translate("%s: records by place") % TranslationServer.translate(str(fish.get("name", ""))), "icon": HudIcons.icon("ruler"), "text": "\n".join(lines)}


## Where and when a catch was made, for the Journal's photo (#727): only the
## keys the catch has.
static func biggest_of(catch_entry: Dictionary) -> Dictionary:
	var out := {}
	for key in ["day", "place", "spot"]:
		if catch_entry.has(key):
			out[key] = catch_entry[key]
	for key in ["night", "shiny", "legend"]:
		if bool(catch_entry.get(key, false)):
			out[key] = true
	return out


## Builds a journal from a whole catch log (used to upgrade older saves).
static func rebuild(catches: Array) -> Dictionary:
	var journal := {}
	for c in catches:
		if typeof(c) == TYPE_DICTIONARY:
			record(journal, c)
	return journal


## The game day `fish` was first caught on, from the catch log, or -1 when
## the log doesn't say (issue #445: the journal's tile shows it as a Vraki date).
static func first_day(catches: Array, fish: String) -> int:
	var first := -1
	for c in catches:
		if typeof(c) == TYPE_DICTIONARY and str(c.get("fish", "")) == fish and c.has("day"):
			var d := int(c.day)
			if first < 0 or d < first:
				first = d
	return first


## Average pearls per catch for one entry.
static func average_pearls(entry: Dictionary) -> float:
	var caught := int(entry.get("caught", 0))
	return float(entry.get("pearls_total", 0)) / caught if caught > 0 else 0.0
