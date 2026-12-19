class_name Gear
extends RefCounted
## Rods, reels and tackle (issue #45; game/data/gear.json, white paper chapter
## 02 "Rods, reels and tackle"). Everything Sinoi carries is a piece in the
## play backpack, and what's in the backpack is what he fishes with: one rod
## (the starter when a save has none), at most one reel, and each kind of
## tackle once. Gear takes cells like a fish, but is never sold, bartered,
## given away or thrown back. Camps (issue #279) are gear for the nights on
## the road: he can carry as many as he likes, the best one is pitched, and
## one he doesn't want goes back on the market's camp stall for half price.
##
##   var bag := Bags.backpack(SaveManager.data.play)
##   var fx := Gear.effects(bag)          # {weight, ease, head_start, quality, pearls_bonus, rarity}
##   if not Gear.can_land(fx, fish): ...  # the line snaps
##   Gear.buy(SaveManager.data, "rod_medium_pearl")   # "" when bought, else why not

const BALLS := ["pearl", "amethyst", "aquamarine", "sapphire"]

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		var f := FileAccess.open("res://data/gear.json", FileAccess.READ)
		if f != null:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			if typeof(parsed) == TYPE_DICTIONARY:
				_data = parsed
		if _data.is_empty():
			_data = {"weights": [{"id": "light", "name": "Light"}], "starter": "rod_light_pearl",
				"rods": [{"id": "rod_light_pearl", "name": "Light pearl rod", "weight": "light", "ball": "pearl", "ease": 0.0, "shape": ["X", "X", "X"], "pearls": 0}],
				"reels": [], "tackle": []}
	return _data


static func rods() -> Array:
	return data().get("rods", [])


static func reels() -> Array:
	return data().get("reels", [])


static func tackle() -> Array:
	return data().get("tackle", [])


## Tents and bedrolls for the nights on the road (issue #279).
static func camps() -> Array:
	return data().get("camps", [])


## Nets (issue #349): a boat's other way to fish.
static func nets() -> Array:
	return data().get("nets", [])


## Every piece of gear, rods first.
static func all() -> Array:
	return rods() + reels() + tackle() + camps() + nets()


## "rod", "reel", "tackle", "camp", "net", or "" for anything else (a fish).
static func kind_of(id: String) -> String:
	if id.begins_with("rod_") and not entry_in(rods(), id).is_empty():
		return "rod"
	if id.begins_with("reel_") and not entry_in(reels(), id).is_empty():
		return "reel"
	if id.begins_with("tackle_") and not entry_in(tackle(), id).is_empty():
		return "tackle"
	if id.begins_with("camp_") and not entry_in(camps(), id).is_empty():
		return "camp"
	if id.begins_with("net_") and not entry_in(nets(), id).is_empty():
		return "net"
	# Take-away food from a restaurant (issue #712): carried like gear, so no
	# market buys it and it isn't one of his fish.
	if id.begins_with(Food.PREFIX) and not entry_in(Food.carried_entries(), id).is_empty():
		return "food"
	return ""


static func is_gear(id: String) -> bool:
	return kind_of(id) != ""


static func entry(id: String) -> Dictionary:
	if id.begins_with(Food.PREFIX):
		return entry_in(Food.carried_entries(), id)
	return entry_in(all(), id)


static func entry_in(list: Array, id: String) -> Dictionary:
	for e in list:
		if str(e.id) == id:
			return e
	return {}


static func starter() -> Dictionary:
	var e := entry_in(rods(), str(data().get("starter", "")))
	return e if not e.is_empty() else (rods()[0] if not rods().is_empty() else {})


static func shape(id: String) -> Array:
	return entry(id).get("shape", ["X"])


## The 16 px icon: the illustrator's when it exists, else the placeholder.
static func icon(id: String) -> Texture2D:
	if id.begins_with(Food.PREFIX):   # food shares a few pictures by its kind (issue #712)
		return Art.tex("res://assets/placeholder/food/food_%s_icon16.png" % str(entry(id).get("icon", "bar")))
	for folder in ["res://assets/illustrations/tackle/", "res://assets/tackle/", "res://assets/placeholder/tackle/"]:
		var path := "%s%s_icon16.png" % [folder, id]
		if ResourceLoader.exists(path):
			return load(path)
	return null


