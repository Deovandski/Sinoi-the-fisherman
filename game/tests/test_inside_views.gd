extends SceneTree
## Towns with more than one view (white paper chapter 9, "Inside a town"; issue
## #1123): every service is a pin in one of them and in no other, a door leads
## to a view and back, he keeps out of where the lore doesn't let him, Sundeath
## opens from outside and keeps him on its roadway, the embassy's floors open
## their own desks. The towns are made up (tests/inside_fixture.gd).

const SaveManagerScript := preload("res://scripts/autoload/save_manager.gd")
const DIRS: Array[Vector2] = [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]

var _failures := 0


func _init() -> void:
	InsideFixture.on()
	_test_views()
	_test_nothing_missing()
	_test_doors()
	_test_kept_out()
	_test_roadway()
	_test_embassy()
	_test_floors()
	_test_reach()
	InsideFixture.off()
	_check(CityViews.of("test-embassy").is_empty(), "the game's own towns are back")
	if _failures == 0:
		print("INSIDE VIEWS OK")
	quit(1 if _failures > 0 else 0)


func _save_at(place: String) -> Dictionary:
	var save: Dictionary = SaveManagerScript.default_data()
	save.location = place
	save.play.intro_seen = true
	save.play.day = 2
	while VrakiDate.is_rest_day(save.play.day):
		save.play.day += 1
	return save


func _ids(pins: Array) -> Array:
	return pins.map(func(p): return str(p.id))


func _by_id(pins: Array, id: String) -> Dictionary:
	for p in pins:
		if str(p.id) == id:
			return p
	return {}


func _test_views() -> void:
	_check(CityViews.entry("Gandew") == "Gandew" and CityViews.all("Gandew") == ["Gandew", "gandew-inside", "test-embassy"], "Gandew: outside first, then the mountain and the embassy (%s)" % [CityViews.all("Gandew")])
	_check(CityViews.entry("Sundeath") == "sundeath-outside" and CityViews.all("Sundeath") == ["sundeath-outside", "Sundeath"], "Sundeath: from outside first (%s)" % [CityViews.all("Sundeath")])
	_check(CityViews.all("Sanbi")[0] == CityViews.entry("Sanbi"), "every town opens on a view it has")


func _test_nothing_missing() -> void:
	for id in ["Gandew", "Sundeath"]:
		var save := _save_at(id)
		var pins := CityPoints.everywhere(save, id)
		for s in TownServices.at(save, id):
			var n := pins.filter(func(p): return CityPoints.offers(p, str(s.id)) and str(p.part) == "" or str(p.behind) == str(s.id)).size()
			# (A market's stall with no building here is sold on its square.)
			_check(n == 1 or (n == 0 and TownShops.on_square(str(s.id))) or (str(s.id) == "inn" and n == Inn.tiers_at(id).size()), "%s: %s is in one view, once (%d)" % [id, s.id, n])
		for i in Travel.fishing(id).size():
			_check(pins.filter(func(p): return str(p.service) == "fish" and int(p.fish) == i).size() == 1, "%s: its water %d has a pin" % [id, i])
		for r in Travel.routes():
			var to := str(r.to) if str(r.from) == id else str(r.from) if str(r.to) == id else ""
			_check(to == "" or pins.any(func(p): return (p.leads as Array).has(to)), "%s: a way out to %s" % [id, to])
	var inside := CityPoints.pins(_save_at("Gandew"), "Gandew", "gandew-inside", ["Gandew"])
	_check(inside.any(func(p): return p.service == "market") and not CityPoints.pins(_save_at("Gandew"), "Gandew").any(func(p): return p.service == "market"), "Gandew's market is in the mountain only")
	_check(not CityPoints.pins(_save_at("Sundeath"), "Sundeath").any(func(p): return p.service == "road"), "Sundeath's roads start outside")


