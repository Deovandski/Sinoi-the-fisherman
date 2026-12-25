class_name CityPoints
extends RefCounted
## The pins on a town's picture: every spot he can go to there, from the lore's
## spots (CityViews), what the town offers today (TownServices), its waters and
## its roads out.
##
##   CityPoints.pins(save, "Sanbi")
##   # [{"id": "sanbi-old-wharf", "service": "fish", "title": "Old Wharf",
##   #   "sub": "Ocean", "line": …, "go": "Go fishing", "icon": Texture2D,
##   #   "spot": where he stands, "at": the pin's middle, "shut": "", "done": false,
##   #   "fish": 1, "level": "", "tier": "", "leads": [], "placed": true}, …]
##
## A service with no spot of its own is put on a street by itself, near the
## market ('placed' is false then), so nothing he can do in a town is ever
## missing from its picture.

const APART := 23.0    # no two pins closer than this, each way: a finger's room
const PIN := 19.0
const STANDS := 14.0   # a pin leaves this much over its spot, for Sinoi to stand there
const EDGE := 14.0     # how near the picture's edge a pin's middle may be


static func pins(save: Dictionary, place: String) -> Array:
	var out := []
	var view := CityViews.of(place)
	if view.is_empty():
		return out
	var services := {}
	for s in TownServices.at(save, place):
		services[str(s.id)] = s
	var beds := Inn.tiers_at(place)
	var waters := Travel.fishing(place)
	var wet := {}   # the waters that have a pin
	var eats := Food.has_restaurant(place)
	for p in view.get("points", []):
		var opens := str(CityViews.points_data().get("landmarks", {}).get(str(p.id), CityViews.points_data().get("kinds", {}).get(str(p.kind), "")))
		var tier := _tier_of(place, beds, str(p.get("name", "")))
		if tier != "":
			opens = "inn"
		var service := opens.get_slice(":", 0)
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
			"eat", "styles":
				# In the market's menu too, where there's a market.
				if eats if service == "eat" else Styles.has_shop(place):
					var name := TranslationServer.translate("Restaurant") if service == "eat" else TranslationServer.translate("Tailor shop")
					out.append(_service_pin({"id": service, "name": name, "shut": "", "done": false}, p))
			"inn":
				if services.has("inn") and (tier != "" or beds.is_empty()):
					var pin := _service_pin(services["inn"], p)
					_bed(pin, place, tier)
					out.append(pin)
			_:
				if services.has(service):
					out.append(_service_pin(services[service], p))
	# What has no spot of its own.
	var seen := {}
	for pin in out:
		seen[str(pin.service)] = true
	for k in waters.size():
		if not wet.has(k):
			out.append(_fish_pin(save, place, waters, k, true, _shore(place, out, k)))
	# A White Roundie on the shore, in winter (issue #161).
	if Roundies.here(save, place):
		out.append(_pin("roundie", TranslationServer.translate("A White Roundie is on the shore!"), "", HudIcons.icon("roundie"), _shore(place, out, waters.size())))
	for id in services:
		if not seen.has(id) and not (id == "inn" and not beds.is_empty()):
			var pin := _service_pin(services[id], _street(place, out, id))
			if id == "inn":
				_bed(pin, place, "")
			out.append(pin)
	# Each inn the lore names but doesn't draw.
	if services.has("inn"):
		for t in beds:
			if not out.any(func(p): return str(p.tier) == str(t.id)):
				var pin := _service_pin(services["inn"], _street(place, out, "inn-" + str(t.id)))
				_bed(pin, place, str(t.id))
				out.append(pin)
	if Levels.has_levels(place) and not seen.has("levels"):
		out.append(_pin("levels", TranslationServer.translate("Elevator"), "", HudIcons.icon("deck"), _street(place, out, "levels")))
	for e in _ways_out(place, view.get("exits", []), out):
		var names := (e.leads as Array).map(func(id): return TranslationServer.translate(str(Travel.place(str(id)).get("name", id))))
		var pin := _pin("road", ", ".join(names), "", null, e)
		pin.label = str(names[0]) + (" +%d" % (names.size() - 1) if names.size() > 1 else "")
		pin.wide = ceilf(ThemeDB.fallback_font.get_string_size(pin.label, HORIZONTAL_ALIGNMENT_LEFT, -1, 7).x) + 8.0
		pin.line = TranslationServer.translate("The way out of town. It opens the world map.")
		pin.go = TranslationServer.translate("Travel")
		pin.leads = e.leads
		if str(e.get("kind", "")) == "boat":
			pin.stand = _pier(place, out, pin.spot)
		pin.placed = not e.get("street", false)
		out.append(pin)
	_glows(save, place, out)
	_spread(place, out)
	return out


## The town's roads out, each with where the game's own roads go from there. A
## road to a place the game left out (Fork Point) goes to what's past it; the
## places no road of the picture leads to (Sanbi's sea lanes) share one way out
## on the shore, or on a street.
static func _ways_out(place: String, exits: Array, pins_so_far: Array) -> Array:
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
	if rest.is_empty():
		return out
	if not past.is_empty():
		out.append(past[0].merged({"leads": rest}, true))
		return out
	var by_sea := rest.any(func(id): return Travel.is_water(place, id))
	var spot := _shore(place, pins_so_far, 90) if by_sea else _street(place, pins_so_far, "road")
	out.append(spot.merged({"id": "way-out", "leads": rest}, true))
	return out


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
		"fish": -1, "level": "", "tier": "", "leads": [], "label": "", "wide": PIN, "placed": not p.get("street", false),
	}


static func _service_pin(s: Dictionary, p: Dictionary) -> Dictionary:
	var pin := _pin(str(s.id), str(s.name), "", HudIcons.icon(str(s.id)), p)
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
	for pin in pins_so_far:
		if str(pin.service) in ["market", "barter"]:
			by = pin.spot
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
	var market := FirstCatch.market_glows(save, place)
	var home := IntroQuests.glows(save, "home", place)
	var badge := Market.hash_badge(save, place)
	for pin in list:
		match str(pin.service):
			"fish":
				pin.glow = fish
			"market":
				pin.glow = market
				pin.badge = badge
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