# --- Weights and balls ---------------------------------------------------------------

## A weight class's place in the order (light 0, medium 1, heavy 2); unknown is the lightest.
static func weight_rank(weight: String) -> int:
	var list: Array = data().get("weights", [])
	for i in list.size():
		if str(list[i].id) == weight:
			return i
	return 0


static func weight_name(weight: String) -> String:
	for w in data().get("weights", []):
		if str(w.id) == weight:
			return str(w.name)
	return weight


static func ball_rank(ball: String) -> int:
	return maxi(BALLS.find(ball), 0)


## The weight a fish needs (fish.json "weight"; light when it has none).
static func fish_weight(fish: Dictionary) -> String:
	return str(fish.get("weight", "light"))


# --- What Sinoi carries --------------------------------------------------------------

## {"rod": entry, "reel": entry or {}, "tackle": [entries]} from the pieces in `bag`.
static func carried(bag: Backpack) -> Dictionary:
	var out := {"rod": {}, "reel": {}, "tackle": [], "net": {}}
	if bag != null:
		for p in bag.pieces:
			var id := str(p.item)
			match kind_of(id):
				"rod":
					if (out.rod as Dictionary).is_empty():
						out.rod = entry(id)
				"reel":
					if (out.reel as Dictionary).is_empty():
						out.reel = entry(id)
				"tackle":
					var t := entry(id)
					if not (out.tackle as Array).has(t):
						out.tackle.append(t)
				"net":
					if (out.net as Dictionary).is_empty():
						out.net = entry(id)
	if (out.rod as Dictionary).is_empty():
		out.rod = starter()   # an older save: his old rod
	return out


## The best camp in `bag` (the one that rests him most), or {} with none.
static func best_camp(bag: Backpack) -> Dictionary:
	var best := {}
	if bag != null:
		for p in bag.pieces:
			var e := entry(str(p.item))
			if kind_of(str(p.item)) == "camp" and float(e.get("energy", 0.0)) > float(best.get("energy", -1.0)):
				best = e
	return best


## What the carried gear does, added up.
static func effects(bag: Backpack) -> Dictionary:
	var c := carried(bag)
	var rod: Dictionary = c.rod
	var fx := {
		"weight": weight_rank(str(rod.get("weight", "light"))),
		"weight_id": str(rod.get("weight", "light")),
		"ease": float(rod.get("ease", 0.0)),
		"head_start": float((c.reel as Dictionary).get("head_start", 0.0)),
		"quality": 0.0, "pearls_bonus": 0.0, "rarity": 0.0,
		"legend": bool(rod.get("legend", false)),   # the top rod holds a legend (issue #269)
	}
	for t in c.tackle:
		for k in ["quality", "pearls_bonus", "rarity"]:
			fx[k] = float(fx[k]) + float(t.get(k, 0.0))
	return fx


## True if a rod with these effects can land `fish` (its weight class or
## lighter; a legend only on a rod marked "legend", issue #269).
static func can_land(fx: Dictionary, fish: Dictionary) -> bool:
	if FishCatalog.is_legend(fish) and not bool(fx.get("legend", false)):
		return false
	return weight_rank(fish_weight(fish)) <= int(fx.get("weight", 0))


## The rods that hold a legend (gear.json "legend": true), as names.
static func legend_rods() -> Array:
	return rods().filter(func(r): return bool(r.get("legend", false)))


# --- The market ------------------------------------------------------------------------

## Whether `e` is sold at `place`: everywhere, unless it lists 'sold_at'.
static func sold_here(e: Dictionary, place: String) -> bool:
	var at: Array = e.get("sold_at", [])
	return at.is_empty() or at.has(place)


