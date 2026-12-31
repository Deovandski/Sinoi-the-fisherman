class_name ItanemaWish
extends RefCounted
## Itanema wants a toy (issue #962; Deovandski, 2026-12-18: "One new Quest:
## Itanema wants a specific toy, which can be bought at X for cheaper or
## closer for more balls."). Every few days she writes by Winga for one toy
## from the toy stores (#839): a quest in the Journal until its last day. It's
## sold cheap at the farthest store from Sanbi that has it and dear at the
## nearest, so Sinoi picks: travel or pay. In time, she's happier; missed,
## she's sad. Which toy and which stores are the same rolls in every game
## (#636). Numbers: itanema.json "wish".
##
##   ItanemaWish.at(day)                   # {} or {"w", "gift", "cheap", "dear", "start", "end"}
##   ItanemaWish.price(save, "doll", place)  # what the toy costs there today
##   ItanemaWish.morning(save)             # dawn: a new wish becomes a quest, a missed one fails
##   ItanemaWish.unread(save)              # her letter waits at an embassy, or {} (issue #1148)
##   ItanemaWish.got(save, "doll")         # the toy reached her: an open wish for it is done
##
## In the save, a wish is a quest (play.quests) of kind "wish": {"w", "gift",
## "cheap", "dear", "until"}.

const KIND := "wish"


static func rules() -> Dictionary:
	return ItanemaCare.config().get("wish", {})


## The wish of window `w` (0, 1, …), or {} when no toy fits.
static func of(w: int) -> Dictionary:
	if w < 0:
		return {}
	var r := rules()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(["itanema_wish", w])
	var stores := Travel.places().map(func(p): return str(p.id)).filter(func(id): return ItanemaCare.has_store(id))
	var fits := []
	for g in ItanemaCare.config().get("gifts", []):
		var at := stores.filter(func(id): return ItanemaCare.gifts_at(id).any(func(x): return str(x.id) == str(g.id)))
		if at.size() >= 2:
			fits.append({"gift": str(g.id), "at": at})
	if fits.is_empty():
		return {}
	fits.sort_custom(func(a, b): return str(a.gift) < str(b.gift))
	var pick: Dictionary = fits[rng.randi() % fits.size()]
	var at: Array = pick.at.duplicate()
	at.sort_custom(func(a, b): return [_away(str(a)), str(a)] < [_away(str(b)), str(b)])
	var start := int(r.get("first", 6)) + w * int(r.get("every", 12))
	return {"w": w, "gift": str(pick.gift), "dear": str(at[0]), "cheap": str(at[at.size() - 1]),
		"start": start, "end": start + int(r.get("lasts", 9)) - 1}


## The wish open on `day`, or {}.
static func at(day: int) -> Dictionary:
	var r := rules()
	if r.is_empty() or day < int(r.get("first", 6)):
		return {}
	var w := (day - int(r.get("first", 6))) / maxi(int(r.get("every", 12)), 1)
	var wish := of(w)
	if wish.is_empty() or day > int(wish.end):
		return {}
	return wish


## What toy `id` costs at `place` today: cheaper at the wish's far store, dearer at its near one.
static func price(save: Dictionary, id: String, place: String) -> int:
	var base := int(ItanemaCare.gift(id).get("pearls", 0))
	var wish := at(int(save.get("play", {}).get("day", 1)))
	if wish.is_empty() or str(wish.gift) != id:
		return base
	if place == str(wish.cheap):
		return maxi(1, roundi(base * float(rules().get("cheap", 0.6))))
	if place == str(wish.dear):
		return roundi(base * float(rules().get("dear", 1.6)))
	return base


## A new day: today's wish becomes a quest (once), and an open one whose last
## day has passed fails, and she's sad.
static func morning(save: Dictionary) -> void:
	var today := int(save.get("play", {}).get("day", 1))
	for q in Quests.list(save):
		if str(q.kind) == KIND and str(q.state) == Quests.OPEN and today > int(q.get("until", 0)):
			q.state = Quests.FAILED
			q.tracked = false
			q.news = true
			var s := ItanemaCare.state(save)
			s.happy = clampi(int(s.get("happy", 70)) - int(rules().get("sad", 12)), 0, 100)
	_missed_unread(save, today)
	pick_up(save)


