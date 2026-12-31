extends SceneTree
## Ways to travel v2 (issue #282): the Shared Wagon or Boat, walking (free,
## slower, more trouble, land only), the Private Wagon with its escort,
## Ride and Ride with Escort, a merchant's free ride; no inns at sea;
## merchant hearts and the offers they make likelier; the reel.

const SaveManagerScript = preload("res://scripts/autoload/save_manager.gd")

var _failures := 0


func _init() -> void:
	_test_water()
	_test_ways_offered()
	_test_walk()
	_test_nights_at_sea()
	_test_hearts()
	_test_hints()
	_test_town_offer()
	_test_merchant_ride()
	_test_campfire_offer()
	_test_reel()
	_test_closed_roads()
	_test_castle_road()
	_test_nights_without_inn()
	_test_road_energy()
	_test_auto_nights_624()
	_test_auto_nights_630()
	if _failures == 0:
		print("All ways-to-travel tests passed.")
	quit(1 if _failures > 0 else 0)


func _test_water() -> void:
	_check(Travel.is_water("Forway", "Triangle"), "the lane to Triangle is out at sea")
	_check(not Travel.is_water("Forway", "Sanbi"), "the road from Forway to Sanbi isn't")
	_check(Travel.water(Travel.find("Forway", "Triangle")) == "all", "Forway to Triangle is all water")
	_check(Travel.water(Travel.find("Freeish", "Ganyrami")) == "none", "Freeish to Ganyrami is all land")
	_check(Travel.water(Travel.find("Sanbi", "Tolerideme")) == "all", "Sanbi to Tolerideme is by boat, through Waterfall (#994)")
	_check(Travel.water(Travel.find("Freeish", "Deltacross")) == "some", "Freeish to Deltacross is partly by boat (#994)")
	var t := Travel.find("Forway", "Triangle")
	_check(Travel.way_name("shared", t) == "Shared Boat" and Travel.way_name("shared", Travel.find("Sanbi", "Forway")) == "Shared Wagon", "the Shared Wagon is a Shared Boat on the water")
	for k in int(t.circles):
		_check(RoadNights.inn_at(t, k) == "", "no road inn at sea (circle %d)" % k)


func _test_ways_offered() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	var land := Travel.find("Forway", "Flatland")
	var sea := Travel.find("Forway", "Triangle")
	_check(Travel.ways_for(save, land) == ["shared", "walk", "private"], "without an Egua on land: shared, walk, private (%s)" % [Travel.ways_for(save, land)])
	_check(Travel.ways_for(save, sea) == ["shared", "private"], "no walking on the water")
	Egua.give(save, "child")
	_check(Travel.ways_for(save, land) == ["ride", "ride_escort"], "with an Egua: Ride and Ride with Escort")
	_check(Travel.has_escort("private") and Travel.has_escort("ride_escort") and Travel.has_escort("merchant") and not Travel.has_escort("shared") and not Travel.has_escort("ride"), "who has an escort")


func _test_walk() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	var trip := Travel.find("Sanbi", "Tolerideme")
	_check(Travel.price_for(save, trip, "walk") == 0, "walking is free")
	_check(Travel.encounter_cut(save, "walk") < 0.0, "trouble is likelier on foot")
	_check(Travel.extra_night_every("walk") == 2 and Travel.extra_night_every("shared") == 0, "on foot, every other circle takes an extra night")
	var on_foot := 0
	var riding := 0
	for day in range(1, 300):
		on_foot += RoadEvents.encounters(day, trip, Travel.encounter_cut(save, "walk")).size()
		riding += RoadEvents.encounters(day, trip, Travel.encounter_cut(save, "shared")).size()
	_check(on_foot > riding, "more trouble on foot (%d > %d)" % [on_foot, riding])
	save.pearls = 0
	var energy := int(save.play.energy)
	var gone := Travel.go(save, "Tolerideme", "walk")
	_check(gone.ok and int(save.pearls) == 0, "a broke Sinoi can still walk")
	_check(int(save.play.energy) == energy - 3, "climbing the Cliff Walk at Waterfall on the way: 3 bars")


