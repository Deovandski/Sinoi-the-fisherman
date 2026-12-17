class_name IntroQuests
extends RefCounted
## The intro quest line (issue #887; data/intro_quests.json): the quests a
## new game hands out, a stage at a time, until Sinoi knows his way round.
## Stage 1 is the first steps (Catch a fish, Sell a fish, Go to sleep, #840);
## then Zico Half-Cruro's gift for Itanema; then her Finger Cakes from
## Waterfall; then the "What to do next?" card, and the player is on their
## own (Deovandski: "Then that's the end of the init quests").
##
## A stage's steps are quests of kind "intro" in the Quests list, handed out
## together and tracked. A done step stays on the tracker, its light on,
## until the whole stage is done (#855). Then the next stage's card is due
## (due_card): the map, or Home where the last step was done, shows it
## (IntroCard), and its button hands the next stage out (advance).
##
##   IntroQuests.refresh(save)                  # Quests.refresh calls it
##   IntroQuests.open(save, "catch")            # a step handed out and not done
##   IntroQuests.glows(save, "travel", place)   # what glows to guide him
##   IntroQuests.event(save, "give_gift")       # the game says a step happened
##   IntroQuests.due_card(save)                 # "zico", "cakes", "end" or ""
##   IntroQuests.advance(save)                  # the card's button
##
## In the save, play.quests.intro: {"stage": the last stage handed out,
## "end": true once the end card was shown}. Each step's quest keeps "step",
## "stage" and "base" (where its counter stood when it was handed out, so a
## counter carried from an earlier game doesn't tick it off).

const DATA := "res://data/intro_quests.json"
const KIND := "intro"

static var _config: Dictionary = {}


static func config() -> Dictionary:
	if _config.is_empty():
		var f := FileAccess.open(DATA, FileAccess.READ)
		var d: Variant = JSON.parse_string(f.get_as_text()) if f != null else null
		_config = d if d is Dictionary else {}
	return _config


static func stages() -> Array:
	return config().get("stages", [])


static func step(id: String) -> Dictionary:
	return config().get("steps", {}).get(id, {})


static func card(id: String) -> Dictionary:
	return config().get("cards", {}).get(id, {})


static func state(save: Dictionary) -> Dictionary:
	var q := Quests.state(save)
	if typeof(q.get("intro")) != TYPE_DICTIONARY:
		q["intro"] = {"stage": -1, "end": false}
	return q.intro


## The steps handed out so far, as their quests.
static func steps(save: Dictionary) -> Array:
	return Quests.list(save).filter(func(q): return str(q.kind) == KIND)


## The quests of stage `i`.
static func stage_steps(save: Dictionary, i: int) -> Array:
	return steps(save).filter(func(q): return int(q.get("stage", -1)) == i)


## Brings the line up to date: a new game's first stage is handed out, and a
## step whose condition is met is done. Once a stage is done its steps leave
## the tracker together.
static func refresh(save: Dictionary) -> void:
	var s := state(save)
	if int(s.get("stage", -1)) < 0:
		_hand_out(save, 0)
	for q in steps(save):
		if str(q.state) == Quests.OPEN and _met(save, q):
			q.state = Quests.DONE   # it stays tracked, its light on, until the stage is done (#855)
			q.news = true
	for i in int(s.stage) + 1:
		var mine := stage_steps(save, i)
		if not mine.is_empty() and mine.all(func(q): return str(q.state) == Quests.DONE):
			for q in mine:
				q.tracked = false


## Is step `id` handed out and still to do?
static func open(save: Dictionary, id: String) -> bool:
	refresh(save)
	return steps(save).any(func(q): return str(q.step) == id and str(q.state) == Quests.OPEN)


## Does `target` glow ("market", "fishmonger", "home", "give", "travel") at
## `place` ("" for anywhere)? While an open step names it in its 'glow', and
## its 'place' (if it has one) is `place`.
static func glows(save: Dictionary, target: String, place := "") -> bool:
	refresh(save)
	for q in steps(save):
		if str(q.state) != Quests.OPEN:
			continue
		var st := step(str(q.step))
		if not (st.get("glow", []) as Array).has(target):
			continue
		var at := str(st.get("place", ""))
		if at == "" or place == "" or at == place:
			return true
	return false


## The place an open step's `target` glows at ("" when none): the world map's
## ring for "travel".
static func glow_place(save: Dictionary, target: String) -> String:
	refresh(save)
	for q in steps(save):
		var st := step(str(q.step))
		if str(q.state) == Quests.OPEN and (st.get("glow", []) as Array).has(target):
			return str(st.get("place", ""))
	return ""


## The game reports that `name` happened (the gift given, the cakes brought):
## the open steps waiting for it are done.
static func event(save: Dictionary, name: String) -> void:
	for q in steps(save):
		if str(q.state) == Quests.OPEN and str(step(str(q.step)).get("done", {}).get("event", "")) == name:
			q.happened = true
	refresh(save)


## The card due now: the next stage's once the last one handed out is done,
## or "end" after the last stage (once). "" when none.
static func due_card(save: Dictionary) -> String:
	refresh(save)
	var s := state(save)
	var i := int(s.get("stage", -1))
	var mine := stage_steps(save, i)
	if i < 0 or mine.is_empty() or not mine.all(func(q): return str(q.state) == Quests.DONE):
		return ""
	if i + 1 < stages().size():
		return str(stages()[i + 1].get("card", ""))
	return "" if bool(s.get("end", false)) else "end"


