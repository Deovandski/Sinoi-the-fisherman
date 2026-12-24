class_name InnScreen
extends Control
## Where Sinoi sleeps tonight (issue #126). At home in Sanbi he just sleeps
## (free, full energy): InnScreen.go_to_bed() does that without this screen.
## Anywhere else this screen lists the inns, from the pearl inn to the
## sapphire inn (data/inns.json): price, the energy he wakes with, and the
## buff for his next trips, plus sleeping outside for free. By day it also
## offers resting until dusk (paid, his energy back; issue #482, moved here
## from the map's When row), so at home by day it opens too. The room is the
## picture and the choices are tabs (ShopFrame, white paper chapter 16): the
## beds, the rest and the tavern.
##
##   InnScreen.go_to_bed(self)   # from the map, the market, a trip's end

const SCENE := "res://scenes/inn.tscn"

## The inn he walked into in the town's picture (CityView): its room shows and
## the selection starts on it, once.
static var first := ""
var _wanted := ""

var _save: Dictionary
var _frame: ShopFrame
var _room: RoomArt


## Home by night: sleep now. By day, or elsewhere: open this screen.
static func go_to_bed(from: Node) -> void:
	var save: Dictionary = from.get_node("/root/SaveManager").data
	if Inn.at_home(save) and TimeKeeper.is_night(save):
		_sleep(from, save, Inn.HOME)
	else:
		from.get_tree().change_scene_to_file(SCENE)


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
	theme = UiTheme.build()
	_save = get_node("/root/SaveManager").data
	_wanted = first
	first = ""
	# The inn's music: the inn and road screen's tags (issues #182, #498, music.json).
	Sound.music_for("inn", TimeKeeper.is_night(_save))
	_frame = ShopFrame.new(tr("Sleep"), tr("< Map"), func(): get_tree().change_scene_to_file("res://scenes/play_map.tscn"), Color("f3e3b3"), Color("1a1426"))
	_frame.fill = _fill
	add_child(_frame)
	_room = RoomArt.new(_first_bed())
	_frame.picture(_room)
	_build()


## The bed the picture shows first: home, or the first one he can pay for.
func _first_bed() -> String:
	if Inn.options(_save).has(_wanted):
		return _wanted
	for id in Inn.options(_save):
		if id == Inn.HOME or (id != Inn.ROUGH and Inn.can_afford(_save, str(id))):
			return str(id)
	return Inn.ROUGH


func pad_first() -> Control:
	return _frame.first()


func _build() -> void:
	var place := str(_save.get("location", ""))
	_frame.clear_side()
	_frame.say(tr("A bed for the night in %s. Energy now: %d%%.") % [tr(place), Battery.percent(Battery.fraction_of(_save))])
	var buff := Inn.buff_name(_save)
	if buff != "":
		# As a chip, like the map's (issue #305): tap or hold for the sentence.
		var row := NoticeChips.new(HudIcons.icon("face"))
		row.chip(HudIcons.icon("buff"), {"tone": "gold"}, {"title": tr(buff), "text": tr("%s lasts until he sleeps again.") % tr(buff)})
		_frame.side.add_child(row)
	var list := [{"id": "beds", "icon": HudIcons.icon("inn"), "text": tr("Bed")}]
	if not TimeKeeper.is_night(_save):
		list.append({"id": "rest", "icon": HudIcons.icon("day"), "text": tr("Rest until dusk"), "color": Color("ffd166")})
	# The tavern's games (#744), wherever there's an inn to pay for.
	if Tavern.here(_save):
		list.append({"id": "tavern", "icon": TavernScreen.mark(), "text": tr("Tavern"), "color": Color("e4a672")})
	_frame.show_tabs(list)


func _fill(id: String, body: VBoxContainer) -> void:
	match id:
		"rest":
			_rest(body)
		"tavern":
			_tavern(body)
		_:
			_beds(body)


