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
## real time.
##
## Kinds of quest:
## - "contract": the stranger's blood contract, added when Sinoi lends to him
##   (Deovandski, on #723: "the stranger borrowing money will be a quest, and
##   if the user accepts it becomes trackable there. If the person pays or not,
##   is notified on the quest, not on the embassy screen").
## - "achievement": a step toward an achievement the player picked; done when
##   it unlocks.
## - "rumour": word on the road that a legendary fish was seen at a place
##   (#828, the road half of #728): its legends bite more often there until
##   "until"; done when that legend is landed there, failed when the word
##   goes cold.
##
##   Quests.add_achievement(save, "first_bite")
##   Quests.track(save, id, true)   # false when MAX_TRACKED are tracked already
##   Quests.tracked(save)           # what the map and the fishing screen show
##   Quests.view(save, q)           # its title, text, progress and icon, for the screen
##
## In the save, play.quests: {"list": [{"id", "kind", "state" ("open", "done",
## "failed"), "tracked", "news", "day", and the kind's own: "ach", "amount",
## "due", "back", "fish", "place", "until", "step", "base"}], "next": the next
## id, "first": the first steps were handed out, "first_told": their pop-up
## was shown}.
##
## The first steps (issue #840, Deovandski: "Catch a fish. Sell a fish. Go to
## sleep. Those 3 quests basically stablish the barebone of the game"): a new
## game hands them out, tracked, at its first look at the quests, each with
## where its counter stood ("base"), so a counter carried from an earlier game
## doesn't tick them off. Once all three are done, the map says what's next
## (first_finished, first_told).

const OPEN := "open"
const DONE := "done"
const FAILED := "failed"
const MAX_TRACKED := 5   # Deovandski: "track up to 5 quests"
const FIRST_STEPS := ["catch", "sell", "sleep"]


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


## Word of a legendary `fish` at `place` (RoadEvents.legend_word), holding
## until day `until`: a tracked quest with news. The same word again adds
## nothing.
static func add_rumour(save: Dictionary, fish: String, place: String, until: int) -> int:
	for q in list(save):
		if str(q.kind) == "rumour" and str(q.state) == OPEN and str(q.get("fish", "")) == fish and str(q.get("place", "")) == place:
			return int(q.id)
	return add(save, {"kind": "rumour", "fish": fish, "place": place, "until": until, "news": true, "tracked": true})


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
	# A done first step stays until the other two are done too (#855).
	var out := list(save).filter(func(q): return bool(q.get("tracked", false)) and (str(q.state) == OPEN or (str(q.kind) == "first" and str(q.state) == DONE)))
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


## Brings the quests up to date: a new game's first steps are handed out, a
## first step or an achievement that's reached is done, and word of a legend
## past its days has gone cold.
static func refresh(save: Dictionary) -> void:
	var today := int(save.get("play", {}).get("day", 1))
	var s := state(save)
	if not bool(s.get("first", false)):
		s.first = true
		for step in FIRST_STEPS:
			add(save, {"kind": "first", "step": step, "base": first_count(save, step), "news": true, "tracked": true})
	for q in list(save):
		if str(q.kind) == "first" and str(q.state) == OPEN and first_count(save, str(q.step)) > float(q.get("base", 0)):
			q.state = DONE   # it stays tracked, its light on, until all three are done (#855)
			q.news = true
		if str(q.kind) == "rumour" and str(q.state) == OPEN and today > int(q.get("until", 0)):
			q.state = FAILED
			q.tracked = false
			q.news = true
		if str(q.kind) == "achievement" and str(q.state) == OPEN and Achievements.is_unlocked(save, str(q.ach)):
			q.state = DONE
			q.tracked = false
			q.news = true
	# The first steps leave the tracker together, once all three are done
	# (#855): until then a done one shows with its light on.
	var firsts := list(save).filter(func(q): return str(q.kind) == "first")
	if not firsts.is_empty() and firsts.all(func(q): return str(q.state) == DONE):
		for q in firsts:
			q.tracked = false


## Is first step `step` ("catch", "sell" or "sleep") handed out and still to do?
## While "sell" is, the Fishmonger glows to guide him there (issue #880).
static func first_open(save: Dictionary, step: String) -> bool:
	refresh(save)
	return list(save).any(func(q): return str(q.kind) == "first" and str(q.get("step", "")) == step and str(q.state) == OPEN)


## Where a first step's counter stands: fish caught, fish sold, or when he
## last woke (a night's sleep moves it on, Awake.slept).
static func first_count(save: Dictionary, step: String) -> float:
	var stats: Dictionary = Achievements.stats(save)   # Dev Mode's scratch counts there (#731)
	match step:
		"catch":
			return float(stats.get("fish_caught", 0))
		"sell":
			return float(stats.get("fish_sold", 0))
		"sleep":
			return float(save.get("play", {}).get("woke", 0.0))
	return 0.0


## All three first steps are done and the map hasn't said what's next yet.
static func first_finished(save: Dictionary) -> bool:
	refresh(save)
	var s := state(save)
	if bool(s.get("first_told", false)):
		return false
	var firsts := list(save).filter(func(q): return str(q.kind) == "first")
	return firsts.size() == FIRST_STEPS.size() and firsts.all(func(q): return str(q.state) == DONE)


## The map said what's next (once a game).
static func first_told(save: Dictionary) -> void:
	state(save).first_told = true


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
## broken one (to show how it reads), and a step toward every achievement,
## all open. The player's save is never touched.
static func every_quest(base: Dictionary) -> Dictionary:
	var save := base.duplicate(true)
	save.play.quests = {"list": [], "next": 1}
	save.achievements = Achievements.new_record()
	var day := int(save.play.get("day", 1))
	add_contract(save, 1250, day + 3)
	var kept := add_contract(save, 400, day + 2)
	find(save, kept).back = 1200
	var broken := add_contract(save, 25, day + 1)
	contract_due(save, broken, false, 0)   # and how a broken one reads, under Finished
	for a in Achievements.all():
		add_achievement(save, str(a.id))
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
		"first":
			var words := {
				"catch": [TranslationServer.translate("Catch a fish"), TranslationServer.translate("Cast a line anywhere with water and land a fish."), "hook"],
				"sell": [TranslationServer.translate("Sell a fish"), TranslationServer.translate("Sell a fish at a market."), "market"],
				"sleep": [TranslationServer.translate("Go to sleep"), TranslationServer.translate("Sleep a night: at home in Sanbi, at an inn, or on the road."), "home"],
			}
			var w: Array = words.get(str(q.get("step", "")), ["", "", "quest"])
			return {"title": w[0], "text": w[1], "progress": [], "icon": HudIcons.icon(w[2]), "done": str(q.state) == DONE}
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
				text = TranslationServer.translate("Word on the road: a legendary %s was seen at %s. Its legends bite %d times as often there until %s, on a heavy sapphire rod.") % [name, place, roundi(RoadEvents.legend_boost()), VrakiDate.text(int(q.get("until", 0)))]
			return {"title": TranslationServer.translate("A legendary %s") % name, "text": text, "progress": [], "icon": FishCatalog.art(str(q.get("fish", "")) + FishCatalog.LEGEND_SUFFIX, 16) if not fish.is_empty() else HudIcons.icon("quest")}
	return {"title": str(q.get("title", "")), "text": str(q.get("text", "")), "progress": [], "icon": HudIcons.icon("quest")}
