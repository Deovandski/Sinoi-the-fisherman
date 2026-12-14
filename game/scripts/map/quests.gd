class_name Quests
extends RefCounted
## The Quests list in the Journal (issue #723; Deovandski, 2026-12-13: "add a
## Quest list to the journal on bottom right. That way users can pin quests
## and do those at whatever thing they want to do. The idea of the game here
## is to not got rail the user towards something. It should let them explore.
## … have an option for the users to add quests, things they want to do. A
## quest builder of sorts, but basically to either get towards the
## achievements, or to build something that they want to do. … they also
## going to have the option to ignore quests if they want.").
## Pure functions on the save. Nothing is required and nothing expires in
## real time.
##
## Kinds of quest:
## - "contract": the stranger's blood contract, added when Sinoi lends to him
##   (Deovandski, on #723: "the stranger borrowing money will be a quest, and
##   if the user accepts it becomes trackable there. If the person pays or not,
##   is notified on the quest, not on the embassy screen").
## - "achievement": a step toward an achievement the player picked; done when
##   it unlocks.
## - "goal": a goal the player wrote; the player says when it's done.
## - "rumour": a legend rumour (#728, to come).
##
##   Quests.add_goal(save, "Catch a Sanbi at night")
##   Quests.add_achievement(save, "first_bite")
##   Quests.pin(save, id, true)
##   Quests.view(save, q)     # its title, text, progress and icon, for the screen
##
## In the save, play.quests: {"list": [{"id", "kind", "state" ("open", "done",
## "failed"), "pinned", "news", "day", and the kind's own: "ach", "text",
## "amount", "due", "back"}], "next": the next id}.

const OPEN := "open"
const DONE := "done"
const FAILED := "failed"


static func state(save: Dictionary) -> Dictionary:
	var play: Dictionary = save.get("play", {})
	if typeof(play.get("quests")) != TYPE_DICTIONARY:
		play["quests"] = {"list": [], "next": 1}
	return play.quests


static func list(save: Dictionary) -> Array:
	return state(save).list


## Adds a quest; returns its id. Quests the game adds come with news (a gold
## dot until the player has seen them); the player's own don't.
static func add(save: Dictionary, q: Dictionary) -> int:
	var s := state(save)
	var id := int(s.get("next", 1))
	s.next = id + 1
	q.id = id
	q.state = OPEN
	q.pinned = bool(q.get("pinned", false))
	q.news = bool(q.get("news", false))
	q.day = int(save.get("play", {}).get("day", 1))
	(s.list as Array).append(q)
	return id


## The stranger's blood contract (Bank.lend): told on the quest when it falls due.
static func add_contract(save: Dictionary, amount: int, due: int) -> int:
	return add(save, {"kind": "contract", "amount": amount, "due": due, "news": true, "pinned": true})


## A step toward achievement `ach_id`, picked in the quest builder.
static func add_achievement(save: Dictionary, ach_id: String) -> int:
	for q in list(save):
		if str(q.get("ach", "")) == ach_id and str(q.state) == OPEN:
			return int(q.id)
	return add(save, {"kind": "achievement", "ach": ach_id, "pinned": true})


## A goal the player wrote in the quest builder.
static func add_goal(save: Dictionary, text: String) -> int:
	text = text.strip_edges().left(80)
	if text == "":
		return 0
	return add(save, {"kind": "goal", "text": text, "pinned": true})


static func find(save: Dictionary, id: int) -> Dictionary:
	for q in list(save):
		if int(q.id) == id:
			return q
	return {}


static func pin(save: Dictionary, id: int, on: bool) -> void:
	var q := find(save, id)
	if not q.is_empty():
		q.pinned = on


## Ignores a quest: it's gone from the list. A contract still pays if the
## stranger keeps his word (the embassy's Collect button stays).
static func remove(save: Dictionary, id: int) -> void:
	var s := state(save)
	s.list = (s.list as Array).filter(func(q): return int(q.id) != id)


## The player says a goal is done.
static func finish(save: Dictionary, id: int) -> void:
	var q := find(save, id)
	if not q.is_empty() and str(q.state) == OPEN:
		q.state = DONE
		q.pinned = false


## The player has looked at the list: the gold dots go.
static func seen(save: Dictionary) -> void:
	for q in list(save):
		q.news = false