## What `fishing` (a place's fishing entry) needs that `save`'s backpack
## doesn't carry (issue #708): "" when he has it all, else "rod" (a rod of
## the 'ball' or better) or "tackle".
static func missing_for(save: Dictionary, fishing: Dictionary) -> String:
	var needs: Dictionary = fishing.get("needs", {})
	if needs.is_empty():
		return ""
	var c := carried(Bags.backpack(save.get("play", {})))
	if needs.has("ball") and ball_rank(str((c.rod as Dictionary).get("ball", "pearl"))) < ball_rank(str(needs.ball)):
		return "rod"
	if needs.has("tackle") and not (c.tackle as Array).any(func(t): return str(t.get("id", "")) == str(needs.tackle)):
		return "tackle"
	return ""


## The line saying what's missing to fish there.
static func missing_text(fishing: Dictionary, what: String) -> String:
	var needs: Dictionary = fishing.get("needs", {})
	match what:
		"rod":
			return TranslationServer.translate("Only a %s rod or better can fish here.") % Money.ball_name(str(needs.get("ball", "")))
		"tackle":
			var t := entry(str(needs.get("tackle", "")))
			var where: Array = t.get("sold_at", [])
			var name := TranslationServer.translate(str(t.get("name", "")))
			if where.is_empty():
				return TranslationServer.translate("Fishing here takes a %s.") % name
			return TranslationServer.translate("Fishing here takes a %s, sold at %s.") % [name, ", ".join(where.map(func(p): return TranslationServer.translate(str(p))))]
	return ""


## What a market offers him: rods no worse than his in weight and ball (his
## own left out, cheapest first, at most `max_rods`), better reels, and the
## tackle he doesn't carry. Tackle with a 'sold_at' only at those markets
## (`place`; issue #708: the Heat-proof leader at Endlessfog).
static func offers(bag: Backpack, max_rods := 6, place := "") -> Dictionary:
	var c := carried(bag)
	var rod: Dictionary = c.rod
	var w := weight_rank(str(rod.get("weight", "light")))
	var b := ball_rank(str(rod.get("ball", "pearl")))
	var out_rods := rods().filter(func(r): return str(r.id) != str(rod.id) and weight_rank(str(r.weight)) >= w and ball_rank(str(r.ball)) >= b)
	out_rods.sort_custom(func(x, y): return int(x.pearls) < int(y.pearls))
	var reel: Dictionary = c.reel
	var rb := ball_rank(str(reel.get("ball", ""))) if not reel.is_empty() else -1
	var net: Dictionary = c.net
	var nb := ball_rank(str(net.get("ball", ""))) if not net.is_empty() else -1
	return {
		"rods": out_rods.slice(0, max_rods),
		"reels": reels().filter(func(r): return ball_rank(str(r.ball)) > rb),
		# Nets lie on the tackle stall (issue #349), better than his only.
		"tackle": tackle().filter(func(t): return not (c.tackle as Array).has(t) and sold_here(t, place)) + nets().filter(func(n): return ball_rank(str(n.ball)) > nb),
		"camps": camps(),   # every one, as often as he likes (issue #279)
	}


## Buys `id`: pays, and puts it in the backpack where it first fits (turned
## if need be). A rod or reel replaces the one he carries. Returns "" when
## bought, or why not: "unknown", "owned", "pearls" or "room".
static func buy(save: Dictionary, id: String) -> String:
	var e := entry(id)
	var kind := kind_of(id)
	if e.is_empty():
		return "unknown"
	var play: Dictionary = save.play
	var bag := Bags.backpack(play)
	for p in bag.pieces:
		if str(p.item) == id and kind != "camp":
			return "owned"
	var price := int(e.get("pearls", 0))
	if int(save.get("pearls", 0)) < price:
		return "pearls"
	var why := _put_in(save, bag, id)
	if why != "":
		return why
	save.pearls = int(save.get("pearls", 0)) - price
	Achievements.bought(save, id)   # Top Rod, Fully Rigged, A Good Tent (issue #513)
	return ""


