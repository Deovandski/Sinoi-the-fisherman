class_name CityPoints
extends RefCounted
## The pins on a town's picture: every spot he can go to there, from the lore's
## spots (CityViews), what the town offers today (TownServices), its waters and
## its roads out.
##
##   CityPoints.pins(save, "Sanbi")                                  # its main view
##   CityPoints.pins(save, "Gandew", "gandew-inside", ["Gandew"])   # another, and the ones he came through
##   # [{"id": "sanbi-old-wharf", "service": "fish", "title": "Old Wharf",
##   #   "sub": "Ocean", "line": …, "go": "Go fishing", "icon": Texture2D,
##   #   "spot": where he stands, "at": the pin's middle, "shut": "", "done": false,
##   #   "fish": 1, "level": "", "tier": "", "leads": [], "placed": true}, …]
##
## A service with no spot of its own is put on a street by itself, near the
## market ('placed' is false then), so nothing he can do in a town is ever
## missing from its picture.
##
## In a town of several views ("Inside a town") each service is in the view that
## has its spot; one with none is on a street of the main view, and the roads
## and shores are in the view the town opens on. A 'door' pin leads to the view
## 'to' and comes out at its door 'arrive'; a 'closed' one is a place he doesn't
## go. 'behind' is the service a door hides (the embassy), 'part' the embassy's
## desk (EmbassyDesk), and 'mark' what waits there ({"text", "color"}).
##
## Whether there's a market square, and which shops share one pin ('shops'), is
## the culture of the town's region (TownMarkets).

const APART := 23.0    # no two pins closer than this, each way: a finger's room
const PIN := 19.0
const STANDS := 14.0   # a pin leaves this much over its spot, for Sinoi to stand there
const EDGE := 14.0     # how near the picture's edge a pin's middle may be


static func pins(save: Dictionary, place: String, view := "", trail := []) -> Array:
	var out := []
	var key := view if view != "" else place
	var seen_from := CityViews.of(key)
	if seen_from.is_empty():
		return out
	var main := key == place               # where a service without a spot goes
	var first := key == CityViews.entry(place)   # where the roads and the shores are
	var services := {}
	for s in TownServices.at(save, place):
		services[str(s.id)] = s
	var beds := Inn.tiers_at(place)
	var waters := Travel.fishing(place)
	var wet := {}   # the waters that have a pin
	var square := TownMarkets.has_square(place)
	var stand := {}   # the lore's market, where there's no square, until something stands there
	var at_door := {}   # a spot with a door: what's there is behind it
	for d in seen_from.get("doors", []):
		at_door[str(d.get("point", d.id))] = d
	for p in seen_from.get("points", []):
		var opens := _opens(p)
		var tier := _tier_of(place, beds, str(p.get("name", "")))
		if tier != "":
			opens = "inn"
		var service := opens.get_slice(":", 0)
		if at_door.has(str(p.id)):
			out.append(_door_pin(at_door[str(p.id)], p, place, trail, services.get(service, {})))
			continue
		var why := CityViews.keeps_out(p)
		if why != "":
			# Somewhere he doesn't go: it says so. A service there is on his side
			# of town instead, as one with no spot is.
			if service == "" and str(p.get("name", "")) != "":
				out.append(_closed_pin("", why, p))
			continue
		match service:
			"":
				continue
			"fish":
				var kind := opens.get_slice(":", 1) if opens.contains(":") else ""
				var i := _water(waters, kind)
				if i < 0:
					continue
				for k in waters.size():
					if kind == "" or k == i:
						wet[k] = true
				out.append(_fish_pin(save, place, waters, i, kind != "" or waters.size() == 1, p))
			"levels":
				if Levels.has_levels(place):
					out.append(_pin(service, TranslationServer.translate("Elevator"), "", HudIcons.icon("deck"), p))
			"inn":
				if services.has("inn") and (tier != "" or beds.is_empty()):
					var pin := _service_pin(services["inn"], p)
					_bed(pin, place, tier)
					out.append(pin)
			"market" when not square:
				stand = p
			_:
				if services.has(service):
					out.append(_service_pin(services[service], p))
	for d in seen_from.get("doors", []):
		if not d.has("point"):
			out.append(_door_pin(d, d, place, trail, {}))
	for pin in _floor_pins(save, place, key, services):
		# A closed floor whose own spot already says so (Gandew's dungeons).
		if pin.service != "closed" or not out.any(func(o): return o.service == "closed" and o.title == pin.title):
			out.append(pin)
	# What has no spot of its own, in this view or behind a door.
	var seen := {}
	for pin in out:
		seen[str(pin.behind) if str(pin.behind) != "" else str(pin.service)] = true
	var elsewhere := _elsewhere(place, key, beds, waters)
	if first:
		for k in waters.size():
			if not wet.has(k) and not elsewhere.wet.has(k):
				out.append(_fish_pin(save, place, waters, k, true, _shore(key, out, k)))
		# A White Roundie on the shore, in winter (issue #161).
		if Roundies.here(save, place):
			out.append(_pin("roundie", TranslationServer.translate("A White Roundie is on the shore!"), "", HudIcons.icon("roundie"), _shore(key, out, waters.size())))
	if main:
		var sells: bool = square and (seen.has("market") or elsewhere.services.has("market"))
		for id in services:
			if sells and TownShops.on_square(id):
				continue   # no building for it here: the market square sells it
			if id == "market" and not square:
				continue
			if TownShops.on_square(id) and not stand.is_empty() and not seen.has(id) and not elsewhere.services.has(id):
				# No building and no square: a stand of its own, where the market is.
				out.append(_service_pin(services[id], {"id": "stand-" + id, "at": stand.at, "tall": 0}))
				stand = {}
				continue
			if not seen.has(id) and not elsewhere.services.has(id) and not (id == "inn" and not beds.is_empty()):
				var pin := _service_pin(services[id], _street(key, out, id))
				if id == "inn":
					_bed(pin, place, "")
				out.append(pin)
		# Each inn the lore names but doesn't draw.
		if services.has("inn"):
			for t in beds:
				if not elsewhere.tiers.has(str(t.id)) and not out.any(func(p): return str(p.tier) == str(t.id)):
					var pin := _service_pin(services["inn"], _street(key, out, "inn-" + str(t.id)))
					_bed(pin, place, str(t.id))
					out.append(pin)
		if Levels.has_levels(place) and not seen.has("levels") and not elsewhere.services.has("levels"):
			out.append(_pin("levels", TranslationServer.translate("Elevator"), "", HudIcons.icon("deck"), _street(key, out, "levels")))
	out = TownMarkets.join(place, out)
	TownMarkets.name_after(stand, out)
	if first:
		_roads(place, key, out)
	_glows(save, place, out)
	_spread(key, out)
	return out


