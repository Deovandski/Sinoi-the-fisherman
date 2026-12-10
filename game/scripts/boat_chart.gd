class_name BoatChart
extends Control
## The boat chart (issue #432; Deovandski, 2026-12-10: "B that opens the boat
## chart"): at a city with ocean fishing, the Zone button in the map's pop-up
## opens this screen. The sea around the city with its zones (ZoneMap), then a
## card per zone: its Hash fish, The Deep, the fish that lean to it and how
## many days out it is; the picked one adds the World Lore's line about where
## it is. Tap a zone on the chart or its card to pick it; Set sail pays and
## goes (Trip.start: a zone farther out costs more pearls and days at sea,
## Deovandski: "both day and cost"). The pick is remembered (play.zones), so
## the pop-up's Go fishing goes there next time too. Back goes back to the map
## with Ocean picked.
##
##   BoatChart.open(self, "Triangle", night)

const SCENE := "res://scenes/boat_chart.tscn"
const MAP := "res://scenes/play_map.tscn"

static var place := ""
static var night := false
static var _back := false

var _save: Dictionary
var _zones: Array = []   # [{"water", "steps"}]
var _picked := 0
var _map: ZoneMap
var _list: VBoxContainer
var _note: VBoxContainer
var _go: Button


## Opens the chart for `p_place`, fishing by night or by day.
static func open(from: Node, p_place: String, p_night: bool) -> void:
	place = p_place
	night = p_night
	from.get_tree().change_scene_to_file(SCENE)


## The map asks, once, whether it's back from the chart (to pick Ocean again).
static func take_back() -> bool:
	var was := _back
	_back = false
	return was


func _ready() -> void:
	theme = UiTheme.build()
	_save = get_node("/root/SaveManager").data
	if place == "":
		place = str(_save.get("location", ""))
	_zones = Waters.zones(place)
	var water := Waters.picked_zone(_save, place)
	for i in _zones.size():
		if str(_zones[i].water) == water:
			_picked = i
	var bg := ColorRect.new()
	bg.color = Color("1a1c2c")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var top := HBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 2
	top.offset_right = -2
	top.offset_top = 2
	top.offset_bottom = 15
	top.add_theme_constant_override("separation", 4)
	add_child(top)
	top.add_child(UiParts.back_button(tr("< Map"), go_back))
	var title := UiParts.line(tr("Ocean off %s") % tr(str(Travel.place(place).get("name", place))), 9, Color("ffd166"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	top.add_child(Money.new(int(_save.get("pearls", 0)), 8, Color("ffd166")))

	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.offset_left = 4
	scroll.offset_right = -4
	scroll.offset_top = 18
	scroll.offset_bottom = -2
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 4)
	scroll.add_child(box)
	box.add_child(UiParts.paragraph(tr("Tap a zone. Each one fishes as its own water.")))
	var ids := _zones.map(func(z): return str(z.water))
	_map = ZoneMap.new(place, ids, _picked)
	_map.picked.connect(_pick)
	box.add_child(_map)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 3)
	box.add_child(_list)
	_note = VBoxContainer.new()
	box.add_child(_note)
	_go = Money.button(tr("Set sail: %s"), [Trip.fee_for(place, _fishing())], _sail, 9)
	box.add_child(_go)
	_fill()


## Back to the map, with Ocean picked in its pop-up.
func go_back() -> bool:
	_back = true
	SaveManager.save_local()
	get_tree().change_scene_to_file(MAP)
	return true


## The ocean spot, set to the picked zone.
func _fishing() -> Dictionary:
	var f := Waters.spot(place, "ocean").duplicate()
	if not _zones.is_empty():
		f["water"] = str(_zones[_picked].water)
	return f


func _pick(i: int) -> void:
	_picked = i
	_map.select(i)
	Waters.pick_zone(_save, place, str(_zones[i].water))
	for child in _note.get_children():
		child.queue_free()
	Money.relabel(_go, tr("Set sail: %s"), [Trip.fee_for(place, _fishing())])
	_fill()


func _fill() -> void:
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	for i in _zones.size():
		_list.add_child(_card(i))