func _test_nights_at_sea() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	save.pearls = 1000
	Gear.buy(save, "camp_patched_tent")
	var sea := Travel.find("Forway", "Triangle")
	var ids := RoadNights.options(sea, 0, "", save, "shared").map(func(o): return str(o.id))
	_check(ids == [Inn.WAGON, Inn.DECK], "on the shared boat, a bunk or the deck (#1140) (%s)" % [ids])
	ids = RoadNights.options(sea, 0, "", save, "ride").map(func(o): return str(o.id))
	_check(ids == [Inn.DECK], "on his Egua, only the deck (%s)" % [ids])
	ids = RoadNights.options(sea, 0, RoadNights.MERCHANTS, save, "private").map(func(o): return str(o.id))
	_check(ids == [Inn.WAGON, Inn.DECK], "on a private boat, a bunk or the deck (%s)" % [ids])
	_check(Inn.wake_energy(Inn.DECK, 10, 0) == 4, "the deck wakes him with 35% (rounded up)")


## #624: on the Private Wagon or Boat and riding with an escort the night
## picks itself (the bunk; with the escort, the best free night, or the inn
## again after an inn); on the other ways it still asks.
func _test_auto_nights_624() -> void:
	_check(Travel.auto_nights("private") and Travel.auto_nights("ride_escort"), "the Private Wagon and Ride with Escort pick their nights")
	_check(not Travel.auto_nights("shared") and not Travel.auto_nights("walk") and not Travel.auto_nights("ride"), "the others still ask")
	var save: Dictionary = SaveManagerScript.default_data()
	save.pearls = 1000
	var road := Travel.find("Sanbi", "Forway")
	var private := RoadNights.options(road, 0, "", save, "private")
	_check(str(RoadNights.auto_night(private, save).id) == Inn.WAGON, "the Private Wagon: the bunk")
	var sea := Travel.find("Forway", "Triangle")
	_check(str(RoadNights.auto_night(RoadNights.options(sea, 0, "", save, "private"), save).id) == Inn.WAGON, "the Private Boat: the bunk")
	var escort := RoadNights.options(road, 0, "", save, "ride_escort")
	var pick := str(RoadNights.auto_night(escort, save).id)
	_check(pick == RoadNights.CAMPFIRE or pick == RoadNights.ROUGH, "with an escort and no tent: a campfire or rough (%s)" % pick)
	Gear.buy(save, "camp_patched_tent")
	escort = RoadNights.options(road, 0, "", save, "ride_escort")
	pick = str(RoadNights.auto_night(escort, save).id)
	_check(pick.begins_with(Inn.CAMP), "with a tent, his own camp (%s)" % pick)
	_check(str(RoadNights.auto_night(RoadNights.options(sea, 0, "", save, "ride_escort"), save).id) == Inn.DECK, "at sea with an escort: the deck")


## #630: the merchant's ride picks its nights too (the bunk, or with his own
## Egua the merchants' campfire on land); riding with an escort asks wherever
## there's a road inn, and picks only where there's none.
func _test_auto_nights_630() -> void:
	_check(Travel.auto_nights("merchant"), "the merchant's ride picks its nights")
	var save: Dictionary = SaveManagerScript.default_data()
	save.pearls = 1000
	var road := Travel.find("Sanbi", "Forway")
	_check(str(RoadNights.auto_night(RoadNights.options(road, 0, "", save, "merchant"), save, "merchant").id) == Inn.WAGON, "a merchant's wagon: the bunk")
	save.play.egua = {"kind": "adult"}
	if Egua.owns(save):
		var opts := RoadNights.options(road, 0, "", save, "merchant")
		_check(str(RoadNights.auto_night(opts, save, "merchant").id) == RoadNights.MERCHANTS, "with his Egua: the merchants' campfire every night")
	var inn_k := -1
	var plain_k := -1
	for k in int(road.circles):
		if RoadNights.inn_at(road, k) != "":
			inn_k = k if inn_k < 0 else inn_k
		elif plain_k < 0:
			plain_k = k
	if inn_k >= 0:
		_check(RoadNights.auto_night(RoadNights.options(road, inn_k, "", save, "ride_escort"), save, "ride_escort").is_empty(), "with an escort at a road inn: he's asked")
	if plain_k >= 0:
		_check(not RoadNights.auto_night(RoadNights.options(road, plain_k, "", save, "ride_escort"), save, "ride_escort").is_empty(), "with an escort and no inn: picked for him")
	_check(inn_k >= 0 or plain_k >= 0, "the road has circles to check")