## Whether `service` is behind this pin: its own, or one of the shops that share it.
static func offers(pin: Dictionary, service: String) -> bool:
	return str(pin.service) == service or (pin.shops as Array).has(service)


## The pins of every view of a place he can get to.
static func everywhere(save: Dictionary, place: String) -> Array:
	var out := []
	for view in CityViews.all(place):
		out.append_array(pins(save, place, view))
	return out


## What a view is called, on the way back to it.
static func view_name(place: String, view: String) -> String:
	match str(CityViews.of(view).get("side", "")):
		"":
			return TranslationServer.translate(str(Travel.place(place).get("name", place)))
		"outside":
			return TranslationServer.translate("Outside")
		"embassy":
			return TranslationServer.translate("Forway embassy")
	return TranslationServer.translate("Inside")


## What a spot opens, as data/city_points.json has it: "" for nothing.
static func _opens(p: Dictionary) -> String:
	var ours := CityViews.points_data()
	return str(ours.get("landmarks", {}).get(str(p.id), ours.get("kinds", {}).get(str(p.kind), "")))


## What has a spot in the place's other views, so it isn't put on a street of
## this one: {"services", "tiers" (its inns), "wet" (its waters)}, each a set.
static func _elsewhere(place: String, view: String, beds: Array, waters: Array) -> Dictionary:
	var out := {"services": {}, "tiers": {}, "wet": {}}
	for other in CityViews.all(place):
		if other == view:
			continue
		for p in CityViews.of(other).get("points", []):
			if CityViews.keeps_out(p) != "":
				continue
			var tier := _tier_of(place, beds, str(p.get("name", "")))
			var opens := _opens(p)
			if tier != "":
				out.tiers[tier] = true
			elif opens.get_slice(":", 0) == "fish":
				var kind := opens.get_slice(":", 1) if opens.contains(":") else ""
				for k in waters.size():
					if kind == "" or k == _water(waters, kind):
						out.wet[k] = true
			elif opens != "":
				out.services[opens] = true
	return out


