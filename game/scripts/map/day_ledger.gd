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
##
## A trip has a card of its own, the end of trip: a fishing trip or the road
## between towns, from the pearls he paid to set out to the last fish or the
## last circle. Its nights (on deck, a camp, a road inn) leave no day in
## review: that card used to wait until he was back and then told of a day
## before the trip was over. `play.ledger.trip` is the trip under way:
## {"kind" ("fishing" or "road"), "place", "spot", "water", "day", "minute"
## (when he set out), "in", "out", "debt", "caught" (CatchLog.total() then)}.
##
##   DayLedger.start_trip(save, "road", here)   # before he pays: Trip.start, Travel.go
##   DayLedger.end_trip(save)              # Trip.end, the road's end: the card is due
##   DayLedger.take_due()                  # the cards waiting, in order

## The last day's review (close_day).
static var last := {}
## The card to show at the next chance (Bedtime, or the map for a night
## without the bedtime scene): the last day's review, {} once shown.
static var pending := {}
## The end of trip card to show at the next chance, {} once shown.
static var trip_pending := {}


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
		_add(s, "in", change)
	elif change < 0:
		_add(s, "out", -change)
	s["last"] = now


## Pearls into the day's total, and the trip's while he's on one.
static func _add(s: Dictionary, key: String, pearls: int) -> void:
	s[key] = int(s.get(key, 0)) + pearls
	if on_trip(s):
		s.trip[key] = int(s.trip.get(key, 0)) + pearls


static func on_trip(s: Dictionary) -> bool:
	return s.get("trip") is Dictionary and not (s.trip as Dictionary).is_empty()


## Whether the player wants the card (Settings › Day in review; the card's
## own "Don't show again").
static func wanted(save: Dictionary) -> bool:
	return bool(save.get("settings", {}).get("day_review", true))


static func set_wanted(save: Dictionary, on: bool) -> void:
	if typeof(save.get("settings")) != TYPE_DICTIONARY:
		save["settings"] = {}
	save.settings["day_review"] = on


## The same for the end of trip card.
static func trip_wanted(save: Dictionary) -> bool:
	return bool(save.get("settings", {}).get("trip_review", true))


static func set_trip_wanted(save: Dictionary, on: bool) -> void:
	if typeof(save.get("settings")) != TYPE_DICTIONARY:
		save["settings"] = {}
	save.settings["trip_review"] = on


## The day ends: its review (kept in `last`), and the day's money starts over.
static func close_day(save: Dictionary) -> Dictionary:
	count(save)
	last = review(save)
	var s := state(save)
	s["in"] = 0
	s["out"] = 0
	return last


## He slept: the last day's card is due, when the player wants it. Not for a
## night on a trip: its days are in the end of trip card.
static func slept(save: Dictionary) -> void:
	pending = last if wanted(save) and not on_trip(state(save)) else {}


## Takes the waiting day in review ({} when there's none).
static func take() -> Dictionary:
	var r := pending
	pending = {}
	return r


## Nothing waits any more: a new game, or a new trip (a card left over from
## before it would tell of the wrong days).
static func forget() -> void:
	pending = {}
	trip_pending = {}


## He sets out, before he pays: what the trip brings and costs counts from here.
static func start_trip(save: Dictionary, kind: String, place: String, spot := "", water := "") -> void:
	if not save.has("play"):
		return
	forget()
	count(save)
	state(save)["trip"] = {"kind": kind, "place": place, "spot": spot, "water": water,
		"day": int(save.play.get("day", 1)), "minute": TimeKeeper.minute(save),
		"in": 0, "out": 0, "debt": owed(save), "caught": CatchLog.total(save)}


## The trip is over: its card is due, when the player wants it and something
## happened on it (he didn't turn straight back). Nothing without a trip. The
## map calls it too, for a trip that stopped some other way (the sharks came,
## or the game was closed while he fished).
static func end_trip(save: Dictionary) -> void:
	if not save.has("play") or not on_trip(state(save)):
		return
	count(save)
	var r := trip_review(save)
	var idle: bool = int(r.fish) == 0 and int(r.nights) == 0 \
			and is_equal_approx(float(state(save).trip.get("minute", 0.0)), TimeKeeper.minute(save))
	state(save).erase("trip")
	trip_pending = r if trip_wanted(save) and not idle else {}


## Is a card waiting?
static func due() -> bool:
	return not pending.is_empty() or not trip_pending.is_empty()


## The cards waiting, in the order to show them: [{"trip": bool, "review"}].
## When both wait (he went straight from the trip to bed), the day in review
## already tells all of a trip that began and ended that day.
static func take_due() -> Array:
	var out := []
	var trip := trip_pending
	var day := take()
	trip_pending = {}
	if not trip.is_empty() and (day.is_empty() or int(trip.nights) > 0):
		out.append({"trip": true, "review": trip})
	if not day.is_empty():
		out.append({"trip": false, "review": day})
	return out


## The trip so far: {"kind", "place", "spot", "water", "to" (where he is),
## "day", "until", "nights", "fish" (how many caught), "best" (as in
## review()), "kinds" ([[fish id, how many], ..], the most caught first),
## "in", "out", "debt_was", "debt"}.
static func trip_review(save: Dictionary) -> Dictionary:
	var t: Dictionary = state(save).get("trip", {})
	var day := int(save.play.get("day", 1))
	var fish := maxi(CatchLog.total(save) - int(t.get("caught", 0)), 0)
	var log: Array = save.get("catches", [])
	var best: Dictionary = {}
	var counts := {}
	for c in log.slice(maxi(log.size() - fish, 0)):
		var id := str(c.get("fish", ""))
		counts[id] = int(counts.get(id, 0)) + 1
		if best.is_empty() or _better(c, best):
			best = c
	var kinds := counts.keys().map(func(id): return [id, counts[id]])
	kinds.sort_custom(func(a, b): return int(a[1]) > int(b[1]) or (int(a[1]) == int(b[1]) and str(a[0]) < str(b[0])))
	return {
		"kind": str(t.get("kind", "fishing")),
		"place": str(t.get("place", "")),
		"spot": str(t.get("spot", "")),
		"water": str(t.get("water", "")),
		"to": str(save.get("location", "")),
		"day": int(t.get("day", day)),
		"until": day,
		"nights": day - int(t.get("day", day)),
		"fish": fish,
		"best": best,
		"kinds": kinds,
		"in": int(t.get("in", 0)),
		"out": int(t.get("out", 0)),
		"debt_was": int(t.get("debt", 0)),
		"debt": owed(save),
	}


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
		if str(q.state) != Quests.OPEN:
			continue   # a done first step stays tracked (#855), but there's nothing left to do on it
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
