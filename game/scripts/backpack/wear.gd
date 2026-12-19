class_name Wear
extends RefCounted
## Gear wear (issue #950; Deovandski, 2026-12-18: "We give the warning and if
## the user does not fix.... Breaks."). The rod and reel Sinoi carries wear
## in fights, from 100% new. Below a quarter they're worn: marked in the
## backpack, said when a trip starts, and each worn piece makes fights a bit
## harder. At 0 a piece breaks and is gone from the backpack; with no rod he
## fishes with the starter, which never wears. A market's Rods or Reels stall
## repairs them. The numbers are gear.json's 'wear'.
##
## Kept in the save as play.gear_wear: {gear id: condition 0..100}; a piece
## that isn't there is new.


static func rules() -> Dictionary:
	return Gear.data().get("wear", {})


## Whether `id` is gear that wears: a rod or a reel, but not the starter rod.
static func wears(id: String) -> bool:
	var kind := Gear.kind_of(id)
	return (kind == "rod" or kind == "reel") and id != str(Gear.starter().get("id", ""))


## How good `id` still is, 0..100.
static func condition(save: Dictionary, id: String) -> float:
	if not wears(id):
		return 100.0
	return clampf(float((save.get("play", {}).get("gear_wear", {}) as Dictionary).get(id, 100.0)), 0.0, 100.0)


## Below the warning line (a quarter by default).
static func is_worn(save: Dictionary, id: String) -> bool:
	return wears(id) and condition(save, id) < float(rules().get("warn", 25.0))


## "63%".
static func percent(save: Dictionary, id: String) -> String:
	return "%d%%" % ceili(condition(save, id))


## The rod and reel in `bag` that wear, as ids (rod first).
static func pieces(bag: Backpack) -> Array:
	var out := []
	var c := Gear.carried(bag)
	for e in [c.rod, c.reel]:
		var id := str((e as Dictionary).get("id", ""))
		if id != "" and wears(id) and _in_bag(bag, id):
			out.append(id)
	return out


## The worn ones among them.
static func worn(save: Dictionary, bag: Backpack) -> Array:
	return pieces(bag).filter(func(id): return is_worn(save, str(id)))


## What worn gear adds to a fight's difficulty.
static func difficulty(save: Dictionary, bag: Backpack) -> float:
	return float(worn(save, bag).size()) * float(rules().get("harder", 0.06))


## The points a fight with `fish` takes off a rod made with `ball`.
static func amount(fish: Dictionary, seconds: float, snapped: bool, ball: String) -> float:
	var r := rules()
	var a := float(r.get("per_fight", 1.0)) * float((r.get("weight", {}) as Dictionary).get(Gear.fish_weight(fish), 1.0))
	if FishCatalog.is_legend(fish):
		a *= float(r.get("legend", 3.0))
	if Market.is_hash(str(fish.get("id", ""))):
		a *= float(r.get("hash", 2.0))
	if seconds > float(r.get("long_seconds", 45.0)):
		a *= float(r.get("long", 1.5))
	if snapped:
		a *= float(r.get("snap", 3.0))
	return a * float((r.get("ball", {}) as Dictionary).get(ball, 1.0))


## A fight with `fish` is over: the carried rod and reel wear. Pieces that
## reach 0 break: they're taken out of `bag` (the caller stores it) and
## returned as gear entries, rod first. Junk wears nothing.
static func after_fight(save: Dictionary, bag: Backpack, fish: Dictionary, seconds: float, snapped := false) -> Array:
	var broken := []
	if bool(fish.get("junk", false)) or bool(fish.get("line", false)):
		return broken
	var play: Dictionary = save.play
	var table: Dictionary = play.get("gear_wear", {})
	for id in pieces(bag):
		var e := Gear.entry(str(id))
		var a := amount(fish, seconds, snapped, str(e.get("ball", "pearl")))
		if Gear.kind_of(str(id)) == "reel":
			a *= float(rules().get("reel", 0.7))
		var left := condition(save, str(id)) - a
		if left <= 0.0:
			table.erase(id)
			for p in bag.pieces.duplicate():
				if str(p.item) == str(id):
					bag.remove(p)
			broken.append(e)
		else:
			table[id] = snappedf(left, 0.01)
	play.gear_wear = table
	return broken


## A new piece (bought): as good as new.
static func fresh(save: Dictionary, id: String) -> void:
	(save.get("play", {}).get("gear_wear", {}) as Dictionary).erase(id)


## What putting `id` back to 100% costs, in pearls (0 when it's fine).
static func repair_price(save: Dictionary, id: String) -> int:
	var missing := 100.0 - condition(save, id)
	if missing <= 0.0:
		return 0
	var base := maxi(int(Gear.entry(id).get("pearls", 0)), int(rules().get("repair_min_base", 120)))
	return maxi(1, ceili(missing * float(rules().get("repair", 0.004)) * float(base)))


## Repairs `id`: "" when done, "fine" when it needs none, "pearls" when he
## can't pay.
static func repair(save: Dictionary, id: String) -> String:
	var price := repair_price(save, id)
	if price <= 0:
		return "fine"
	if int(save.get("pearls", 0)) < price:
		return "pearls"
	save.pearls = int(save.get("pearls", 0)) - price
	fresh(save, id)
	return ""


## The line a trip starts with when something is worn, or "".
static func warning(save: Dictionary, bag: Backpack) -> String:
	var w := worn(save, bag)
	if w.is_empty():
		return ""
	var names := w.map(func(id): return TranslationServer.translate(str(Gear.entry(str(id)).get("name", id))))
	return TranslationServer.translate("Worn: %s. Fights are harder, and it breaks at 0%%. The Rods and Reels stalls repair it.") % ", ".join(names)


## The game's save, for drawing (the backpack's ! tags); {} where the
## SaveManager autoload isn't running (headless tests).
static func live_save() -> Dictionary:
	var tree := Engine.get_main_loop() as SceneTree
	var sm: Node = tree.root.get_node_or_null("SaveManager") if tree != null else null
	return sm.get("data") if sm != null else {}


static func _in_bag(bag: Backpack, id: String) -> bool:
	if bag == null:
		return false
	for p in bag.pieces:
		if str(p.item) == id:
			return true
	return false