## A door's pin, at the spot `p`. `there` is the service of that spot, when it
## has one: the embassy's door closes when the embassy does. One he doesn't go
## through is grey and says why.
static func _door_pin(d: Dictionary, p: Dictionary, place: String, trail: Array, there: Dictionary) -> Dictionary:
	var to := str(d.get("to", ""))
	var back := to == "back" or trail.has(to)
	var pin := _pin("way_back" if back else "door", "", "", HudIcons.icon("door_out" if back else "door"), p)
	pin.service = "door"
	pin.to = to
	pin.arrive = str(d.get("arrive", ""))
	if not there.is_empty():
		pin.behind = str(there.id)
		pin.icon = HudIcons.icon(str(there.id))
		pin.shut = str(there.shut)
		pin.line = TranslationServer.translate(str(CityViews.points_data().services.get(str(there.id), {}).get("line", pin.line)))
	var why := CityViews.keeps_out(d)
	if why != "" or to == "":
		pin.shut = why if why != "" else TranslationServer.translate(str(CityViews.points_data().access.closed))
	var leads: String = TranslationServer.translate("Outside") if to == "back" or to == "" else view_name(place, to)
	if pin.title == "":
		# What the other side is called (High-Gandew's gate), else what it leads to.
		for other in CityViews.of(to).get("doors", []):
			if str(other.id) == pin.arrive:
				var spots: Array = CityViews.of(to).get("points", []).filter(func(o): return str(o.id) == str(other.get("point", "")))
				var name := str(other.get("name", spots[0].get("name", "") if not spots.is_empty() else ""))
				pin.title = TranslationServer.translate(name) if name != "" else ""
	if pin.title == "":
		pin.title = leads
	elif there.is_empty() and pin.shut == "" and pin.title != leads:
		pin.sub = leads
	return pin


## Somewhere he sees and doesn't go: grey, and its card says why.
static func _closed_pin(title: String, why: String, p: Dictionary) -> Dictionary:
	var pin := _pin("closed", title, "", HudIcons.icon("door"), p)
	pin.shut = why
	pin.go = TranslationServer.translate(str(CityViews.points_data().services.door.go))
	return pin


## What he can do on each floor of a building cut open (city_points.json
## 'floors'), each at its own spot there. A floor he isn't let onto says so.
static func _floor_pins(save: Dictionary, place: String, view: String, services: Dictionary) -> Array:
	var out := []
	var ours: Dictionary = CityViews.points_data().get("floors", {}).get(str(CityViews.of(view).get("side", "")), {})
	for f in CityViews.of(view).get("floors", []):
		var floor_name: String = TranslationServer.translate(str(f.name)) if str(f.get("name", "")) != "" else TranslationServer.translate("Floor %d") % int(f.n)
		var wide := float(f.x[1]) - float(f.x[0])
		var why := CityViews.keeps_out(f)
		if why != "":
			out.append(_closed_pin(floor_name, why, {"id": str(f.id), "at": [float(f.x[0]) + wide / 2.0, f.y]}))
			continue
		var list: Dictionary = ours.get(str(int(f.n)), {})
		var taken := [float(f.x[0]), float(f.x[1])]   # where there's a wall or a desk
		var desks := {}
		for p in CityViews.of(view).get("points", []):
			if list.values().has(str(p.id)) and CityViews.keeps_out(p) == "":
				desks[str(p.id)] = p
				taken.append(float(p.at[0]))
		for what in list:
			var service := str(what).get_slice(":", 0)
			if not services.has(service):
				continue
			var spot: Dictionary = desks.get(str(list[what]), {})
			var at: Array = spot.get("at", [])
			if at.is_empty():
				at = [_roomiest(taken), f.y]
				taken.append(at[0])
			var pin := _service_pin(services[service], {"id": "%s-%s" % [f.id, str(what).replace(":", "-")], "at": at, "tall": spot.get("tall", 0)})
			pin.sub = TranslationServer.translate(str(spot.name)) if str(spot.get("name", "")) != "" else floor_name
			if service == "embassy":
				pin.part = str(what).get_slice(":", 1)
				pin.title = EmbassyDesk.title(pin.part)
				pin.line = EmbassyDesk.about(pin.part)
				pin.icon = EmbassyDesk.icon(pin.part)
				pin.mark = EmbassyDesk.mark(save, place, pin.part)
				if pin.shut == "" and not EmbassyDesk.open_desks(save).has(pin.part):
					pin.shut = TranslationServer.translate("Your badge is flagged.")
			out.append(pin)
	return out