## A zone's card: its name, its chips, and for the picked one the lore's line
## about where it is. Tap it to pick it.
func _card(i: int) -> Control:
	var id := str(_zones[i].water)
	var on := i == _picked
	var card := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("262b44") if on else Color("1f2236")
	style.border_color = Color("ffd166") if on else Color("3a4466")
	style.set_border_width_all(1)
	style.set_content_margin_all(3)
	card.add_theme_stylebox_override("panel", style)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 2)
	card.add_child(inner)
	inner.add_child(UiParts.line(tr(Waters.name_of(id)), 8, Color("ffd166") if on else Color("eef6fa")))
	inner.add_child(chips(id, int(_zones[i].steps)))
	if on:
		inner.add_child(UiParts.paragraph(tr(str(Waters.zone_map(id).get("where", "")))))
	card.gui_input.connect(_tap_watch.bind(card, i))
	return card


## A zone's chips (also in tests): its Hash fish, The Deep, the fish that lean
## to it, and the days at sea to get there. Tap or hold one for its sentence.
static func chips(id: String, steps: int) -> NoticeChips:
	var row := NoticeChips.new(HudIcons.icon("ocean"))
	var band := Waters.band("", "", id)
	var look := {"mark": "none" if band == 0 else ("up" if band <= 2 else ("dot" if band == 3 else "down")),
		"tone": {1: "red", 2: "orange"}.get(band, "")}
	row.chip(HudIcons.icon("hash"), look, {"title": TranslationServer.translate("Hash fish"), "text": Skills.hash_text(band)})
	if Waters.is_deep(id):
		row.chip(HudIcons.icon("deep"), {"mark": "down", "tone": "gold"},
			{"title": TranslationServer.translate("The Deep"), "text": TranslationServer.translate("Dark trenches out here: heavier fish bite more, and they run bigger.")})
	for f in Waters.leans(id):
		var fish := FishCatalog.entry(str(f))
		var name := TranslationServer.translate(str(fish.get("name", f)))
		row.chip(FishCatalog.art(str(f), 12), {"mark": "up"},
			{"title": name, "text": TranslationServer.translate("%s bite more here, as the World Lore tells it.") % name})
	var days := steps * Waters.step_days()
	if days > 0:
		row.chip(HudIcons.icon("deck"), {"text": "%dd" % days, "tone": "orange"},
			{"title": TranslationServer.translate("Days at sea"), "text": TranslationServer.translate_plural("%d night on deck to get there, before he fishes.", "%d nights on deck to get there, before he fishes.", days) % days})
	return row


## A quick press (not a drag to scroll, not a hold) picks the card's zone.
func _tap_watch(event: InputEvent, card: Control, i: int) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			card.set_meta("down_at", event.position)
		elif card.has_meta("down_at"):
			var still: bool = event.position.distance_to(card.get_meta("down_at")) <= Explain.SLOP
			card.remove_meta("down_at")
			if still and i != _picked:
				_pick(i)
	elif event is InputEventMouseMotion and card.has_meta("down_at") and event.position.distance_to(card.get_meta("down_at")) > Explain.SLOP:
		card.remove_meta("down_at")


## Pays and sets out, or says why not.
func _sail() -> void:
	var fishing := _fishing()
	var result := Trip.start(_save, place, fishing, night)
	SaveManager.save_local()
	if result.ok:
		Sound.play("cast")
		get_tree().change_scene_to_file("res://scenes/trip.tscn")
		return
	if str(result.reason) == "night":
		# The sharks came in a night at sea (issue #432): their scene, no trip.
		get_tree().change_scene_to_file(Trip.scene_after_sleep(str(result.outcome)))
		return
	for child in _note.get_children():
		child.queue_free()
	if str(result.reason) == "tired":
		_note.add_child(UiParts.paragraph(tr("Sinoi is out of energy. Sleep first.")))
	else:
		_note.add_child(Money.text(tr("A trip costs %s; you have %s."), [Trip.fee_for(place, fishing), int(_save.get("pearls", 0))], 7, Color("d7e6ec")))