## Gives `id` without paying (a Cruro's trade, issue #958): "" when it's in
## the backpack, or "unknown", "owned" or "room".
static func give(save: Dictionary, id: String) -> String:
	if entry(id).is_empty():
		return "unknown"
	var bag := Bags.backpack(save.play)
	for p in bag.pieces:
		if str(p.item) == id and kind_of(id) != "camp":
			return "owned"
	return _put_in(save, bag, id)


## Puts `id` in `bag` (a rod, reel or net replacing his), and the backpack in
## the save; "room" (and nothing saved) when it doesn't fit.
static func _put_in(save: Dictionary, bag: Backpack, id: String) -> String:
	if not place_in(bag, id):
		return "room"
	save.play.backpack = bag.to_dict()
	Wear.fresh(save, id)   # as good as new (issue #950)
	return ""


## Puts `id` in `bag`, a rod, reel or net taking the place of his; false
## when it doesn't fit (the old one is gone from `bag` either way, so try it
## on a copy first when that matters). Nothing is saved.
static func place_in(bag: Backpack, id: String) -> bool:
	var kind := kind_of(id)
	if kind == "rod" or kind == "reel" or kind == "net":
		for p in bag.pieces.duplicate():
			if kind_of(str(p.item)) == kind:
				bag.remove(p)
	return fit_in(bag, id)


## Adds `id` to `bag` where it first fits, trying each turn; false (and
## nothing added) if it doesn't fit anywhere.
static func fit_in(bag: Backpack, id: String) -> bool:
	var piece := bag.add_to_hand(id)
	for turns in 4:
		piece.rot = turns
		var cell := bag.first_fit(piece)
		if cell.x >= 0:
			bag.place(piece, cell)
			return true
	bag.remove(piece)
	return false


## A new game's backpack (`size` columns x rows) with the starter rod in it.
## It goes upright in the last column when it fits there, so the rest of the
## backpack stays one block for fish.
static func starting_backpack(size: Vector2i) -> Dictionary:
	var bag := Backpack.new(size, Bags.tab_size().y)
	var id := str(starter().get("id", "rod_light_pearl"))
	var piece := bag.add_to_hand(id)
	if not bag.place(piece, Vector2i(size.x - 1, 0)):
		bag.remove(piece)
		fit_in(bag, id)
	return bag.to_dict()


## A line saying which fish a rod lands: "Lands light fish." and so on.
static func lands_text(weight: String) -> String:
	match weight_rank(weight):
		0:
			return TranslationServer.translate("Lands light fish.")
		1:
			return TranslationServer.translate("Lands light and medium fish.")
	return TranslationServer.translate("Lands any fish but a legend.")


## What a rod lands, said for that rod: the top one also holds legends.
static func rod_lands_text(rod: Dictionary) -> String:
	if bool(rod.get("legend", false)):
		return TranslationServer.translate("Lands any fish, even a legend.")
	return lands_text(str(rod.get("weight", "light")))


## What a piece of gear does, in a line or two (the market and the backpack).
static func about(e: Dictionary) -> String:
	if e.get("food", false):   # take-away food (issue #712)
		var text := TranslationServer.translate(str(e.get("about", "")))
		if int(e.get("uses", 1)) > 1:
			return text + " " + TranslationServer.translate("Feeds him %d times during a trip, +%d%% energy each.") % [int(e.uses), Battery.share(int(e.energy))]
		return text + " " + TranslationServer.translate("Eat it during a trip: +%d%% energy.") % Battery.share(int(e.energy))
	if e.has("weight"):
		var text := rod_lands_text(e)
		var ease := roundi(float(e.get("ease", 0.0)) * 100.0)
		if ease > 0:
			text += " " + TranslationServer.translate("Fights %d%% easier.") % ease
		return text
	if e.has("head_start"):
		return TranslationServer.translate("A hooked fish starts %d%% closer to landed.") % roundi(float(e.head_start) * 100.0)
	if e.has("haul"):   # a net (issue #349)
		var h: Array = e.haul
		return TranslationServer.translate("From a boat: hauls %d to %d light or medium catches at once, of lower quality, and more junk. Energy drains twice as fast.") % [int(h[0]), int(h[1])]
	return TranslationServer.translate(str(e.get("about", "")))