## The middle of the widest gap between the spots taken on a floor.
static func _roomiest(taken: Array) -> float:
	var all := taken.duplicate()
	all.sort()
	var best := 0
	for i in all.size() - 1:
		if all[i + 1] - all[i] > all[best + 1] - all[best]:
			best = i
	return (all[best] + all[best + 1]) / 2.0


static func _roads(place: String, view: String, out: Array) -> void:
	for e in _ways_out(place, view, CityViews.of(view).get("exits", []), out):
		var names := (e.leads as Array).map(func(id): return TranslationServer.translate(str(Travel.place(str(id)).get("name", id))))
		var pin := _pin("road", ", ".join(names), "", null, e)
		pin.label = str(names[0]) + (" +%d" % (names.size() - 1) if names.size() > 1 else "")
		pin.wide = ceilf(ThemeDB.fallback_font.get_string_size(pin.label, HORIZONTAL_ALIGNMENT_LEFT, -1, 7).x) + 8.0
		pin.line = TranslationServer.translate("The way out of town. It opens the world map.")
		pin.go = TranslationServer.translate("Travel")
		pin.leads = e.leads
		if str(e.get("kind", "")) == "boat":
			pin.stand = _pier(view, out, pin.spot)
		pin.placed = not e.get("street", false)
		out.append(pin)


## The town's roads out, each with where the game's own roads go from there. A
## road to a place the game left out (Fork Point) goes to what's past it. A
## place the lore draws no road to (Aldemeri) is on the one he takes to get
## there; the others no road of the picture leads to (Sanbi's sea lanes, before
## its redraw) share one way out on the shore, or on a street.
static func _ways_out(place: String, view: String, exits: Array, pins_so_far: Array) -> Array:
	var rest := []
	for r in Travel.routes():
		for ends in [[r.from, r.to], [r.to, r.from]]:
			if str(ends[0]) == place and not rest.has(str(ends[1])):
				rest.append(str(ends[1]))
	var out := []
	var past := []
	for e in exits:
		var leads := (e.leads as Array).filter(func(id): return not Travel.place(str(id)).is_empty())
		if not leads.is_empty():
			out.append(e.merged({"leads": leads}, true))
			rest = rest.filter(func(id): return not leads.has(id))
		elif not (e.leads as Array).is_empty():
			past.append(e)
	for to in rest.duplicate():
		var shared := _same_way(place, str(to), out)
		if shared >= 0:
			out[shared].leads.append(to)
			rest.erase(to)
	if rest.is_empty():
		return out
	if not past.is_empty():
		out.append(past[0].merged({"leads": rest}, true))
		return out
	var by_sea := rest.any(func(id): return Travel.is_water(place, id))
	var spot := _shore(view, pins_so_far, 90) if by_sea else _street(view, pins_so_far, "road")
	out.append(spot.merged({"id": "way-out", "leads": rest}, true))
	return out


## Which of the ways out the road to `to` starts on: the one whose own road it
## follows the longest, or -1 when it follows none of them.
static func _same_way(place: String, to: String, ways: Array) -> int:
	var road := _road_to(place, to)
	var best := -1
	var longest := 1   # the town itself is on every road out of it
	for i in ways.size():
		for id in ways[i].leads:
			var other := _road_to(place, str(id))
			var k := 0
			while k < mini(road.size(), other.size()) and str(road[k]) == str(other[k]):
				k += 1
			if k > longest:
				longest = k
				best = i
	return best


## The road between two neighbours as points of the world map, from `place` on.
static func _road_to(place: String, to: String) -> Array:
	for r in Travel.routes():
		if str(r.from) == place and str(r.to) == to:
			return r.path
		if str(r.to) == place and str(r.from) == to:
			var back: Array = r.path.duplicate()
			back.reverse()
			return back
	return []


## Where Sinoi waits for a boat out of town: the dock nearest to where it
## leaves the picture, or the nearest land, never on the water.
static func _pier(place: String, pins_so_far: Array, leaves: Vector2) -> Vector2:
	var docks := pins_so_far.filter(func(p): return str(p.service) == "fish").map(func(p): return p.spot)
	if docks.is_empty():
		var cell := CityViews.near(place, leaves)
		return CityViews.spot(cell) if cell.x >= 0 else leaves
	docks.sort_custom(func(a, b): return a.distance_to(leaves) < b.distance_to(leaves))
	return docks[0]


