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
##
##   Factions.hearts(save, "forway")         # 0..max (also "wozens", "cruros")
##   Factions.dress(save, event, choices)    # the event's choices as his standing makes them
##   Factions.chose(save, choice, won)       # what a choice earned (won: null for a plain choice)
##
## In the save, play.standing: {"forway": points, "wozens": points}.

const WHO := ["forway", "wozens", "cruros"]


static func rules() -> Dictionary:
	return RoadEvents.config().get("standing", {})


static func max_hearts(who: String) -> int:
	return Barter.max_hearts() if who == "cruros" else int(rules().get("max", 5))


static func points(save: Dictionary, who: String) -> int:
	return int((save.get("play", {}).get("standing", {}) as Dictionary).get(who, 0))


static func hearts(save: Dictionary, who: String) -> int:
	if who == "cruros":
		var best := 0
		for place in Barter.config().get("places", []):
			best = maxi(best, Barter.hearts(save, str(place)))
		return best
	return mini(points(save, who) / maxi(int(rules().get("per_heart", 3)), 1), max_hearts(who))


## Adds `n` points with `who` (never under 0, never past the last heart).
static func add(save: Dictionary, who: String, n: int) -> void:
	if who == "cruros":
		var places: Array = Barter.config().get("places", [])
		if not places.is_empty() and n > 0:
			Barter.add_trade(save, str(places[0]), float(rules().get("cruro_points", 15)) * n)
		return
	var table: Dictionary = save.play.get("standing", {})
	var top := int(rules().get("per_heart", 3)) * max_hearts(who)
	table[who] = clampi(points(save, who) + n, 0, top)
	save.play["standing"] = table


## The event's choices as his standing makes them (copies; the data stays).
static func dress(save: Dictionary, e: Dictionary, choices: Array) -> Array:
	var r := rules()
	var out := []
	var id := str(e.get("id", ""))
	if id == "forway_patrol" and hearts(save, "forway") >= int(r.get("forway_wave", 2)):
		out.append({"text": TranslationServer.translate("They know you: they wave you through"), "do": {}, "standing": {"forway": 1}})
	for c in choices:
		var d: Dictionary = (c as Dictionary).duplicate(true)
		var effects: Dictionary = d.get("do", {})
		if id.begins_with("blue_wozens") and effects.has("pearls_pct"):
			var cut := clampf(1.0 - float(r.get("wozen_discount", 0.15)) * hearts(save, "wozens"), float(r.get("wozen_floor", 0.25)), 1.0)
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
		"wozens":
			return TranslationServer.translate("The Blue Wozens")
	return TranslationServer.translate("The Cruros")


## What its hearts do, for the Journal.
static func about(who: String) -> String:
	match who:
		"forway":
			return TranslationServer.translate("Waiting for their patrols, helping them along, or paying back a Forway loan in time earns Forway's trust. Trusted, a patrol waves Sinoi through.")
		"wozens":
			return TranslationServer.translate("Paying the Blue Wozens earns their favour, and their \"donation\" gets smaller. Running from them costs it.")
	return TranslationServer.translate("Trading with Cruros, in their village or on the road, makes friends. They ask less, give more, and pay more for a fish on the road.")