func _test_doors() -> void:
	var save := _save_at("Gandew")
	var foot := _by_id(CityPoints.pins(save, "Gandew"), "foot")
	_check(foot.service == "door" and foot.to == "gandew-inside" and foot.title == "Inside" and foot.go == "Go in", "the door at the foot goes in (%s)" % foot)
	var high := _by_id(CityPoints.pins(save, "Gandew"), "high")
	_check(high.title == "High-Gandew" and high.sub == "Inside", "a door is called what its other side is (%s)" % high)
	var out := _by_id(CityPoints.pins(save, "Gandew", "gandew-inside", ["Gandew"]), "high-gandew")
	_check(out.service == "door" and out.to == "Gandew" and out.title == "High-Gandew" and out.go == "Go out", "the gate of High-Gandew goes back out (%s)" % out)


func _test_kept_out() -> void:
	var pins := CityPoints.pins(_save_at("Gandew"), "Gandew", "gandew-inside", ["Gandew"])
	var down := _by_id(pins, "dungeons")
	_check(down.service == "closed" and down.shut != "" and down.go != "", "the dungeons say why not (%s)" % down)
	_check(pins.filter(func(p): return p.title == "Dungeons").size() == 1, "and say it once, though they're a spot and a floor")
	var city := CityPoints.pins(_save_at("Sundeath"), "Sundeath", "Sundeath", ["sundeath-outside"])
	_check(str(_by_id(city, "sundeath-pharaohs").shut) != "", "nor to the Pharaohs")
	_check(not _ids(city).has("sundeath-sundeath-embassy") and city.any(func(p): return p.service == "embassy" and p.shut == ""), "an embassy past the roadway is on it instead")
	_check(CityViews.keeps_out({"access": "a new word"}) != "" and CityViews.keeps_out({}) == "" and CityViews.keeps_out({"access": "badge"}) == "", "an access the game doesn't know keeps him out")
	var door: Dictionary = CityViews.of("Gandew").doors[0]
	door.access = "staff"
	_check(not CityViews.all("Gandew").has("gandew-inside") or CityViews.doors("Gandew").any(func(d): return d.id == "high"), "a closed door doesn't count as a way in")
	_check(str(_by_id(CityPoints.pins(_save_at("Gandew"), "Gandew"), "foot").shut) != "", "and says so")
	door.erase("access")


func _test_roadway() -> void:
	var pins := CityPoints.pins(_save_at("Sundeath"), "Sundeath", "Sundeath", ["sundeath-outside"])
	for p in pins:
		if p.shut == "":
			_check(CityViews.on_way("Sundeath", p.spot), "%s is on the roadway (%s)" % [p.id, p.spot])
	var open := pins.filter(func(p): return p.shut == "")
	for i in range(1, open.size()):
		for at in CityViews.path("Sundeath", open[i - 1].spot, open[i].spot):
			_check(CityViews.on_way("Sundeath", at), "from %s to %s he stays on it (%s)" % [open[i - 1].id, open[i].id, at])
	_check(CityViews.on_way("Gandew", Vector2(5, 5)), "a town without a roadway lets him anywhere")