func _test_hearts() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	_check(Merchants.hearts(save, "Sanbi") == 0, "no hearts at first")
	_check(Merchants.add_sale(save, "Sanbi", 60) == 0 and Merchants.add_sale(save, "Sanbi", 60) == 1, "a heart every 100 pearls of fish")
	_check(Merchants.hearts(save, "Sanbi") == 1 and is_equal_approx(Merchants.progress(save, "Sanbi"), 0.2), "1 heart and a fifth")
	_check(Merchants.hearts(save, "Forway") == 0, "hearts are per town")
	Merchants.add_sale(save, "Sanbi", 5000)
	_check(Merchants.hearts(save, "Sanbi") == 10, "at most 10 hearts")
	_check(is_equal_approx(Merchants.town_chance(save, "Sanbi"), 0.35), "35% a day at 10 hearts")
	_check(Merchants.places().has("Sanbi") and not Merchants.places().has("Cruro") and not Merchants.places().has("Aldemeri"), "every market town, no others")
	# Selling at the market counts.
	var s2: Dictionary = SaveManagerScript.default_data()
	var bag := Backpack.new(Vector2i(10, 10))
	bag.add_to_hand("sanbi", 0, {"fish": "sanbi", "quality": 0, "size": 1.0})
	var sale := Market.sell(s2, bag, bag.pieces.duplicate(), "Sanbi")
	_check(int(sale.earned) > 0 and Merchants.points(s2, "Sanbi") == int(sale.earned), "a sale's pearls are points with the merchants")


## The Journal's Merchants page shows hints, not numbers (issue #462), and
## its map rings where Sinoi is: his town, or on the road his circle.
func _test_hints() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	_check(Merchants.next_hint(save, "Sanbi") == "begun" and Merchants.ride_hint(save, "Sanbi") == "rare", "no hearts yet: just begun, rides rare")
	save.play.hearts = {"Sanbi": 130}
	_check(Merchants.next_hint(save, "Sanbi") == "halfway", "a heart and 30 pearls: halfway to the next")
	save.play.hearts = {"Sanbi": 175}
	_check(Merchants.next_hint(save, "Sanbi") == "almost", "75 of 100: almost")
	save.play.hearts = {"Sanbi": 195}
	_check(Merchants.next_hint(save, "Sanbi") == "any_sale", "95 of 100: any sale now")
	save.play.hearts = {"Sanbi": 400}
	_check(Merchants.ride_hint(save, "Sanbi") == "sometimes", "4 hearts (17% a day): rides sometimes")
	save.play.hearts = {"Sanbi": 600}
	_check(Merchants.ride_hint(save, "Sanbi") == "often", "6 hearts (23% a day): rides often")
	save.play.hearts = {"Sanbi": 5000}
	_check(Merchants.next_hint(save, "Sanbi") == "full" and Merchants.ride_hint(save, "Sanbi") == "very_often", "every heart: all hearts, rides very often")
	save.location = "Forway"
	_check(MerchantsMap.where_sinoi_is(save).is_equal_approx(Travel.point("Forway")), "the map rings his town")
	save.play.journey = {"from": "Forway", "to": "Sanbi", "at": 3}
	_check(MerchantsMap.where_sinoi_is(save).is_equal_approx(Travel.circles("Forway", "Sanbi")[2].at), "on the road, the circle he's at")
	save.play.journey.at = 0
	_check(MerchantsMap.where_sinoi_is(save).is_equal_approx(Travel.point("Forway")), "before the first circle, the town he set out from")