func _beds(body: VBoxContainer) -> void:
	var full := Skills.max_energy(_save)
	var now := int(_save.play.get("energy", 0))
	var here := Inn.options(_save)
	for id in here:
		if body.get_child_count() > 0:
			body.add_child(ShopFrame.rule())
		if id == Inn.HOME:
			body.add_child(ShopFrame.heading(HudIcons.icon("home"), tr("Home in %s") % tr(Inn.home())))
			body.add_child(UiParts.paragraph(tr("Back home in %s, Sinoi sleeps for free and wakes with full energy.") % tr(Inn.home()), 7, Color("c0cbdc")))
			body.add_child(_bed_button(UiParts.button(tr("Sleep at home (free)"), _go.bind(Inn.HOME)), Inn.HOME, true))
		elif id == Inn.ROUGH:
			body.add_child(ShopFrame.heading(HudIcons.icon("rough"), tr("Sleep outside")))
			body.add_child(UiParts.paragraph(tr("Free, cold and hungry. Wake with %d%% energy.") % Battery.share(Inn.wake_energy(Inn.ROUGH, full, now), _save), 7, Color("c0cbdc")))
			body.add_child(_bed_button(UiParts.button(tr("Sleep outside"), _go.bind(Inn.ROUGH)), Inn.ROUGH, false))
		else:
			_inn(body, Inn.tier(str(id)), full, now)
	if not here.has(Inn.HOME):
		body.add_child(ShopFrame.rule())
		body.add_child(UiParts.paragraph(tr("Back home in %s, Sinoi sleeps for free and wakes with full energy.") % tr(Inn.home()), 7, Color("8b9bb4")))


func _go(id: String) -> void:
	_sleep(self, _save, id)


## A bed's button: pressing it sleeps there, and pointing at it or landing on
## it with a controller shows the room.
func _bed_button(b: Button, id: String, start: bool) -> Button:
	b.set_meta("bed", id)
	if start:
		b.set_meta("pad_start", true)   # a controller starts on the first bed he can have
	b.focus_entered.connect(func(): _room.show_room(id))
	b.mouse_entered.connect(func(): _room.show_room(id))
	return b


func _inn(body: VBoxContainer, t: Dictionary, full: int, now: int) -> void:
	var id := str(t.id)
	var place := str(_save.get("location", ""))
	# Its level at the end of the line when it has a name of its own (issue #360).
	var level := tr(str(t.get("name", id))) if Inn.lore_name(place, id) != "" else ""
	body.add_child(ShopFrame.heading(Money.icon(id), tr(Inn.name_at(place, id)), level, Color("9fc3d6")))
	body.add_child(UiParts.paragraph(tr(str(t.get("about", ""))), 7, Color("c0cbdc")))
	body.add_child(UiParts.paragraph(tr("Wake with %d%% energy.") % Battery.share(Inn.wake_energy(id, full, now), _save), 7, Color("63c74d")))
	var b: Dictionary = t.get("buff", {})
	if not b.is_empty():
		var what := Inn.describe_buff(b)
		body.add_child(UiParts.paragraph(tr(str(b.get("name", ""))) + (": " + what if what != "" else ""), 7, Color("e08fc0")))
	var stay := Money.button(tr("Stay: %s"), [Inn.price(id, place)], _go.bind(id), 8)
	stay.disabled = not Inn.can_afford(_save, id)
	body.add_child(_bed_button(stay, id, _wanted == id or not Inn.can_afford(_save, _wanted) or _wanted == ""))


## By day (issue #482): rest until dusk, paid, and wake with full energy
## (TimeKeeper.rest_until_dusk). The day goes on; no new morning.
func _rest(body: VBoxContainer) -> void:
	var full := maxi(Skills.max_energy(_save), int(_save.play.get("energy", 0)))
	body.add_child(ShopFrame.heading(HudIcons.icon("day"), tr("Rest until dusk")))
	body.add_child(UiParts.paragraph(tr("A nap through the day: wake at Monnalow with %d%% energy, and fish tonight.") % Battery.share(full, _save), 7, Color("c0cbdc")))
	var rest := Money.button(tr("Rest until dusk: %s"), [TimeKeeper.rest_price()], _nap, 8)
	rest.disabled = int(_save.get("pearls", 0)) < TimeKeeper.rest_price()
	body.add_child(rest)


func _nap() -> void:
	if TimeKeeper.rest_until_dusk(_save) != "":
		return
	get_node("/root/SaveManager").save_local()
	Sound.play("coins")
	Market.after_trip = false
	get_tree().change_scene_to_file("res://scenes/play_map.tscn")


## The tavern (#744): its games, played for a small prize, once a night.
func _tavern(body: VBoxContainer) -> void:
	body.add_child(ShopFrame.heading(TavernScreen.mark(), tr("Tavern")))
	body.add_child(UiParts.paragraph(tr("Tavern games, played for a small prize. Each one once a night."), 7, Color("c0cbdc")))
	body.add_child(UiParts.button(tr("Go to the tavern"), func(): get_tree().change_scene_to_file(TavernScreen.SCENE)))
