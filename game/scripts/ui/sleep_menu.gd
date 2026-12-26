class_name SleepMenu
extends WheelMenu
## Where Sinoi sleeps tonight (issue #126), as wheels (WheelMenu): the bed, by
## day resting until dusk (paid, his energy back; issue #482), and the tavern.
## The bed is a wheel of its own (Deovandski, 2026-12-26: "have a sub-radio
## menu on the bed option … with the options of the beds and to go back. And
## when the user switches the options, the center preview shows a different
## Thumbnail"): the inns, from the pearl inn to the sapphire inn
## (data/inns.json), and sleeping outside for free, or his bed at home, each
## with its price; the middle shows the room and the sign says what it gives.
## At home, Home's Bed opens that wheel, with the rest until dusk on it.
##
##   SleepMenu.go_to_bed(self)              # from the map, the market, a trip's end
##   SleepMenu.open(self, SleepMenu.BEDS)   # straight to the beds

const BEDS := "beds"
const BED := "bed"
const REST := "rest"
const TAVERN := "tavern"
const UP := "up"
const MAP := "res://scenes/play_map.tscn"

## The inn he walked into in the town's picture (CityView): its room shows and
## the selection starts on it, once.
static var first := ""
## Set before going to the map: it opens this menu there, on the slice named
## (a trip's end, the market, back from the tavern).
static var reopen := ""

var _at_first := ""   # the level it opened on


## Home by night: sleep now. By day, or elsewhere: this menu, over his town.
static func go_to_bed(from: Node) -> void:
	var save: Dictionary = from.get_node("/root/SaveManager").data
	if Inn.at_home(save) and TimeKeeper.is_night(save):
		_sleep(from, save, Inn.HOME)
		return
	var screen := from.get_tree().current_scene
	if from is WheelMenu:
		open(from, BEDS if Inn.at_home(save) else "")
	elif screen != null and screen.has_method("open_sleep"):
		screen.open_sleep()
	else:
		Market.after_trip = false
		reopen = BED
		from.get_tree().change_scene_to_file(MAP)


static func open(from: Node, at_level := "", pin := Callable(), start := "") -> SleepMenu:
	var menu := SleepMenu.new()
	menu.place = str(from.get_node("/root/SaveManager").data.get("location", ""))
	menu.hub = 44.0
	menu.sign_lines = 5
	menu.level = at_level
	menu._starts[at_level] = start
	return put(menu, from, pin) as SleepMenu


static func _sleep(from: Node, save: Dictionary, id: String) -> void:
	var place := str(save.get("location", ""))
	var day := int(save.get("play", {}).get("day", 1))
	var outcome := Inn.stay(save, id)
	if outcome == "poor" or outcome == "nowhere":
		return
	from.get_node("/root/SaveManager").save_local()
	Market.after_trip = false
	# He spits his Steen stick out, gets into bed and snores (issue #171).
	var to_bed := func(): Bedtime.start(from, id, Trip.scene_after_sleep(outcome), Inn.lore_name(place, id))
	# Word of a legend at the inn's table (#728), before he goes up: an inn
	# in town, not home or sleeping rough, and only after a quiet night.
	if id != Inn.HOME and id != Inn.ROUGH and outcome == "" \
			and RumourCard.from_town(from, save, place, day, "inn", TranslationServer.translate("A rumour at the inn"), to_bed):
		from.get_node("/root/SaveManager").save_local()
		Sound.play("ui_tap")
		return
	to_bed.call()


func _ready() -> void:
	_read_save()
	# At home, or with nothing but a bed to pick, straight to the beds.
	if level == "" and (Inn.at_home(_save) or options().size() == 1):
		level = BEDS
	_at_first = level
	_starts[BEDS] = _first_bed()
	first = ""
	super._ready()
	# The inn's music: the inn and road screen's tags (issues #182, #498, music.json).
	Sound.music_for("inn", TimeKeeper.is_night(_save))


func _first_level() -> String:
	return _at_first


func leave() -> void:
	Sound.music_for("world")   # the map's again
	super.leave()


## The bed the wheel starts on: the inn he walked into, home, or the first one
## he can pay for.
func _first_bed() -> String:
	var here := Inn.options(_save)
	if here.has(first) and Inn.can_afford(_save, first):
		return first
	for id in here:
		if id == Inn.HOME or (id != Inn.ROUGH and Inn.can_afford(_save, str(id))):
			return str(id)
	return Inn.ROUGH


func title() -> String:
	return tr("Sleep")


func options() -> Array:
	return _beds() if level == BEDS else _choices()


func _choices() -> Array:
	var out := [{"id": BED, "icon": HudIcons.icon("inn"), "name": tr("Bed"), "about": func() -> Dictionary: return Explainers.place("inn")}]
	if not TimeKeeper.is_night(_save):
		out.append(_rest())
	# The tavern's games (#744), wherever there's an inn to pay for.
	if Tavern.here(_save):
		out.append({"id": TAVERN, "icon": TavernScreen.mark(), "name": tr("Tavern"), "about": func() -> Dictionary: return {"title": tr("Tavern"), "text": tr("Tavern games, played for a small prize. Each one once a night.")}})
	return out


