class_name ItanemaCare
extends RefCounted
## Itanema at home in Sanbi (issue #839; data/itanema.json): her happiness,
## her 3 pearls a day, and the gifts Sinoi sends her by Winga. Her mood comes
## back on him, like his Steen: sad, his fights are harder and he tires faster.
##
##   ItanemaCare.morning(save)              # Trip.dawn: her pearls, the day's drop, gifts landing
##   ItanemaCare.send(save, "doll_sanbi", at) # bought at a toy store and sent home
##   ItanemaCare.mood(save)                 # {"id", "name", "difficulty", "drain", "tone"}
##   ItanemaCare.difficulty(save)           # added to every fight (0..1)
##   ItanemaCare.drain(save)                # energy drain multiplier (1 when she's fine)
##
## In the save, play.itanema: {"happy": 0..100, "owed": pearls owed for the
## days he couldn't pay, "last_gift": the day a gift last reached her (0
## never), "mail": [{"gift", "arrives"}] gifts on the way, "intro": true once
## the "Take care of Itanema on the go!" pop-up has shown (issue #849)}.

const HOME := "Sanbi"


static var _data := {}   # read once: a trip asks for it every frame


static func config() -> Dictionary:
	if _data.is_empty():
		var f := FileAccess.open("res://data/itanema.json", FileAccess.READ)
		if f != null:
			var d: Variant = JSON.parse_string(f.get_as_text())
			if d is Dictionary:
				_data = d
	return _data


static func new_state() -> Dictionary:
	return {"happy": int(config().get("start", 70)), "owed": 0, "last_gift": 0, "mail": [], "intro": false}


static func state(save: Dictionary) -> Dictionary:
	var play: Dictionary = save.get("play", {})
	if typeof(play.get("itanema")) != TYPE_DICTIONARY:
		play["itanema"] = new_state()
	return play.itanema


static func happy(save: Dictionary) -> int:
	return int(state(save).get("happy", 70))


static func owed(save: Dictionary) -> int:
	return int(state(save).get("owed", 0))


## Whether her handheld shows on the world map (issue #849; Deovandski:
## "have the itanema Tamagotchi "pause" while in Sanbi. As in it does not
## appear on screen. The cost is still there, And it will appear on screen if
## her happiness is too low"): away from Sanbi, or at home when she's sad.
static func on_screen(save: Dictionary) -> bool:
	return str(save.get("location", HOME)) != HOME or str(mood(save).get("tone", "")) != ""


## True the first time Sinoi is away from Sanbi, until the pop-up has shown
## ("once the player leaves Sanbi for the first time, there's going to be a
## pop-up saying "Take care of Itanema on the go!"", #849).
static func needs_intro(save: Dictionary) -> bool:
	return str(save.get("location", HOME)) != HOME and not bool(state(save).get("intro", false))


static func intro_seen(save: Dictionary) -> void:
	state(save).intro = true


## Her mood by her happiness: the first stage she's below.
static func mood(save: Dictionary) -> Dictionary:
	var h := happy(save)
	for m in config().get("moods", []):
		if h < int(m.get("below", 101)):
			return m
	return {"id": "happy", "name": "Happy", "difficulty": 0.0, "drain": 1.0, "tone": ""}


static func difficulty(save: Dictionary) -> float:
	return float(mood(save).get("difficulty", 0.0))


static func drain(save: Dictionary) -> float:
	return float(mood(save).get("drain", 1.0))


## A new day: gifts that have landed reach her, she misses him a little, and
## her pearls are paid (what's owed first). A day he can't pay costs her
## happiness and is owed. Returns what was paid.
static func morning(save: Dictionary) -> int:
	var s := state(save)
	var cfg := config()
	var today := int(save.get("play", {}).get("day", 1))
	_deliver(save, today)
	ItanemaWish.morning(save)   # a new wish, or a missed one (issue #962)
	var h := happy(save) - int(cfg.get("daily_drop", 2)) + HomeTank.mood_bonus(save) + HomeShelf.mood_bonus(save)   # the tank and the shelf at home (#951, #960)
	var due := int(cfg.get("daily_pearls", 3)) + int(s.get("owed", 0))
	var pearls := int(save.get("pearls", 0))
	var paid := mini(due, pearls)
	save.pearls = pearls - paid
	s.owed = due - paid
	if paid < int(cfg.get("daily_pearls", 3)):
		h -= int(cfg.get("missed_drop", 8))
	s.happy = clampi(h, 0, 100)
	return paid


## The gifts sold at `place`'s toy store: its own, and those sold everywhere.
static func gifts_at(place: String) -> Array:
	if not Market.has_market(place):
		return []
	return config().get("gifts", []).filter(func(g): return place in g.get("sold_at", []) or "*" in g.get("sold_at", []))


static func has_store(place: String) -> bool:
	return not gifts_at(place).is_empty()


static func gift(id: String) -> Dictionary:
	for g in config().get("gifts", []):
		if str(g.id) == id:
			return g
	return {}


## What the Winga costs from `place` (#1173): nothing in Sanbi, where none flies.
static func post(place: String) -> int:
	return 0 if place == HOME else Winga.price()