## Quests with something new to say (a contract that fell due, a quest the
## game added): the Journal's Quests button and the map's Journal button show
## a gold dot while there are any.
static func news_count(save: Dictionary) -> int:
	refresh(save)
	return list(save).filter(func(q): return bool(q.get("news", false))).size()


## Brings the quests up to date: an achievement that unlocked is done.
static func refresh(save: Dictionary) -> void:
	for q in list(save):
		if str(q.kind) == "achievement" and str(q.state) == OPEN and Achievements.is_unlocked(save, str(q.ach)):
			q.state = DONE
			q.pinned = false
			q.news = true


## A blood contract fell due (Bank.overnight): kept, and Forway holds `back`
## at any embassy; or broken, and the balls are gone.
static func contract_due(save: Dictionary, id: int, kept: bool, back: int) -> void:
	var q := find(save, id)
	if q.is_empty():
		return
	q.news = true
	if kept:
		q.back = back
	else:
		q.state = FAILED
		q.pinned = false


## What the strangers paid back was collected at an embassy: those contracts are done.
static func contracts_collected(save: Dictionary) -> void:
	for q in list(save):
		if str(q.kind) == "contract" and str(q.state) == OPEN and int(q.get("back", 0)) > 0:
			q.state = DONE
			q.pinned = false


## The list in the order it shows: open quests, pinned first, then the
## newest; then the finished ones.
static func ordered(save: Dictionary) -> Array:
	refresh(save)
	var open := list(save).filter(func(q): return str(q.state) == OPEN)
	var finished := list(save).filter(func(q): return str(q.state) != OPEN)
	open.sort_custom(func(a, b): return [bool(a.pinned), int(a.id)] > [bool(b.pinned), int(b.id)])
	finished.sort_custom(func(a, b): return int(a.id) > int(b.id))
	return open + finished


## The achievements a quest can aim at: not unlocked yet, and not already a quest.
static func achievements_open(save: Dictionary) -> Array:
	var taken := {}
	for q in list(save):
		if str(q.kind) == "achievement" and str(q.state) == OPEN:
			taken[str(q.ach)] = true
	return Achievements.all().filter(func(a): return not Achievements.is_unlocked(save, str(a.id)) and not taken.has(str(a.id)))


## What a quest says on the screen: {"title", "text", "amounts" (balls drawn
## into the text's "%s", Money.text; none for most), "progress": [n, goal]
## or [], "icon"}. Words come from tr() here, so a quest reads in the
## language picked now.
static func view(save: Dictionary, q: Dictionary) -> Dictionary:
	match str(q.kind):
		"contract":
			# The amounts are drawn with their balls (Money.text): "%s" in the words.
			var amount := int(q.get("amount", 0))
			var text := ""
			var amounts := [amount]
			if str(q.state) == FAILED:
				text = TranslationServer.translate("He never came back. The %s you lent are gone.")
			elif str(q.state) == DONE:
				text = TranslationServer.translate("He kept his word, and you collected %s.")
				amounts = [int(q.get("back", 0))]
			elif int(q.get("back", 0)) > 0:
				text = TranslationServer.translate("He kept his word: collect %s at any Forway embassy.")
				amounts = [int(q.back)]
			else:
				text = (TranslationServer.translate("You lent %s to a stranger on a blood contract. Due back %s.") % ["%s", VrakiDate.text(int(q.get("due", 0)))]).replace("..", ".")
			return {"title": TranslationServer.translate("A stranger's blood contract"), "text": text, "amounts": amounts, "progress": [], "icon": HudIcons.icon("quest")}
		"achievement":
			var a := Achievements.entry(str(q.ach))
			var goal := Achievements.goal(a)
			var n := mini(Achievements.progress(save, a), goal)
			return {"title": TranslationServer.translate(str(a.get("name", q.ach))), "text": TranslationServer.translate(str(a.get("about", ""))),
				"progress": [n, goal] if goal > 1 else [], "icon": AchievementMedals.texture(a, "unlocked" if str(q.state) == DONE else "locked")}
		"goal":
			return {"title": TranslationServer.translate("Your goal"), "text": str(q.get("text", "")), "progress": [], "icon": HudIcons.icon("star")}
	return {"title": str(q.get("title", "")), "text": str(q.get("text", "")), "progress": [], "icon": HudIcons.icon("quest")}
