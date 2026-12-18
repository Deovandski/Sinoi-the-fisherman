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
##         "first_day", "biggest", "waters")}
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
	e.last_caught_at = when
	journal[id] = e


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