## Buys gift `id` at `place` and sends it home by Winga, a pearl more; in Sanbi she has it
## at once. Returns the day it lands, or -1 when he can't pay or the town has no
## embassy to send it from (issue #1148: he carries it).
static func send(save: Dictionary, id: String, place: String) -> int:
	var g := gift(id)
	var cost := ItanemaWish.price(save, id, place)   # her wish: cheap far, dear near (issue #962)
	if g.is_empty() or not Winga.has_embassy(place) or int(save.get("pearls", 0)) < cost + post(place):
		return -1
	save.pearls = int(save.get("pearls", 0)) - cost - post(place)
	var today := int(save.get("play", {}).get("day", 1))
	var arrives := Winga.lands(place, HOME, today + Winga.wait(save, place, HOME))
	(state(save).mail as Array).append({"gift": id, "arrives": arrives})
	_deliver(save, today)
	return arrives


## Buys gift `id` at `place` to carry home (issue #729): a toy in his
## backpack, given to her at Home. {"ok", "reason" ("pearls", "room" or "")}.
static func carry(save: Dictionary, bag: Backpack, id: String) -> Dictionary:
	var g := gift(id)
	if g.is_empty():
		return {"ok": false, "reason": ""}
	var cost := ItanemaWish.price(save, id, str(save.get("location", "")))   # issue #962
	if int(save.get("pearls", 0)) < cost:
		return {"ok": false, "reason": "pearls"}
	var item := Junk.TOY_PREFIX + id
	var piece := bag.add_to_hand(item, 0, {"value": 0, "gift": id})
	var cell := bag.first_fit(piece)
	if cell.x < 0:
		bag.remove(piece)
		return {"ok": false, "reason": "room"}
	bag.place(piece, cell)
	save.pearls = int(save.get("pearls", 0)) - cost
	save.play.backpack = bag.to_dict()
	return {"ok": true, "reason": ""}


## The toys he carries, one entry per gift with how many: [{"gift", "count"}].
static func carried(bag: Backpack) -> Array:
	var counts := {}
	var order := []
	for p in bag.fish():
		var item := str(p.item)
		if item.begins_with(Junk.TOY_PREFIX):
			var id := item.trim_prefix(Junk.TOY_PREFIX)
			if not counts.has(id):
				order.append(id)
			counts[id] = int(counts.get(id, 0)) + 1
	return order.map(func(id): return {"gift": id, "count": int(counts[id])})


## Gives her a toy he carries, at home (issue #729): its happiness and the
## in-person bonus, at once. Returns how much happier she is (0: none carried).
static func give(save: Dictionary, bag: Backpack, id: String) -> int:
	var pieces := bag.fish().filter(func(p): return str(p.item) == Junk.TOY_PREFIX + id)
	if pieces.is_empty():
		return 0
	bag.remove(pieces[0])
	save.play.backpack = bag.to_dict()
	var s := state(save)
	var before := happy(save)
	s.happy = clampi(before + int(gift(id).get("happy", 0)) + int(config().get("in_person", 5)), 0, 100)
	s.last_gift = int(save.get("play", {}).get("day", 1))
	ItanemaWish.got(save, id)   # the toy she wished for (issue #962)
	return happy(save) - before


## Gifts whose day has come reach her.
static func _deliver(save: Dictionary, today: int) -> void:
	var s := state(save)
	var keep := []
	for m in s.get("mail", []):
		if int(m.get("arrives", 0)) <= today:
			s.happy = clampi(int(s.get("happy", 70)) + int(gift(str(m.gift)).get("happy", 0)), 0, 100)
			s.last_gift = today
			ItanemaWish.got(save, str(m.gift))   # the toy she wished for (issue #962)
		else:
			keep.append(m)
	s.mail = keep


## Days since a gift last reached her (since the game began if never).
static func days_since_gift(save: Dictionary) -> int:
	var today := int(save.get("play", {}).get("day", 1))
	return today - maxi(int(state(save).get("last_gift", 0)), 1)


## What her card says (the map's warning, the fishing screen's chip, her
## panel): how she is, what's owed, and when she last got a gift.
static func about(save: Dictionary) -> String:
	var lines := []
	match str(mood(save).get("id", "")):
		"very_sad":
			lines.append(TranslationServer.translate("Itanema is very sad at home. Worrying about her makes his fights much harder, and he tires faster."))
		"sad":
			lines.append(TranslationServer.translate("Itanema is sad at home. Worrying about her makes his fights harder, and he tires faster."))
		"fine":
			lines.append(TranslationServer.translate("Itanema is fine at home."))
		_:
			lines.append(TranslationServer.translate("Itanema is happy at home."))
	lines.append(TranslationServer.translate("She needs %d pearls a day, and a gift now and then.") % int(config().get("daily_pearls", 3)))
	if owed(save) > 0:
		lines.append(TranslationServer.translate("Owed for her keep: %d pearls, paid first in the morning.") % owed(save))
	var since := days_since_gift(save)
	if int(state(save).get("last_gift", 0)) > 0 and since <= 0:
		lines.append(TranslationServer.translate("Her last gift reached her today."))   # a toy given at home (#729)
	elif int(state(save).get("last_gift", 0)) > 0:
		lines.append(TranslationServer.translate("Her last gift reached her %d days ago.") % since)
	else:
		lines.append(TranslationServer.translate("She hasn't had a gift yet."))
	var mail: Array = state(save).get("mail", [])
	if not mail.is_empty():
		lines.append(TranslationServer.translate("Gifts on the way by Winga: %d.") % mail.size())
	return " ".join(lines)
