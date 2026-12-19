class_name LureGlow
extends RefCounted
## The Lure Glow Gel (issue #966; World Lore: Science - Nari Gels › Lure Glow
## Gel, HusbandOutWorld Q&A P20; Deovandski picked the glowing lure and its
## name). A Nari Gel shop makes it from Hotasol glow. Carried, it goes on the
## lure by itself at dusk or at night, like the other gels (Crafting.use_carried),
## and glows like a courting Hotasol: until the trip ends, at dusk and at
## night, the fish that eat Hotasol (the Food Chains) bite `factor` times as
## often, only where they can already bite (Trip.pick).
##
##   LureGlow.time(save)             # dusk or night: when the glow shows
##   LureGlow.on(save)               # the gel is on and it's dusk or night
##   LureGlow.factor(fish)           # 2.0 for a Fihi, 1.0 for a Karkoi


static func rules() -> Dictionary:
	return GelShop.config().get("lure_glow", {})


## The fish that eat Hotasol (fish.json ids).
static func draws() -> Array:
	return rules().get("draws", [])


## Dusk (the half timehunks named in "dusk") or night: when the glow shows.
static func time(save: Dictionary) -> bool:
	if TimeKeeper.is_night(save):
		return true
	return (rules().get("dusk", []) as Array).has(TimeKeeper.now_name(save))


## The gel is on the lure and it's dusk or night.
static func on(save: Dictionary) -> bool:
	return Crafting.has_glow(save) and time(save)


## How much more often `fish` (a fish.json entry, or a young, legend or Hash
## one of it) bites with the glow on.
static func factor(fish: Dictionary) -> float:
	var id := str(fish.get("id", ""))
	var base := str(fish.get("hash_of", fish.get("base", id)))
	if draws().has(id) or draws().has(base):
		return float(rules().get("factor", 2.0))
	return 1.0