## A wish that ended yesterday without him reading her letter makes her just as
## sad (Deovandski, #1176: "She's a kid"), and the Journal says why.
static func _missed_unread(save: Dictionary, today: int) -> void:
	var wish := at(today - 1)
	if wish.is_empty() or int(wish.end) != today - 1 or _read(save, wish):
		return
	_failed(save, wish)
	var s := ItanemaCare.state(save)
	s.happy = clampi(int(s.get("happy", 70)) - int(rules().get("sad", 12)), 0, 100)


static func _failed(save: Dictionary, wish: Dictionary) -> void:
	Quests.add(save, _quest(wish).merged({"unread": true}))
	var q: Dictionary = Quests.list(save).back()
	q.state = Quests.FAILED
	q.tracked = false


static func _quest(wish: Dictionary) -> Dictionary:
	return {"kind": KIND, "w": int(wish.w), "gift": str(wish.gift), "cheap": str(wish.cheap), "dear": str(wish.dear), "until": int(wish.end), "news": true, "tracked": true}


## Whether he has read of `wish`: it's a quest of his.
static func _read(save: Dictionary, wish: Dictionary) -> bool:
	return Quests.list(save).any(func(q): return str(q.kind) == KIND and int(q.get("w", -1)) == int(wish.w))


## Today's wish while he hasn't read of it, or {}.
static func unread(save: Dictionary) -> Dictionary:
	var wish := at(int(save.get("play", {}).get("day", 1)))
	return {} if wish.is_empty() or _read(save, wish) else wish


## Her letter reaches him in a town with an embassy, and the wish becomes a
## quest; elsewhere it waits (issue #1148). Never read, it fails all the same
## (_missed_unread()).
static func pick_up(save: Dictionary) -> bool:
	var wish := unread(save)
	if wish.is_empty() or not LettersToSinoi.can_get(save):
		return false
	Quests.add(save, _quest(wish))
	return true


## Toy `id` reached her: an open wish for it is done, and she's happier still.
## Returns the extra happiness.
static func got(save: Dictionary, id: String) -> int:
	var today := int(save.get("play", {}).get("day", 1))
	var wish := unread(save)
	if str(wish.get("gift", "")) == id:   # the very toy, by luck: her letter still waits
		Quests.add(save, _quest(wish))
	for q in Quests.list(save):
		if str(q.kind) == KIND and str(q.state) == Quests.OPEN and str(q.get("gift", "")) == id and today <= int(q.get("until", 0)):
			q.state = Quests.DONE
			q.tracked = false
			q.news = true
			var s := ItanemaCare.state(save)
			var before := int(s.get("happy", 70))
			s.happy = clampi(before + int(rules().get("happy", 15)), 0, 100)
			return int(s.happy) - before
	return 0


## What the quest says, for the Journal.
static func view(save: Dictionary, q: Dictionary) -> Dictionary:
	var name := TranslationServer.translate(str(ItanemaCare.gift(str(q.get("gift", ""))).get("name", q.get("gift", ""))))
	var cheap := TranslationServer.translate(str(Travel.place(str(q.get("cheap", ""))).get("name", q.get("cheap", ""))))
	var dear := TranslationServer.translate(str(Travel.place(str(q.get("dear", ""))).get("name", q.get("dear", ""))))
	var text := ""
	if str(q.state) == Quests.DONE:
		text = TranslationServer.translate("She got her %s in time, and she won't put it down.") % name
	elif str(q.state) == Quests.FAILED and bool(q.get("unread", false)):
		text = TranslationServer.translate("Her letter waited at an embassy until it was too late. The %s never came, and Itanema is sad.") % name
	elif str(q.state) == Quests.FAILED:
		text = TranslationServer.translate("The %s never came. Itanema is sad.") % name
	else:
		text = TranslationServer.translate("Itanema wrote by Winga: she'd love a %s. It's cheapest at %s's toy store and dearest at %s's. Send it, or give it to her at home, by %s.") % [name, cheap, dear, VrakiDate.text(int(q.get("until", 0)))]
	return {"title": TranslationServer.translate("Itanema wants a %s") % name, "text": text, "progress": [],
		"icon": FishCatalog.art(Junk.TOY_PREFIX + str(q.get("gift", "")), 16)}


## How far `place` is from Sanbi, in circles (0 for Sanbi).
static func _away(place: String) -> int:
	if place == ItanemaCare.HOME:
		return 0
	var trip := Travel.find(ItanemaCare.HOME, place)
	return int(trip.get("circles", 999)) if not trip.is_empty() else 999
