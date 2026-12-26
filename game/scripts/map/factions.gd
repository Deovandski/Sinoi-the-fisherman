class_name Factions
extends RefCounted
## Faction standing (issue #969; Deovandski picked it from West March's road,
## #253): Sinoi's standing with Forway, the Blue Wozens and the Cruros, in
## hearts like the merchants'. What he does on the road earns it (a choice's
## "standing" in road_events.json; a game's "standing_win" and
## "standing_lose"), and it changes how their road events go: a Forway
## patrol waves him through, the Wozens' "donation" is smaller, Cruro hunters
## pay more for a fish. The Cruros' standing is the Cruro hearts of #959.
## Forway's loans count too (Deovandski, on #982): one paid off before Forway
## calls it in earns a heart's worth, and a debt called in costs two.
## Every faction on the lore map counts since #983 (road_events.json
## "standing" › "factions"): their events happen on their ground, a heart
## makes a faction's toll smaller, and with enough hearts ("friend") they
## know him and let him pass. The Journal shows Forway, the Cruros and the
## Wozens always, and each other faction once he has met it.
##
##   Factions.hearts(save, "forway")         # 0..max (also "cruros" and each faction's id)
##   Factions.of_event(event)                # the faction's id an event belongs to, "" none
##   Factions.met(save, "pps")               # he has met them on the road
##   Factions.dress(save, event, choices)    # the event's choices as his standing makes them
##   Factions.chose(save, choice, won)       # what a choice earned (won: null for a plain choice)
##
## In the save, play.standing: {who: points}; a faction he has met is there,
## at 0 points if he earned none.

## Forway, the Cruros and the Half-Cruro guild; the rest come from road_events.json (`who()`).
const WHO := ["forway", "cruros", HalfCruros.WHO]
## Shown in the Journal before he meets them.
const ALWAYS := ["forway", "wozens", "cruros"]


## Every faction he can have standing with: Forway, the Cruros, the Half-Cruro
## guild (its hearts are HalfCruros', met at its house in Sanbi), then the lore
## map's factions in road_events.json's order.
static func who() -> Array:
	var out: Array = WHO.duplicate()
	for f in factions():
		out.append(str(f.id))
	return out


## The lore map's factions as the game knows them (road_events.json).
static func factions() -> Array:
	return rules().get("factions", [])


static func faction(id: String) -> Dictionary:
	for f in factions():
		if str(f.id) == id:
			return f
	return {}


## The faction's id an event belongs to (its "faction", a lore id), "" none.
static func of_event(e: Dictionary) -> String:
	var lore := str(e.get("faction", ""))
	if lore == "":
		return ""
	for f in factions():
		if str(f.get("lore", "")) == lore:
			return str(f.id)
	return ""


## He has met `who` on the road: from now on the Journal shows them.
static func meet(save: Dictionary, who: String) -> void:
	if who == "" or who == "cruros" or who == HalfCruros.WHO:
		return
	var table: Dictionary = save.play.get("standing", {})
	if not table.has(who):
		table[who] = 0
	save.play["standing"] = table


static func met(save: Dictionary, who: String) -> bool:
	if who == HalfCruros.WHO:
		return HalfCruros.met(save)
	return ALWAYS.has(who) or (save.get("play", {}).get("standing", {}) as Dictionary).has(who)


## The factions the Journal shows: the three always, then the ones he met.
static func shown(save: Dictionary) -> Array:
	return who().filter(func(w): return met(save, str(w)))


static func rules() -> Dictionary:
	return RoadEvents.config().get("standing", {})


static func max_hearts(who: String) -> int:
	if who == HalfCruros.WHO:
		return HalfCruros.max_hearts()
	return Barter.max_hearts() if who == "cruros" else int(rules().get("max", 5))


static func points(save: Dictionary, who: String) -> int:
	if who == HalfCruros.WHO:
		return HalfCruros.points(save)
	return int((save.get("play", {}).get("standing", {}) as Dictionary).get(who, 0))


static func hearts(save: Dictionary, who: String) -> int:
	if who == HalfCruros.WHO:
		return HalfCruros.hearts(save)
	if who == "cruros":
		var best := 0
		for place in Barter.config().get("places", []):
			best = maxi(best, Barter.hearts(save, str(place)))
		return best
	return mini(points(save, who) / maxi(int(rules().get("per_heart", 3)), 1), max_hearts(who))