func _test_town_offer() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	save.location = "Sanbi"
	# Some day in the first 200 has an offer, and it is the same when rolled again.
	var found := -1
	for day in range(1, 200):
		if Merchants.town_offer(save, "Sanbi", day) != "":
			found = day
			break
	_check(found > 0, "some day brings an offer")
	save.play.day = found
	var offer := Merchants.roll_town(save)
	_check(not offer.is_empty() and Merchants.destinations("Sanbi").has(str(offer.to)), "the offer goes to a neighbour (%s)" % [offer])
	_check(Merchants.roll_town(save).is_empty(), "rolled once a day")
	_check(Merchants.offer_for(save, str(offer.to)), "the offer stands today")
	var trip := Travel.find("Sanbi", str(offer.to))
	_check(Travel.ways_for(save, trip).has("merchant"), "and is on the reel")
	save.play.day = found + 1
	_check(not Merchants.offer_for(save, str(offer.to)), "but not tomorrow")
	# More hearts, more offers.
	var plain := 0
	var friendly := 0
	var fan: Dictionary = SaveManagerScript.default_data()
	Merchants.add_sale(fan, "Sanbi", 1000)
	for day in range(1, 400):
		plain += 1 if Merchants.town_offer(save, "Sanbi", day) != "" else 0
		friendly += 1 if Merchants.town_offer(fan, "Sanbi", day) != "" else 0
	_check(friendly > plain * 3, "hearts make offers likelier (%d > %d)" % [friendly, plain])
	_check(Merchants.destinations("Forway").all(func(p): return not Travel.off_limits(str(p))), "never off-limits places")


func _test_merchant_ride() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	save.location = "Sanbi"
	save.play.day = 5
	save.play.offer = {"at": "Sanbi", "day": 5, "to": "Forway"}
	var trip := Travel.find("Sanbi", "Forway")
	_check(Travel.price_for(save, trip, "merchant") == 0, "the merchant's ride is free")
	_check(Travel.has_bunk(save, "merchant"), "with a bunk, without an Egua")
	var inn_k := -1
	for k in int(trip.circles):
		if RoadNights.inn_at(trip, k) != "":
			inn_k = k
			break
	if inn_k >= 0:
		var full := 0
		var half := 0
		for o in RoadNights.options(trip, inn_k, "", save, "shared"):
			if Inn.tier(str(o.id)).size() > 0:
				full = int(o.price)
		for o in RoadNights.options(trip, inn_k, "", save, "merchant"):
			if Inn.tier(str(o.id)).size() > 0:
				half = int(o.price)
		_check(half == roundi(full * 0.5), "road inns at half price (%d of %d)" % [half, full])
	save.pearls = 0
	var gone := Travel.go(save, "Forway", "merchant")
	_check(gone.ok and save.play.offer.is_empty(), "the ride uses the offer up")
	var rider: Dictionary = SaveManagerScript.default_data()
	Egua.give(rider, "child")
	_check(not Travel.has_bunk(rider, "merchant"), "with an Egua, a free ride with escort, no bunk")


func _test_campfire_offer() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	var yes := 0
	for day in range(1, 200):
		yes += 1 if Merchants.campfire_offer(save, "Forway", day, 0) else 0
	_check(yes > 20 and yes < 80, "the merchants' campfire offers a ride about a fifth of the time (%d of 199)" % yes)
	_check(Merchants.campfire_offer(save, "Forway", 7, 1) == Merchants.campfire_offer(save, "Forway", 7, 1), "the same each time")


func _test_reel() -> void:
	var reel := ReelPicker.new()
	reel.size = Vector2(130, 60)
	var cards := []
	for i in 3:
		cards.append(Label.new())
	reel.set_cards(cards, 1)
	_check(reel.index == 1 and reel.card_count() == 3, "the reel starts on the asked card")
	var seen := []
	reel.picked.connect(func(i): seen.append(i))
	reel.go_to(5, false)
	_check(reel.index == 2 and seen == [2], "turning past the end stops on the last card")
	reel.go_to(2, false)
	_check(seen == [2], "no signal when it doesn't move")
	reel.free()


