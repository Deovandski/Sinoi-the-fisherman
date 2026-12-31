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
## Since #826 (Deovandski: "Remove the option for custom goals/your own goals
## as supporting that whole custom system is simply too much for this game",
## and "Allow the user to track up to 5 quests … then it will appear on the
## main world map and fishing combat screens") quests come from the game or
## from an achievement the player picks, and up to MAX_TRACKED are tracked.
## Pure functions on the save. Nothing is required and nothing expires in
## real time; a few end on a day of the game's own ("until").
##
## Kinds of quest:
## - "contract": the stranger's blood contract, added when Sinoi lends to him
##   (Deovandski, on #723: "the stranger borrowing money will be a quest, and
##   if the user accepts it becomes trackable there. If the person pays or not,
##   is notified on the quest, not on the embassy screen").
## - "achievement": a step toward an achievement the player picked; done when
##   it unlocks.
## - "intro": a step of the intro quest line (IntroQuests, issue #887).
## - "wish": Itanema wants a toy (ItanemaWish, issue #962): done when it reaches
##   her in time, failed when its last day passes.
## - "rumour": word on the road that a legendary fish was seen at a place
##   (#828, the road half of #728): its legends bite more often there until
##   "until"; done when that legend is landed there, failed when the word
##   goes cold.
## - "science": a request of Forway's scientist the player made a quest at her
##   table (Science): done when it's handed over, failed when its month ends.
##
##   Quests.add_achievement(save, "first_bite")
##   Quests.track(save, id, true)   # false when MAX_TRACKED are tracked already
##   Quests.tracked(save)           # what the map and the fishing screen show
##   Quests.view(save, q)           # its title, text, progress and icon, for the screen
##
## In the save, play.quests: {"list": [{"id", "kind", "state" ("open", "done",
## "failed"), "tracked", "news", "day", and the kind's own: "ach", "amount",
## "due", "back", "fish", "place", "until", "step", "stage", "base", "request",
## "items", "paid"}], "next": the next id, "intro": IntroQuests' own (the stage
## handed out, the end card shown)}.
##
## The intro quest line (the first steps of #840, then Zico's gift and
## Itanema's Finger Cakes, #887) is IntroQuests' (data/intro_quests.json):
## refresh() hands its stages out and ticks its steps off.

const OPEN := "open"
const DONE := "done"
const FAILED := "failed"
const MAX_TRACKED := 5   # Deovandski: "track up to 5 quests"


static func state(save: Dictionary) -> Dictionary:
	var play: Dictionary = save.get("play", {})
	if typeof(play.get("quests")) != TYPE_DICTIONARY:
		play["quests"] = {"list": [], "next": 1}
	return play.quests


static func list(save: Dictionary) -> Array:
	return state(save).list


## Adds a quest; returns its id. Quests the game adds come with news (a gold
## dot until the player has seen them); the player's own don't. One that asks
## to be tracked is, while there's room.
static func add(save: Dictionary, q: Dictionary) -> int:
	var room := tracked(save).size() < MAX_TRACKED
	var s := state(save)
	var id := int(s.get("next", 1))
	s.next = id + 1
	q.id = id
	q.state = OPEN
	q.tracked = bool(q.get("tracked", false)) and room
	q.news = bool(q.get("news", false))
	q.day = int(save.get("play", {}).get("day", 1))
	(s.list as Array).append(q)
	return id


## The stranger's blood contract (Bank.lend): told on the quest when it falls due.
static func add_contract(save: Dictionary, amount: int, due: int) -> int:
	return add(save, {"kind": "contract", "amount": amount, "due": due, "news": true, "tracked": true})


## A step toward achievement `ach_id`, picked in the quest builder.
static func add_achievement(save: Dictionary, ach_id: String) -> int:
	for q in list(save):
		if str(q.get("ach", "")) == ach_id and str(q.state) == OPEN:
			return int(q.id)
	return add(save, {"kind": "achievement", "ach": ach_id, "tracked": true})


## Word of a legendary `fish` at `place` (RoadEvents.legend_word, or
## town_word), holding until day `until`: a tracked quest with news. `from`
## is where Sinoi heard it: "road", "inn" or "meal" (#728), or "finger"
## (Perderhora pointed, #1090). The same word
## again adds nothing (-1 when it's already a quest; heard() tells).
static func add_rumour(save: Dictionary, fish: String, place: String, until: int, from := "road") -> int:
	for q in list(save):
		if str(q.kind) == "rumour" and str(q.state) == OPEN and str(q.get("fish", "")) == fish and str(q.get("place", "")) == place:
			return int(q.id)
	return add(save, {"kind": "rumour", "fish": fish, "place": place, "until": until, "news": true, "tracked": true, "from": from})