## Adds `n` points with `who` (never under 0, never past the last heart).
static func add(save: Dictionary, who: String, n: int) -> void:
	if who == HalfCruros.WHO:
		HalfCruros.add(save, n)
		return
	if who == "cruros":
		var places: Array = Barter.config().get("places", [])
		if not places.is_empty() and n > 0:
			Barter.add_trade(save, str(places[0]), float(rules().get("cruro_points", 15)) * n)
		return
	var table: Dictionary = save.play.get("standing", {})
	var top := int(rules().get("per_heart", 3)) * max_hearts(who)
	table[who] = clampi(points(save, who) + n, 0, top)
	save.play["standing"] = table


## True when the faction behind `e` counts him a friend: its own way past.
static func is_friend(save: Dictionary, e: Dictionary) -> bool:
	var who := of_event(e)
	var friend: Dictionary = faction(who).get("friend", {})
	return not friend.is_empty() and hearts(save, who) >= int(friend.get("hearts", 99))


## The event's choices as his standing makes them (copies; the data stays).
static func dress(save: Dictionary, e: Dictionary, choices: Array) -> Array:
	var r := rules()
	var out := []
	var id := str(e.get("id", ""))
	var who := of_event(e)
	if id == "forway_patrol" and hearts(save, "forway") >= int(r.get("forway_wave", 2)):
		out.append({"text": TranslationServer.translate("They know you: they wave you through"), "do": {}, "standing": {"forway": 1}})
	var friend: Dictionary = faction(who).get("friend", {})
	if is_friend(save, e):
		out.append({"text": TranslationServer.translate(str(friend.text)), "do": (friend.get("do", {}) as Dictionary).duplicate(true), "standing": {who: 1}})
	for c in choices:
		var d: Dictionary = (c as Dictionary).duplicate(true)
		var effects: Dictionary = d.get("do", {})
		if who != "" and effects.has("pearls_pct"):   # a faction's toll, smaller a heart (the Wozens' donation, #969)
			var cut := clampf(1.0 - float(r.get("toll_discount", 0.15)) * hearts(save, who), float(r.get("toll_floor", 0.25)), 1.0)
			effects.pearls_pct = float(effects.pearls_pct) * cut
			effects["min"] = maxi(1, roundi(float(effects.get("min", 0)) * cut))
		if id == "cruro_hunters" and effects.has("pearls"):
			effects.pearls = int(effects.pearls) + int(r.get("cruro_trade", 2)) * hearts(save, "cruros")
		out.append(d)
	return out


## What a choice earned: its "standing", or for a game its "standing_win" /
## "standing_lose" (`won` true or false). Returns the hearts it filled, by who.
static func chose(save: Dictionary, choice: Dictionary, won: Variant = null) -> Dictionary:
	var key := "standing" if won == null else ("standing_win" if bool(won) else "standing_lose")
	var filled := {}
	for who in (choice.get(key, {}) as Dictionary):
		var before := hearts(save, str(who))
		add(save, str(who), int(choice[key][who]))
		if hearts(save, str(who)) > before:
			filled[str(who)] = hearts(save, str(who))
	return filled


## A Forway loan paid off (Loans, through ForwayDebt.paid_off): paid before
## Forway called it in, it earns "forway_repaid" points; after, nothing.
static func loan_repaid(save: Dictionary, was_default: bool) -> void:
	if not was_default:
		add(save, "forway", int(rules().get("forway_repaid", 3)))


## Forway calls the debt in (ForwayDebt.call_in): it costs "forway_default".
static func loan_called_in(save: Dictionary) -> void:
	add(save, "forway", int(rules().get("forway_default", -6)))


## The faction's name, for the Journal and the cards.
static func name_of(who: String) -> String:
	match who:
		"forway":
			return TranslationServer.translate("Forway")
		"cruros":
			return TranslationServer.translate("The Cruros")
		HalfCruros.WHO:
			return TranslationServer.translate("The Half-Cruros")
	return TranslationServer.translate(str(faction(who).get("name", who)))


## What its hearts do, for the Journal.
static func about(who: String) -> String:
	match who:
		"forway":
			return TranslationServer.translate("Waiting for their patrols, helping them along, or paying back a Forway loan in time earns Forway's trust. Trusted, a patrol waves Sinoi through.")
		"cruros":
			return TranslationServer.translate("Trading with Cruros, in their village or on the road, makes friends. They ask less, give more, and pay more for a fish on the road.")
		HalfCruros.WHO:
			return TranslationServer.translate("Good turns at their house in Sanbi, and helping a Cruro who left the swamp, make friends. Friends ride on the guild's own boat.")
	return TranslationServer.translate(str(faction(who).get("about", "")))
