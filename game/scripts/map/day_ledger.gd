class_name DayLedger
extends RefCounted
## The day in review (issue #937; from #723's "could"): when Sinoi goes to
## bed, a short card before the bedtime scene says what the day brought
## (the fish, the balls in and out, what he owes) and what tomorrow holds
## (the tracked quests, a competition starting, a line ready, word of a
## legend ending, a loan falling due). It only reads what the save keeps,
## and changes no roll (#636).
##
## The save keeps one small thing more, `play.ledger`: {"in", "out" (pearls
## the purse gained and lost today), "last" (the purse when it was last
## counted), "debt" (what he owed when the day began)}. The purse is counted
## every time the game is saved (SaveManager.save_local) and when he sleeps,
## so every sale, fee, meal and payment adds up without each one saying so.
##
##   DayLedger.count(save)                 # after the purse may have changed
##   DayLedger.close_day(save)             # Trip.dawn, before the new day
##   DayLedger.start_day(save)             # Trip.dawn, after it
##   DayLedger.slept(save)                 # Trip.sleep: the card is due
##   DayLedger.pending                     # the card waiting to be shown
##
## Every new day closes the last one (fishing through sunrise too), but only
## a night's sleep shows the card.

## The last day's review (close_day).
static var last := {}
## The card to show at the next chance (Bedtime, or the map for a night
## without the bedtime scene): the last day's review, {} once shown.
static var pending := {}


static func state(save: Dictionary) -> Dictionary:
	var play: Dictionary = save.get("play", {})
	if typeof(play.get("ledger")) != TYPE_DICTIONARY:
		play["ledger"] = {"in": 0, "out": 0, "last": int(save.get("pearls", 0)), "debt": owed(save)}
	return play.ledger


## Everything he owes: Forway and every loan shark.
static func owed(save: Dictionary) -> int:
	if not save.has("play"):
		return 0
	return Loans.forway_owed(save) + Loans.shark_total(save)


## Counts what the purse gained or lost since it was last counted.
static func count(save: Dictionary) -> void:
	if not save.has("play"):
		return
	var s := state(save)
	var now := int(save.get("pearls", 0))
	var change := now - int(s.get("last", now))
	if change > 0:
		s["in"] = int(s.get("in", 0)) + change
	elif change < 0:
		s["out"] = int(s.get("out", 0)) - change
	s["last"] = now


## Whether the player wants the card (Settings › Day in review; the card's
## own "Don't show again").
static func wanted(save: Dictionary) -> bool:
	return bool(save.get("settings", {}).get("day_review", true))


static func set_wanted(save: Dictionary, on: bool) -> void:
	if typeof(save.get("settings")) != TYPE_DICTIONARY:
		save["settings"] = {}
	save.settings["day_review"] = on


## The day ends: its review (kept in `last`), and the day's money starts over.
static func close_day(save: Dictionary) -> Dictionary:
	count(save)
	last = review(save)
	var s := state(save)
	s["in"] = 0
	s["out"] = 0
	return last


## He slept: the last day's card is due, when the player wants it.
static func slept(save: Dictionary) -> void:
	pending = last if wanted(save) else {}


## Takes the waiting card ({} when there's none).
static func take() -> Dictionary:
	var r := pending
	pending = {}
	return r


## A new day begins (after the night's interest): what he owes now is
## the mark the next review compares with.
static func start_day(save: Dictionary) -> void:
	count(save)
	state(save)["debt"] = owed(save)


## The day so far: {"day", "fish" (how many caught), "best" (the best one's
## log entry, or {}), "in", "out", "debt_was", "debt", "tomorrow" (lines)}.
static func review(save: Dictionary) -> Dictionary:
	var s := state(save)
	var day := int(save.play.get("day", 1))
	var fish := 0
	var best: Dictionary = {}
	for c in save.get("catches", []):
		if int(c.get("day", -1)) != day:
			continue
		fish += 1
		if best.is_empty() or _better(c, best):
			best = c
	return {
		"day": day,
		"fish": fish,
		"best": best,
		"in": int(s.get("in", 0)),
		"out": int(s.get("out", 0)),
		"debt_was": int(s.get("debt", 0)),
		"debt": owed(save),
		"tomorrow": tomorrow(save, day + 1),
	}


## The better of two catches: the higher quality, then the bigger.
static func _better(a: Dictionary, b: Dictionary) -> bool:
	if int(a.get("quality", 0)) != int(b.get("quality", 0)):
		return int(a.get("quality", 0)) > int(b.get("quality", 0))
	return float(a.get("size_cm", 0.0)) > float(b.get("size_cm", 0.0))


## What day `day` holds, as lines to read (words in the language now): the
## tracked quests with how close each is, competitions starting, lines ready
## or on their last day, word of a legend ending, loans falling due.
static func tomorrow(save: Dictionary, day: int) -> Array:
	var out: Array = []
	for q in Quests.tracked(save):
		var v := Quests.view(save, q)
		var p: Array = v.get("progress", [])
		var title := str(v.get("title", ""))
		out.append(TranslationServer.translate("Quest: %s (%d of %d)") % [title, int(p[0]), int(p[1])] if p.size() == 2 else TranslationServer.translate("Quest: %s") % title)
	for c in Competitions.on_day(day):
		if not Competitions.on(c, day - 1):
			out.append(TranslationServer.translate("Starts tomorrow: %s at %s") % [TranslationServer.translate(str(c.name)), _place(str(c.place))])
	var rules := Lines.rules()
	for k in Lines.state(save):
		var line: Dictionary = Lines.state(save)[k]
		var age := day - int(line.get("set", 0))
		var place := _place(str(k).get_slice("|", 0))
		if age == int(rules.get("wait", 1)):
			out.append(TranslationServer.translate("A line is ready to run at %s") % place)
		elif age == int(rules.get("keep", 3)):
			out.append(TranslationServer.translate("Last day to run the line at %s") % place)
	for q in Quests.list(save):
		if str(q.kind) == "rumour" and str(q.state) == Quests.OPEN and int(q.get("until", 0)) == day:
			var f := FishCatalog.entry(str(q.get("fish", "")))
			out.append(TranslationServer.translate("Last day of the word about %s at %s") % [FishCatalog.display_name(f) if not f.is_empty() else str(q.fish), _place(str(q.get("place", "")))])
	for region in Loans.loans(save).sharks:
		var loan: Dictionary = Loans.loans(save).sharks[region]
		if int(loan.get("due_day", 0)) == day:
			out.append(TranslationServer.translate("A loan falls due in %s") % Loans.region_name(str(region)))
	return out


static func _place(id: String) -> String:
	return TranslationServer.translate(str(Travel.place(id).get("name", id)))