## Whether word of a legendary `fish` at `place` is already an open quest.
static func heard(save: Dictionary, fish: String, place: String) -> bool:
	for q in list(save):
		if str(q.kind) == "rumour" and str(q.state) == OPEN and str(q.get("fish", "")) == fish and str(q.get("place", "")) == place:
			return true
	return false


## How many times as often `fish`'s legends bite at `place` on `day`: the
## rumour's boost while an open rumour quest says so, else 1.
static func legend_boost(save: Dictionary, place: String, fish: String, day: int) -> float:
	for q in list(save):
		if str(q.kind) == "rumour" and str(q.state) == OPEN and str(q.get("fish", "")) == fish \
				and str(q.get("place", "")) == place and day <= int(q.get("until", 0)):
			return RoadEvents.legend_boost()
	return 1.0


## A legend of `fish` landed at `place`: its rumour quest is done.
static func legend_landed(save: Dictionary, fish: String, place: String) -> void:
	for q in list(save):
		if str(q.kind) == "rumour" and str(q.state) == OPEN and str(q.get("fish", "")) == fish and str(q.get("place", "")) == place:
			q.state = DONE
			q.tracked = false
			q.news = true


static func find(save: Dictionary, id: int) -> Dictionary:
	for q in list(save):
		if int(q.id) == id:
			return q
	return {}


## Tracks a quest (or stops); false when MAX_TRACKED are tracked already, or
## it isn't open.
static func track(save: Dictionary, id: int, on: bool) -> bool:
	var q := find(save, id)
	if q.is_empty() or (on and str(q.state) != OPEN):
		return false
	if on and not bool(q.get("tracked", false)) and tracked(save).size() >= MAX_TRACKED:
		return false
	q.tracked = on
	return true


## The open quests being tracked, oldest first: what the world map and the
## fishing screen show (QuestTracker).
static func tracked(save: Dictionary) -> Array:
	# A done intro step stays until the rest of its stage is done too (#855).
	var out := list(save).filter(func(q): return bool(q.get("tracked", false)) and (str(q.state) == OPEN or (str(q.kind) == IntroQuests.KIND and str(q.state) == DONE)))
	out.sort_custom(func(a, b): return int(a.id) < int(b.id))
	return out


## Ignores a quest: it's gone from the list. A contract still pays if the
## stranger keeps his word (the embassy's Collect button stays).
static func remove(save: Dictionary, id: int) -> void:
	var s := state(save)
	s.list = (s.list as Array).filter(func(q): return int(q.id) != id)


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


## Brings the quests up to date: the intro quest line's (IntroQuests), an
## achievement that's reached is done, and word of a legend past its days has
## gone cold, like a scientist's request past its month.
static func refresh(save: Dictionary) -> void:
	var today := int(save.get("play", {}).get("day", 1))
	IntroQuests.refresh(save)
	for q in list(save):
		if str(q.kind) in ["rumour", Science.KIND] and str(q.state) == OPEN and today > int(q.get("until", 0)):
			q.state = FAILED
			q.tracked = false
			q.news = true
		if str(q.kind) == "achievement" and str(q.state) == OPEN and Achievements.is_unlocked(save, str(q.ach)):
			q.state = DONE
			q.tracked = false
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
		q.tracked = false


## What the strangers paid back was collected at an embassy: those contracts are done.
static func contracts_collected(save: Dictionary) -> void:
	for q in list(save):
		if str(q.kind) == "contract" and str(q.state) == OPEN and int(q.get("back", 0)) > 0:
			q.state = DONE
			q.tracked = false


## The list in the order it shows: open quests, tracked first, then the
## newest; then the finished ones.
static func ordered(save: Dictionary) -> Array:
	refresh(save)
	var open := list(save).filter(func(q): return str(q.state) == OPEN)
	var finished := list(save).filter(func(q): return str(q.state) != OPEN)
	open.sort_custom(func(a, b): return [bool(a.get("tracked", false)), int(a.id)] > [bool(b.get("tracked", false)), int(b.id)])
	finished.sort_custom(func(a, b): return int(a.id) > int(b.id))
	return open + finished


## The achievements a quest can aim at: locked (Deovandski: "only show locked
## achivements"), and not already a quest.
static func achievements_open(save: Dictionary) -> Array:
	var taken := {}
	for q in list(save):
		if str(q.kind) == "achievement" and str(q.state) == OPEN:
			taken[str(q.ach)] = true
	return Achievements.all().filter(func(a): return not Achievements.is_unlocked(save, str(a.id)) and not taken.has(str(a.id)))