static func _pin(service: String, title: String, sub: String, icon: Texture2D, p: Dictionary) -> Dictionary:
	var words: Dictionary = CityViews.points_data().get("services", {}).get(service, {})
	var name := str(p.get("name", ""))
	return {
		"id": str(p.id), "service": service,
		"title": TranslationServer.translate(name) if name != "" else title,
		"sub": sub if name == "" or TranslationServer.translate(name).to_lower() == title.to_lower() else title,
		"line": TranslationServer.translate(str(words.get("line", ""))) if words.has("line") else "",
		"go": TranslationServer.translate(str(words.get("go", ""))) if words.has("go") else "",
		"icon": icon, "spot": CityViews.vec(p.at), "stand": CityViews.vec(p.at), "tall": float(p.get("tall", 0)), "at": Vector2.ZERO,
		"shut": "", "done": false, "glow": false, "badge": false,
		"fish": -1, "level": "", "tier": "", "leads": [], "shops": [], "label": "", "wide": PIN, "to": "", "arrive": "", "behind": "", "part": "", "mark": {}, "placed": not p.get("street", false),
	}


static func _service_pin(s: Dictionary, p: Dictionary) -> Dictionary:
	var pin := _pin(str(s.id), str(s.name), "", s.get("icon", HudIcons.icon(str(s.id))), p)
	pin.shut = str(s.shut)
	pin.done = bool(s.done)
	return pin


## A bed's pin: its inn's own name and tier, or sleeping outside in a town
## without an inn.
static func _bed(pin: Dictionary, place: String, tier: String) -> void:
	pin.tier = tier
	if tier != "":
		pin.icon = HudIcons.icon("inn")
		var level := TranslationServer.translate(str(Inn.tier(tier).get("name", tier)))
		pin.sub = level if pin.title != level else ""
	elif Inn.tiers_at(place).is_empty():
		pin.title = TranslationServer.translate("Sleep outside")
		pin.sub = ""
		pin.icon = HudIcons.icon("rough")
		pin.line = TranslationServer.translate(str(CityViews.points_data().services.rough.line))


## Which of the town's inns a spot is, by its name in the lore ("" for none).
static func _tier_of(place: String, beds: Array, name: String) -> String:
	if name == "":
		return ""
	for t in beds:
		if Inn.lore_name(place, str(t.id)) == name:
			return str(t.id)
	return ""


## The water a dock is for: the one its line names, else the first.
static func _water(waters: Array, kind: String) -> int:
	for i in waters.size():
		if kind == "" or str(waters[i].kind) == kind:
			return i
	return -1


## A dock's pin. `one`: it's for that water alone, else he picks there.
static func _fish_pin(save: Dictionary, place: String, waters: Array, i: int, one: bool, p: Dictionary) -> Dictionary:
	var title: String = Travel.fishing_name(waters[i]) if one else TranslationServer.translate("Go fishing")
	var pin := _pin("fish", title, "", HudIcons.icon(str(waters[i].kind)), p)
	if not one:
		pin.sub = " · ".join(waters.map(func(w): return Travel.fishing_name(w)))
	pin.fish = i
	pin.level = str(waters[i].get("level", ""))
	if pin.level != "" and pin.level != Levels.current(save, place):
		pin.done = true   # the other half of Waterfall: the elevator first
		pin.sub = TranslationServer.translate("You're on the %s.") % Levels.name_of(place, Levels.current(save, place))
	return pin


## A made-up spot for a water without a dock: ground beside the water, near the
## middle of town; a town whose picture has none, by its first road out.
static func _shore(place: String, pins_so_far: Array, k: int) -> Dictionary:
	var middle := CityViews.size(place) / 2.0
	var by_water := func(cell: Vector2i) -> bool:
		return _free(place, pins_so_far, cell) and [Vector2i(3, 0), Vector2i(-3, 0), Vector2i(0, 3), Vector2i(0, -3)].any(func(d): return CityViews.ground(place, cell + d) == "w")
	var cell := CityViews.near(place, middle, by_water)
	if cell.x < 0:
		var exits: Array = CityViews.of(place).get("exits", [])
		cell = CityViews.near(place, CityViews.vec(exits[0].at) if not exits.is_empty() else middle, func(c): return _free(place, pins_so_far, c))
	return {"id": "shore-%d" % k, "at": _at(cell, middle), "tall": 0, "street": true}