## Closed roads (Deovandski, 2026-12-13, #777): never the desert between
## Sundeath and Flatland, never Forway to Tolerideme by Bahyum. Sundeath to
## Midridge is open: it runs through the desert's transitional zone (2026-12-22).
func _test_closed_roads() -> void:
	_check(Travel.closed_road("Sundeath", "Flatland") == "sinoi" and Travel.closed_road("Flatland", "Sundeath") == "sinoi", "the desert road is closed, both ways: Sinoi himself does not travel there")
	_check(Travel.closed_road("Forway", "Bahyum") != "" and Travel.closed_road("Tolerideme", "Bahyum") != "", "so is the Bahyum road")
	_check(Travel.closed_road("Forway", "Sanbi") == "", "other roads are open")
	for pair in [["Sundeath", "Flatland"], ["Flatland", "Sundeath"], ["Forway", "Tolerideme"], ["Tolerideme", "Forway"], ["Gandew", "Sundeath"]]:
		var trip := Travel.find(pair[0], pair[1])
		for leg in trip.get("legs", []):
			_check(Travel.closed_road(str(leg.from), str(leg.to)) == "", "%s to %s never takes %s to %s" % [pair[0], pair[1], leg.from, leg.to])
	_check(not Travel.find("Sundeath", "Flatland").is_empty(), "Sundeath and Flatland still reach each other, the long way")
	var by_waterfall := false
	for leg in Travel.find("Forway", "Tolerideme").legs:
		by_waterfall = by_waterfall or str(leg.to) == "Waterfall"
	_check(by_waterfall, "Forway to Tolerideme goes by Waterfall")
	_check(not Merchants.destinations("Sundeath").has("Flatland") and not Merchants.destinations("Flatland").has("Sundeath"), "no merchant ride across the desert")
	# Sundeath to Midridge stays open (Deovandski, 2026-12-22: "that horizontal path is not in the
	# full desert but rather in the transitional zone. So not terrible weather for him").
	_check(Travel.closed_road("Sundeath", "Midridge") == "" and Travel.closed_road("Midridge", "Sundeath") == "", "the road from Sundeath to Midridge is open")
	var across := Travel.find("Sundeath", "Midridge")
	_check(int(across.get("circles", 0)) == 8 and across.get("legs", []).size() == 1, "Sundeath to Midridge is its own 8-circle road (%d)" % int(across.get("circles", 0)))


## The road past Bahyum opens on the days its castle isn't moody (Deovandski,
## 2026-12-31, #1174), by the lore's Bahyum-meter: the same days in every game.
func _test_castle_road() -> void:
	# From HusbandOutWorld tools/castle_mood.py, mood(): days since year 0 -> band.
	var lore := {0: 1, 7: 3, 370475: 3, 370700: 5, 370900: 3, 371003: 5, 372222: 3, 400001: 3}
	for n in lore:
		var band := mini(5, int(CastleMood.at_ordinal(int(n)) * 5) + 1)
		_check(band == int(lore[n]), "day %d of the lore: band %d (%d)" % [n, lore[n], band])
	var calm := 0
	var moody := 0
	for day in range(1, 200):
		if CastleMood.calm(day):
			calm = day
		else:
			moody = day
	_check(calm > 0 and moody > 0, "it's calm on some days and moody on others")
	for ends in [["Forway", "Tolerideme"], ["Tolerideme", "Forway"]]:
		var open := Travel.find(ends[0], ends[1], false, calm)
		var shut := Travel.find(ends[0], ends[1], false, moody)
		_check(int(open.circles) == 13 and Travel.past_castle(open) and int(open.day) == calm, "calm: %s to %s goes past the castle (%d)" % [ends[0], ends[1], int(open.circles)])
		_check(int(shut.circles) == 14 and not Travel.past_castle(shut), "moody: by Waterfall (%d)" % int(shut.circles))
	_check(Travel.off_limits("Bahyum") and Travel.find("Forway", "Bahyum", false, calm).is_empty(), "he never stops at the castle")
	_check(not RoadEvents.warnings(Travel.find("Forway", "Tolerideme", false, calm)).is_empty(), "and the map says where the road goes")
	_check(Travel.closed_road("Flatland", "Sundeath", calm) != "", "the desert's road stays closed on any day")
	var save: Dictionary = SaveManagerScript.default_data()
	save.location = "Forway"
	save.pearls = 1000
	save.play.day = calm
	var gone := Travel.go(save, "Tolerideme")
	_check(bool(gone.ok) and Travel.past_castle(gone.trip), "he takes it that day")
	for r in Travel.routes():
		if str(r.from) == "Bahyum" or str(r.to) == "Bahyum":
			_check(RoadEvents.leg_at(Travel.find("Forway", "Tolerideme", false, calm), 5).size() > 0, "its circles hold what any road's do")