## Every quest there can be, on a fresh copy of the game (Dev Mode › World ›
## Journal, #826; Deovandski: "here all possible quests will be active"): a
## stranger's contract still out and one kept and waiting (both open), a
## broken one (to show how it reads), this month's requests of Forway's
## scientist, and a step toward every achievement, all open. The player's save is never touched.
static func every_quest(base: Dictionary) -> Dictionary:
	var save := base.duplicate(true)
	save.play.quests = {"list": [], "next": 1, "intro": {"stage": IntroQuests.stages().size(), "end": true}}   # the intro line over
	save.achievements = Achievements.new_record()
	var day := int(save.play.get("day", 1))
	add_contract(save, 1250, day + 3)
	var kept := add_contract(save, 400, day + 2)
	find(save, kept).back = 1200
	var broken := add_contract(save, 25, day + 1)
	contract_due(save, broken, false, 0)   # and how a broken one reads, under Finished
	for r in Science.requests(save):   # and this month's requests of the scientist
		Science.add_quest(save, r)
	for a in Achievements.all():
		add_achievement(save, str(a.id))
	return save


## A quest of each kind, tracked, on a copy of `base`: the quest box on Dev
## Mode's world map. One of the first steps (a light, lit), word of a legend, a
## stranger's contract, a toy for Itanema, and an achievement part of the way.
static func one_of_each(base: Dictionary) -> Dictionary:
	var save := base.duplicate(true)
	var day := int(save.play.get("day", 1))
	save.play.quests = {"list": [], "next": 1, "intro": {"stage": 0, "end": true}}
	save.achievements = Achievements.new_record()
	Achievements.record(save).stats["fish_caught"] = 60
	for id in ["catch", "sell"]:   # caught, not sold: the first one's light stays on (#855)
		add(save, {"kind": IntroQuests.KIND, "step": id, "stage": 0, "base": 0, "tracked": id == "catch"})
	add_rumour(save, "sanbi", "Waterfall", day + 9)
	add_contract(save, 400, day + 3)
	var wish := ItanemaWish.of(0)
	if not wish.is_empty():
		add(save, {"kind": ItanemaWish.KIND, "w": 0, "gift": str(wish.gift), "cheap": str(wish.cheap), "dear": str(wish.dear), "until": day + 5, "tracked": true})
	for a in Achievements.all():
		var n := achievement_progress(save, a)
		if int(n[1]) > int(n[0]) and int(n[0]) > 1:
			add_achievement(save, str(a.id))
			break
	return save


## How far toward achievement `a`: [n, goal] (n never past the goal).
static func achievement_progress(save: Dictionary, a: Dictionary) -> Array:
	var goal := Achievements.goal(a)
	return [mini(Achievements.progress(save, a), goal), goal]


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
		IntroQuests.KIND:
			return IntroQuests.view(save, q)
		ItanemaWish.KIND:
			return ItanemaWish.view(save, q)
		Science.KIND:
			return Science.view(save, q)
		"rumour":
			var fish := FishCatalog.entry(str(q.get("fish", "")))
			var name := FishCatalog.display_name(fish) if not fish.is_empty() else str(q.get("fish", ""))
			var place := TranslationServer.translate(str(Travel.place(str(q.get("place", ""))).get("name", q.get("place", ""))))
			var text := ""
			if str(q.state) == DONE:
				text = TranslationServer.translate("You landed the legendary %s at %s.") % [name, place]
			elif str(q.state) == FAILED:
				text = TranslationServer.translate("The word went cold: no legendary %s was landed at %s in time.") % [name, place]
			else:
				var said := TranslationServer.translate("Word on the road: a legendary %s was seen at %s. Its legends bite %d times as often there until %s, on a heavy sapphire rod.")
				match str(q.get("from", "road")):   # where he heard it (#728)
					"inn":
						said = TranslationServer.translate("Word at the inn: a legendary %s was seen at %s. Its legends bite %d times as often there until %s, on a heavy sapphire rod.")
					"meal":
						said = TranslationServer.translate("Word over a meal: a legendary %s was seen at %s. Its legends bite %d times as often there until %s, on a heavy sapphire rod.")
					"finger":   # Perderhora (#1090)
						said = TranslationServer.translate("A finger pointed the way: a legendary %s, at %s. Its legends bite %d times as often there until %s, on a heavy sapphire rod.")
				text = said % [name, place, roundi(RoadEvents.legend_boost()), VrakiDate.text(int(q.get("until", 0)))]
			return {"title": TranslationServer.translate("A legendary %s") % name, "text": text, "progress": [], "icon": FishCatalog.art(str(q.get("fish", "")) + FishCatalog.LEGEND_SUFFIX, 16) if not fish.is_empty() else HudIcons.icon("quest")}
	return {"title": str(q.get("title", "")), "text": str(q.get("text", "")), "progress": [], "icon": HudIcons.icon("quest")}