## The card's button: hands the next stage out (and its gift), or marks the
## end card shown.
static func advance(save: Dictionary) -> void:
	var due := due_card(save)
	if due == "":
		return
	if due == "end":
		state(save).end = true
		return
	_hand_out(save, int(state(save).stage) + 1)


## Every stage handed out and done, and the end card shown: no more guiding.
static func finished(save: Dictionary) -> bool:
	return due_card(save) == "" and bool(state(save).get("end", false))


## How many Finger Cakes he carries (a pack counts each one left), for "carry" steps.
static func carried(save: Dictionary, dishes: Array) -> int:
	var n := 0
	for p in Bags.backpack(save.get("play", {})).pieces:
		var item := str(p.item)
		if item.begins_with(Food.PREFIX) and dishes.has(item.trim_prefix(Food.PREFIX)):
			n += int((p.get("data", {}) as Dictionary).get("left", 1))
	return n


## How many Finger Cakes Itanema asks for.
static func bring_goal() -> int:
	return int(config().get("bring_goal", 10))


## Gives Itanema the Finger Cakes at Home: the single cakes first, then cakes
## from a pack (it stays, for a refill). True when he had enough.
static func give_cakes(save: Dictionary) -> bool:
	var dishes: Array = step("buy_cakes").get("done", {}).get("carry", [])
	var need := bring_goal()
	if carried(save, dishes) < need:
		return false
	var bag := Bags.backpack(save.play)
	var food := bag.pieces.filter(func(p): return str(p.item).begins_with(Food.PREFIX) and dishes.has(str(p.item).trim_prefix(Food.PREFIX)))
	food.sort_custom(func(a, b): return int(Food.dish(str(a.item)).get("uses", 1)) < int(Food.dish(str(b.item)).get("uses", 1)))
	for p in food:
		if need <= 0:
			break
		var data: Dictionary = p.get("data", {})
		var take := mini(need, int(data.get("left", 1)))
		data.left = int(data.get("left", 1)) - take
		p.data = data
		need -= take
		if int(data.left) <= 0 and int(Food.dish(str(p.item)).get("uses", 1)) <= 1:
			bag.remove(p)
	save.play.backpack = bag.to_dict()
	event(save, "bring_cakes")
	return true


## What a step's quest says on the screen (Quests.view).
static func view(save: Dictionary, q: Dictionary) -> Dictionary:
	var st := step(str(q.get("step", "")))
	var progress := []
	var done: Dictionary = st.get("done", {})
	if done.has("carry") and str(q.state) == Quests.OPEN:
		progress = [mini(carried(save, done.carry), int(done.get("goal", 1))), int(done.get("goal", 1))]
	return {"title": TranslationServer.translate(str(st.get("title", ""))), "text": TranslationServer.translate(str(st.get("text", ""))),
		"progress": progress, "icon": icon(st.get("icon", {})), "done": str(q.state) == Quests.DONE}


## A step's icon: {"hud": name}, {"item": backpack item} or {"art": path}.
static func icon(spec: Dictionary) -> Texture2D:
	if spec.has("item"):
		return FishCatalog.art(str(spec.item), 16)
	if spec.has("art"):
		return Art.tex("res://assets/placeholder/" + str(spec.art))
	return HudIcons.icon(str(spec.get("hud", "quest")))


static func _hand_out(save: Dictionary, i: int) -> void:
	if i >= stages().size():
		return
	state(save).stage = i
	for id in stages()[i].get("steps", []):
		Quests.add(save, {"kind": KIND, "step": str(id), "stage": i, "base": _count(save, step(str(id))), "news": true, "tracked": true})
	var c := card(str(stages()[i].get("card", "")))
	if c.has("gives"):
		_give_toy(save, str(c.gives))


## A toy into his backpack, or his hand when there's no room (Zico's gift).
static func _give_toy(save: Dictionary, gift: String) -> void:
	if not save.has("play"):
		return
	var bag := Bags.backpack(save.play)
	var piece := bag.add_to_hand(Junk.TOY_PREFIX + gift, 0, {"value": 0, "gift": gift})
	var cell := bag.first_fit(piece)
	if cell.x >= 0:
		bag.place(piece, cell)
	save.play.backpack = bag.to_dict()


## Where a step's counter stands now: an Achievements stat, or when he last woke.
static func _count(save: Dictionary, st: Dictionary) -> float:
	var done: Dictionary = st.get("done", {})
	if done.has("stat"):
		return float(Achievements.stats(save).get(str(done.stat), 0))   # Dev Mode's scratch counts there (#731)
	if bool(done.get("woke", false)):
		return float(save.get("play", {}).get("woke", 0.0))
	return 0.0


static func _met(save: Dictionary, q: Dictionary) -> bool:
	var st := step(str(q.get("step", "")))
	var done: Dictionary = st.get("done", {})
	if done.has("event"):
		return bool(q.get("happened", false))
	if done.has("at"):
		return str(save.get("location", "")) == str(done.at)
	if done.has("carry"):
		return carried(save, done.carry) >= int(done.get("goal", 1))
	return _count(save, st) > float(q.get("base", 0))