func _test_embassy() -> void:
	var save := _save_at("Gandew")
	var door := _by_id(CityPoints.pins(save, "Gandew"), "gandew-gandew-embassy")
	_check(door.service == "door" and door.behind == "embassy" and door.title == "Gandew Embassy" and door.shut == "", "the embassy's spot is its door (%s)" % door)
	var pins := CityPoints.pins(save, "Gandew", "test-embassy", ["Gandew"])
	var parts := pins.filter(func(p): return p.service == "embassy").map(func(p): return str(p.part))
	parts.sort()
	var all := EmbassyDesk.SERVICES.duplicate()
	all.sort()
	_check(parts == all, "every service of the embassy is on a floor (%s)" % [parts])
	# At the lore's spot when it has one, else where there's most room on that floor.
	var board := _by_id(pins, "f1-embassy-bounties")
	_check(board.spot == Vector2(250, 380) and board.sub == "Quest boards" and board.title == EmbassyDesk.title("bounties"), "the bounties are at the quest boards (%s)" % board)
	_check(_by_id(pins, "f2-embassy-store").spot.x == 240.0 and _by_id(pins, "f2-embassy-loan").spot.x == 380.0, "storing is at the bank, a loan at its desk")
	var junk := _by_id(pins, "f1-embassy-junk")
	_check(junk.spot == Vector2(381, 380) and junk.sub == "Lounge", "a desk the lore doesn't have yet is still on its floor (%s)" % junk)
	_check(pins.all(func(p): return (p.mark as Dictionary).is_empty()), "nothing waits for him in a new game")
	Loans.loans(save).forway = {"owed": 100.0, "since_day": 1, "borrowed": 100.0, "last_paid": 1}
	_check(str(_by_id(CityPoints.pins(save, "Gandew", "test-embassy", ["Gandew"]), "f2-embassy-loan").mark.get("text", "")) == "!", "a loan he owes shows on its desk")
	ForwayDebt.call_in(save)
	var flagged := CityPoints.pins(save, "Gandew", "test-embassy", ["Gandew"]).filter(func(p): return p.service == "embassy" and p.shut == "")
	_check(flagged.map(func(p): return p.part) == ["loan"], "with his badge flagged, only the loan's desk serves him")
	Loans.loans(save).erase("forway")
	# The way in from anywhere (his stored balls on the status, an old tile).
	var way := CityViews.way_to("Gandew", "embassy")
	_check(way.to == "test-embassy" and way.trail == [{"view": "Gandew", "pin": "gandew-gandew-embassy"}], "the way to it is through its door (%s)" % way)
	way = CityViews.way_to("Sundeath", "embassy")
	_check(way.to == "test-embassy" and way.trail.is_empty() and way.arrive == "front-door", "a town whose door he can't use has the same embassy (%s)" % way)
	_check(_by_id(pins, "f3-embassy-escort").sub == "Floor 3", "a floor with no name has its number")
	_check(_by_id(pins, "f4").service == "closed" and _by_id(pins, "f4").shut != "", "staff floors are closed")
	_check(_by_id(pins, "front-door").to == "back" and _by_id(pins, "front-door").go == "Go out", "and its front door goes back out")
	while not VrakiDate.is_rest_day(save.play.day):
		save.play.day += 1
	_check(str(_by_id(CityPoints.pins(save, "Gandew"), "gandew-gandew-embassy").shut) != "", "on Forrday its door is closed")


func _test_floors() -> void:
	var way := CityViews.path("gandew-inside", Vector2(120, 372), Vector2(266, 160))
	_check(way[0] == Vector2(120, 372) and way[way.size() - 1] == Vector2(266, 160), "the way ends at the gate")
	_check(Array(way) == [Vector2(120, 372), Vector2(320, 372), Vector2(320, 296), Vector2(400, 296), Vector2(400, 160), Vector2(266, 160)], "up the stairs, then the elevator (%s)" % [way])
	_check(CityViews.path("gandew-inside", Vector2(120, 372), Vector2(450, 372)).size() == 2, "straight along one floor")


## A controller reaches every pin of every view, and no two are too close.
func _test_reach() -> void:
	var city := CityView.new()
	for place in ["Gandew", "Sundeath"]:
		for view in CityViews.all(place):
			var pins := CityPoints.pins(_save_at(place), place, view)
			city.pins = pins
			for i in pins.size():
				for j in range(i + 1, pins.size()):
					var d := ((pins[i].at - pins[j].at) as Vector2).abs()
					_check(d.x >= 20.0 or d.y >= 20.0, "%s: %s and %s have a finger's room (%s)" % [view, pins[i].id, pins[j].id, d])
			var seen := {0: true}
			var next := [0]
			for from in next:
				for dir in DIRS:
					var to := city.toward(from, dir)
					if to >= 0 and not seen.has(to):
						seen[to] = true
						next.append(to)
			_check(seen.size() == pins.size(), "%s: the d-pad reaches every pin (%d of %d)" % [view, seen.size(), pins.size()])
			_check(_ids(pins).size() == _unique(_ids(pins)), "%s: no two pins share an id" % view)
	city.free()


func _unique(list: Array) -> int:
	var seen := {}
	for x in list:
		seen[x] = true
	return seen.size()


func _check(ok: bool, label: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: ", label)
