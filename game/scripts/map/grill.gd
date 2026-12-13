class_name Grill
extends RefCounted
## Grilling a fish at a fire on the road (issue #430; Deovandski: "When
## travelling we give sinoi the option to grill a fish on a campfire and Sinoi
## had to play a minigame of rolling the fish in the fire. Sinoi can use small
## or medium fish for it."). Before a night by a fire (a main road's campfire,
## the merchants' campfire, his camp pitched by one), he may grill a small or
## medium fish (fish.json weight light or medium) from the backpack, never a
## Hash fish (its meat is irradiated and unfit to eat: World Lore). The land
## game Grill the Fish decides it: grilled well he eats it and wakes with more
## energy (inns.json road › grill); burnt, it's lost. Either way the fish is
## gone from the backpack.
##
##   Grill.is_fire("campfire")            # true
##   Grill.choices(save)                  # [{"item", "name", "young"}], best first
##   Grill.eat(save, "sanbi", true)       # bars it'll give in the morning

const GAME := "grill_fish"
const MAX_CHOICES := 3


## Whether the night `id` (RoadNights) is by a fire.
static func is_fire(id: String) -> bool:
	return id == Inn.CAMPFIRE or id == Inn.MERCHANTS or id.ends_with(Inn.FIRE)


## Whether a fish can go on the spit: small or medium, and not Hash.
static func grillable(fish: Dictionary) -> bool:
	return not fish.is_empty() and not fish.has("hash_of") and not Junk.is_junk(str(fish.get("id", ""))) \
		and str(fish.get("weight", "")) in ["light", "medium"]


## The bars a grilled fish gives in the morning.
static func energy_of(fish: Dictionary) -> int:
	var by: Dictionary = Inn.road().get("grill", {}).get("energy", {})
	return int(by.get(str(fish.get("weight", "")), 0))


## The fish in his backpack he could grill tonight, one of each kind (a
## young one is its own kind: it's a weight class lighter), the most filling
## first, at most MAX_CHOICES: [{"item": backpack item, "name": the fish's
## name, "young": bool}].
static func choices(save: Dictionary) -> Array:
	var seen := {}
	var out := []
	for p in Bags.backpack(save.get("play", {})).fish():
		var item := str(p.item)
		if seen.has(item):
			continue
		seen[item] = true
		var fish := FishCatalog.entry(item)
		if grillable(fish):
			out.append({"item": item, "name": str(fish.get("name", item)), "young": bool(fish.get("young", false))})
	out.sort_custom(func(a, b): return energy_of(FishCatalog.entry(str(a.item))) > energy_of(FishCatalog.entry(str(b.item))))
	return out.slice(0, MAX_CHOICES)


## Takes one `item` out of the backpack (the smallest, so he keeps the best
## for the market) and, when it `grilled` well, returns the bars it gives
## him in the morning; burnt, 0. Returns -1 if he had none.
static func eat(save: Dictionary, item: String, grilled: bool) -> int:
	var play: Dictionary = save.play
	var bag := Bags.backpack(play)
	var pick: Dictionary = {}
	for p in bag.fish():
		if str(p.item) != item:
			continue
		if pick.is_empty() or float(p.get("data", {}).get("size_cm", 0.0)) < float(pick.get("data", {}).get("size_cm", 0.0)):
			pick = p
	if pick.is_empty():
		return -1
	bag.remove(pick)
	play.backpack = bag.to_dict()
	return energy_of(FishCatalog.entry(item)) if grilled else 0


## After the night: the meal's bars on top of what he woke with, never more
## than his full energy.
static func wake_fed(save: Dictionary, bars: int) -> void:
	if bars <= 0:
		return
	var play: Dictionary = save.play
	var now := int(play.get("energy", 0))
	play.energy = maxi(now, mini(now + bars, Skills.max_energy(save)))


## The night card's Craft tile, where there's a fire (Deovandski, 2026-12-13,
## #783: "One less clicking"): crafting before he sleeps, then the card asks
## again. No price under it.
static func craft_choice() -> Dictionary:
	return {"id": "craft", "craft": true, "no_price": true, "icon": HudIcons.icon("craft"),
		"caption": TranslationServer.translate("Craft"), "text": TranslationServer.translate("Craft by the fire"),
		"about": TranslationServer.translate("Craft before he sleeps, by the fire: each craft takes a timehunk of his time and energy. Then pick where he sleeps.")}