## No inn tonight: the night picks itself (Deovandski, 2026-12-13, #783: "If
## there is no inn on a given circle, it auto selected campfire and moves
## on"); with an inn the card asks.
func _test_nights_without_inn() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	var trip := Travel.find("Freeish", "Blood")
	var asked := 0
	var auto := 0
	for i in int(trip.circles):
		var opts := RoadNights.options(trip, i, "", save, "walk")
		_check(opts.any(func(o): return str(o.id) == RoadNights.CAMPFIRE), "circle %d: a campfire" % i)
		_check(not opts.any(func(o): return str(o.id) == RoadNights.ROUGH), "circle %d: no rough" % i)
		if RoadNights.has_inn(opts):
			asked += 1
		else:
			auto += 1
			_check(str(RoadNights.auto_night(opts, save).get("id", "")) == RoadNights.CAMPFIRE, "circle %d, no inn: the campfire, picked for him" % i)
	_check(auto > 0, "a road off the main ones has nights with no inn (%d asked, %d picked)" % [asked, auto])
	# At sea, the boat's bunk or the deck: no inn, so it picks itself too (Deovandski,
	# 2026-12-13: "if the only option is Deck when travelling, then it auto
	# travels").
	var sea := {}
	for r in Travel.routes():
		if Travel.is_water(str(r.from), str(r.to)):
			sea = Travel.find(str(r.from), str(r.to))
			break
	_check(not sea.is_empty(), "a sea lane to test")
	var at_sea := RoadNights.options(sea, 0, "", save, "shared")
	_check(at_sea.size() == 2 and not RoadNights.has_inn(at_sea), "out at sea: the bunk or the deck, no inn")
	_check(str(RoadNights.auto_night(at_sea, save).get("id", "")) == Inn.WAGON, "so the bunk is picked for him and the boat sails on")
	save.pearls = 1000
	Gear.buy(save, "camp_oiled_tent")
	var own := RoadNights.auto_night(RoadNights.options(trip, 1, "", save, "walk"), save)
	_check(str(own.id).begins_with(Inn.CAMP) and str(own.id).ends_with(Inn.FIRE), "with his own camp, it's pitched by the fire (%s)" % own.id)


## A circle of travel takes half a bar, and the night's bed decides what he
## wakes with: a bed that gives less keeps the bar he's part way through
## (Deovandski, 2026-12-13, #783: "spend half/bar energy with every travel circle").
func _test_road_energy() -> void:
	_check(is_equal_approx(Travel.energy_per_circle(), 0.5), "half a bar a circle")
	var save: Dictionary = SaveManagerScript.default_data()
	var full := Skills.max_energy(save)
	save.play.energy = full
	save.play.bar_used = 0.0
	TimeKeeper.spend(save, 0.5)
	_check(int(save.play.energy) == full and is_equal_approx(TimeKeeper.bar_left(save), 0.5), "one circle: half the bar in use")
	TimeKeeper.spend(save, 0.5)
	_check(int(save.play.energy) == full - 1 and is_equal_approx(TimeKeeper.bar_left(save), 1.0), "two circles: a whole bar")
	TimeKeeper.spend(save, 0.5)
	RoadNights.sleep(save, RoadNights.CAMPFIRE, 0)
	_check(int(save.play.energy) == full - 1 and is_equal_approx(TimeKeeper.bar_left(save), 0.5), "a campfire gives less than he had: the half bar stays used")
	save.pearls = 1000
	RoadNights.sleep(save, "amethyst", 0)
	_check(int(save.play.energy) > full - 1 and is_equal_approx(TimeKeeper.bar_left(save), 1.0), "a good road inn fills him up with a fresh bar")
	save.play.energy = 1
	save.play.bar_used = 0.0
	for c in 4:
		TimeKeeper.spend(save, 0.5)
	_check(int(save.play.energy) == 0, "never below empty")


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: ", what)