func _beds() -> Array:
	var out := []
	for id in Inn.options(_save):
		if id == Inn.HOME:
			out.append({"id": id, "icon": HudIcons.icon("home"), "name": tr("Home")})
		elif id == Inn.ROUGH:
			out.append({"id": id, "icon": HudIcons.icon("rough"), "name": tr("Sleep outside")})
		else:
			out.append({"id": id, "price": Inn.price(id, place), "name": tr(Inn.name_at(place, id)), "short": tr(str(Inn.tier(id).get("name", id))), "off": "" if Inn.can_afford(_save, id) else tr("Not enough balls.")})
	if Inn.at_home(_save) and not TimeKeeper.is_night(_save):
		out.append(_rest())
	out.append({"id": UP, "icon": HudIcons.icon("door_out"), "name": tr("Back")})
	for o in out:
		if o.id != UP and not o.has("about"):
			o.about = func() -> Dictionary: return {"title": o.name, "text": "\n".join(_facts(str(o.id)).map(func(f): return f[0]))}
	return out


## By day (issue #482): rest until dusk, paid, and wake with full energy
## (TimeKeeper.rest_until_dusk). The day goes on; no new morning.
func _rest() -> Dictionary:
	return {"id": REST, "price": TimeKeeper.rest_price(), "name": tr("Rest until dusk"),
		"off": "" if int(_save.get("pearls", 0)) >= TimeKeeper.rest_price() else tr("Not enough balls."),
		"about": func() -> Dictionary: return {"title": tr("Rest until dusk"), "text": _facts(REST)[0][0]}}


func middle(id: String) -> Control:
	match id:
		"", BED:
			return RoomArt.new(str(_starts[BEDS]))
		UP:
			return null
		TAVERN:
			return ThingsArt.new([TavernScreen.mark()] + Food.menu(place).map(func(d): return Food.icon(d)))
		REST:
			return ThingsArt.new([HudIcons.icon("day"), HudIcons.icon("night")])
	return RoomArt.new(id)


## What `id` gives: [[a line, its colour]].
func _facts(id: String) -> Array:
	var full := Skills.max_energy(_save)
	var now := int(_save.play.get("energy", 0))
	var plain := Color("c0cbdc")
	match id:
		Inn.HOME:
			return [[tr("Back home in %s, Sinoi sleeps for free and wakes with full energy.") % tr(Inn.home()), plain]]
		Inn.ROUGH:
			return [[tr("Free, cold and hungry. Wake with %d%% energy.") % Battery.share(Inn.wake_energy(Inn.ROUGH, full, now), _save), plain]]
		REST:
			return [[tr("A nap through the day: wake at Monnalow with %d%% energy, and fish tonight.") % Battery.share(maxi(full, now), _save), plain]]
		TAVERN:
			return [[tr("Tavern games, played for a small prize. Each one once a night."), plain]]
	var t := Inn.tier(id)
	if t.is_empty():
		return []
	var out := []
	if Inn.lore_name(place, id) != "":   # its level, when it has a name of its own (issue #360)
		out.append([tr(str(t.get("name", id))), Color("9fc3d6")])
	out.append([tr(str(t.get("about", ""))), plain])
	out.append([tr("Wake with %d%% energy.") % Battery.share(Inn.wake_energy(id, full, now), _save), Color("63c74d")])
	var b: Dictionary = t.get("buff", {})
	if not b.is_empty():
		var what := Inn.describe_buff(b)
		out.append([tr(str(b.get("name", ""))) + (": " + what if what != "" else ""), Color("e08fc0")])
	return out


func words(id: String) -> Array:
	var facts := _facts(id)
	if not facts.is_empty():
		if wheel.shortened(id):   # its slice says its level: here is its name
			facts[0] = [tr(Inn.name_at(place, id)), facts[0][1]]
		return facts.map(func(f): return UiParts.paragraph(f[0], 7, f[1]))
	var out := [UiParts.paragraph(tr("A bed for the night in %s. Energy now: %d%%.") % [tr(place), Battery.percent(Battery.fraction_of(_save))], 7, Color("c0cbdc"))]
	var buff := Inn.buff_name(_save)
	if buff != "":
		out.append(UiParts.paragraph(tr("%s lasts until he sleeps again.") % tr(buff), 7, Color("e08fc0")))
	return out


func take(id: String) -> void:
	match id:
		BED:
			enter(BEDS)
		UP:
			close()
		REST:
			_nap()
		TAVERN:
			get_tree().change_scene_to_file(TavernScreen.SCENE)
		_:
			_sleep(self, _save, id)


## A press lights a bed, and its room shows; a second one sleeps in it.
func _spin(grow: bool) -> void:
	super._spin(grow)
	wheel.look_first = level == BEDS


func _nap() -> void:
	if TimeKeeper.rest_until_dusk(_save) != "":
		return
	get_node("/root/SaveManager").save_local()
	Sound.play("coins")
	Market.after_trip = false
	get_tree().change_scene_to_file(MAP)