## A made-up spot on a street, near the market (or the middle of town).
static func _street(place: String, pins_so_far: Array, id: String) -> Dictionary:
	var by := CityViews.size(place) / 2.0
	for p in CityViews.of(place).get("points", []):
		if _opens(p) in ["market", "barter"]:
			by = CityViews.vec(p.at)
	var cell := CityViews.near(place, by, func(c): return _free(place, pins_so_far, c))
	return {"id": "street-" + id, "at": _at(cell, by), "tall": 0, "street": true}


static func _at(cell: Vector2i, otherwise: Vector2) -> Array:
	var at := CityViews.spot(cell) if cell.x >= 0 else otherwise
	return [at.x, at.y]


## A cell with room for a pin of its own.
static func _free(place: String, pins_so_far: Array, cell: Vector2i) -> bool:
	var at := CityViews.spot(cell)
	if not Rect2(Vector2.ZERO, CityViews.size(place)).grow(-EDGE * 2.0).has_point(at):
		return false
	if not CityViews.on_way(place, at):
		return false
	at = _above(at, 0.0)
	for p in pins_so_far:
		var d := (_above(p.spot, p.tall) - at).abs()
		if d.x < APART and d.y < APART:
			return false
	return true


## A pin's middle: over the roof of what stands on its spot.
static func _above(spot: Vector2, tall: float) -> Vector2:
	return spot - Vector2(0, clampf(tall, STANDS, 26.0) + PIN / 2.0 - 2.0)


static func _glows(save: Dictionary, place: String, list: Array) -> void:
	var fish := FirstCatch.flash(save)
	var market := FirstCatch.market_glows(save, place)   # the first sale is at the fishmonger's
	var home := IntroQuests.glows(save, "home", place)
	var badge := Market.hash_badge(save, place)
	# Where he has no building, the market square stands for him, if there's one.
	var stall := "fishmonger"
	if TownMarkets.has_square(place) and not CityViews.all(place).any(func(id): return CityViews.of(id).get("points", []).any(func(p): return _opens(p) == "fishmonger")):
		stall = "market"
	for pin in list:
		match stall if offers(pin, stall) else str(pin.service):
			"fish":
				pin.glow = fish
			stall:
				pin.line = TownShops.call_line(place, int(save.get("play", {}).get("day", 1))) if stall == "fishmonger" else pin.get("line", "")   # he calls out from his door
				pin.glow = market
				pin.badge = badge
			"door":
				# What waits in there shows on the door too.
				var market_in: bool = CityViews.of(str(pin.to)).get("points", []).any(func(p): return _opens(p) == stall and CityViews.keeps_out(p) == "")
				pin.glow = market and market_in
				pin.badge = badge and market_in
			"home":
				pin.glow = home


## Places every pin over its spot and moves apart the ones that would touch.
static func _spread(place: String, list: Array) -> void:
	var all := Rect2(Vector2.ZERO, CityViews.size(place)).grow(-EDGE)
	for pin in list:
		pin.at = _keep(all, pin, pin.spot if str(pin.service) == "road" else _above(pin.spot, pin.tall))
	for turn in 40:
		var moved := false
		for i in list.size():
			for j in range(i + 1, list.size()):
				var d: Vector2 = list[j].at - list[i].at
				var room := (float(list[i].wide) + float(list[j].wide)) / 2.0 + APART - PIN
				var gap := Vector2(room, APART) - d.abs()
				if gap.x <= 0.0 or gap.y <= 0.0:
					continue
				moved = true
				# Along the shorter way out, half each.
				var step := Vector2(gap.x / 2.0 * (1.0 if d.x >= 0.0 else -1.0), 0.0) if gap.x < gap.y else Vector2(0.0, gap.y / 2.0 * (1.0 if d.y >= 0.0 else -1.0))
				list[i].at = _keep(all, list[i], list[i].at - step)
				list[j].at = _keep(all, list[j], list[j].at + step)
		if not moved:
			break
	for pin in list:
		pin.at = (pin.at as Vector2).round()


static func _keep(all: Rect2, pin: Dictionary, at: Vector2) -> Vector2:
	var side := Vector2((float(pin.wide) - PIN) / 2.0, 0.0)
	return at.clamp(all.position + side, all.end - side)
