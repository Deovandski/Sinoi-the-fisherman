class_name JourneyScreen
extends Control
## The road between towns (issue #253; Deovandski, 2026-12-04: "Have B!").
## Sinoi's marker walks the route's lane on the map circle by circle. Each
## circle has already rolled (RoadEvents, like the weather): most pass
## quietly, an omen says a line, and an encounter stops him with a card of
## choices: pay, hand something over, wait, or run, which is played as a
## short fight in a fight-box mode. A trip takes days (RoadEvents.
## circles_per_day()), and each night on the road he sleeps rough, so the
## loans, the sharks and his energy go on as on any night. Danger sense lets
## him slip past an encounter or two. The trip is kept in play.journey, so
## closing the game mid-way picks it up again from the Play map.
##
##   JourneyScreen.begin(self, trip)    # after Travel.go() has paid for it

const SCENE := "res://scenes/journey.tscn"
const STEP_TIME := 0.55     # seconds a circle
const FAST_TIME := 0.15     # while the player holds the "Hurry" button

var _save: Dictionary
var _trip := {}
var _map: MapView
var _status: Label
var _note: HBoxContainer
var _hurry: Button
var _pts: PackedVector2Array = PackedVector2Array()   # the route, in map fractions
var _lengths: PackedFloat32Array = PackedFloat32Array()
var _at := 0                  # circles behind him
var _t := 0.0                 # how far into the current circle, 0..1
var _busy := false            # a card, a fight or a night is showing
var _rng := RandomNumberGenerator.new()


## Starts the journey: Travel.go() has paid and moved him; this records the
## trip and opens the road.
static func begin(from: Node, trip: Dictionary) -> void:
	var save: Dictionary = from.get_node("/root/SaveManager").data
	save.play.journey = {"from": str(trip.from), "to": str(trip.to), "day": int(save.play.get("day", 1)), "at": 0, "slips": 0, "nights": 0}
	from.get_node("/root/SaveManager").save_local()
	from.get_tree().change_scene_to_file(SCENE)


func _ready() -> void:
	theme = UiTheme.build()
	_save = SaveManager.data
	var j: Dictionary = _save.play.get("journey", {})
	_trip = Travel.find(str(j.get("from", "")), str(j.get("to", ""))) if not j.is_empty() else {}
	if _trip.is_empty():
		_save.play.journey = {}
		get_tree().change_scene_to_file.call_deferred("res://scenes/play_map.tscn")
		return
	_at = int(j.get("at", 0))
	Sound.music_for("world", "", Seasons.now(_save))
	var bg := ColorRect.new()
	bg.color = Color("124e89")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_map = MapView.new()
	_map.set_anchors_preset(Control.PRESET_FULL_RECT)
	_map.offset_top = 16
	_map.offset_bottom = -46
	_map.mouse_filter = Control.MOUSE_FILTER_IGNORE   # the camera follows him
	add_child(_map)
	_map.texture = load(MapView.ART)
	_map.here = ""
	_map.trip = _trip

	var top := HBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 3
	top.offset_right = -3
	top.offset_top = 2
	top.offset_bottom = 14
	add_child(top)
	var title := Label.new()
	title.text = tr("On the road to %s") % tr(str(Travel.place(str(_trip.to)).get("name", _trip.to)))
	title.add_theme_font_size_override("font_size", 9)
	title.add_theme_color_override("font_color", Color("f3e3b3"))
	title.clip_text = true
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	top.add_child(Money.new(int(_save.get("pearls", 0)), 7, Color("ffd166")))

	var bottom := VBoxContainer.new()
	bottom.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_left = 4
	bottom.offset_right = -4
	bottom.offset_top = -44
	bottom.offset_bottom = -3
	bottom.add_theme_constant_override("separation", 2)
	add_child(bottom)
	_status = UiParts.small_label(Color("d7e6ec"))
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bottom.add_child(_status)
	_note = HBoxContainer.new()
	_note.alignment = BoxContainer.ALIGNMENT_CENTER
	_note.custom_minimum_size = Vector2(0, 10)
	bottom.add_child(_note)
	_hurry = Button.new()
	_hurry.text = tr("Hurry")
	_hurry.toggle_mode = true
	_hurry.focus_mode = Control.FOCUS_NONE
	_hurry.add_theme_font_size_override("font_size", 8)
	bottom.add_child(_hurry)
	Explain.attach(_hurry, func() -> Dictionary: return Explainers.road())

	_build_route()
	_place_traveller()
	_refresh()


## Back can't turn him round half way: say so instead (issue #108).
func go_back() -> bool:
	_say(tr("Sinoi is on the road. He'll get there soon."), Color("ffd166"))
	return true


func _build_route() -> void:
	for leg in _trip.get("legs", []):
		var path := Travel.path(str(leg.from), str(leg.to))
		if path.size() < 2:
			var a: Dictionary = Travel.place(str(leg.from))
			var b: Dictionary = Travel.place(str(leg.to))
			path = [Vector2(float(a.get("x", 0)), float(a.get("y", 0))), Vector2(float(b.get("x", 0)), float(b.get("y", 0)))]
		for p in path:
			if _pts.is_empty() or _pts[_pts.size() - 1].distance_to(p) > 0.0001:
				_pts.append(p)
	_lengths.append(0.0)
	for i in range(1, _pts.size()):
		_lengths.append(_lengths[i - 1] + _pts[i - 1].distance_to(_pts[i]))


## Where he is: `_at + _t` circles along a route of `circles`, spread evenly
## over the lane.
func _place_traveller() -> void:
	var n := maxi(int(_trip.circles), 1)
	var total := _lengths[_lengths.size() - 1] if not _lengths.is_empty() else 0.0
	var at := total * clampf((float(_at) + _t) / n, 0.0, 1.0)
	var i := 1
	while i < _pts.size() - 1 and _lengths[i] < at:
		i += 1
	var p := _pts[0] if _pts.size() < 2 else _pts[i - 1].lerp(_pts[i], clampf((at - _lengths[i - 1]) / maxf(_lengths[i] - _lengths[i - 1], 0.00001), 0.0, 1.0))
	_map.traveller = p
	_map.zoom = 1.0
	_map.offset = (_map.size / 2.0 - p * _map.map_size()).round()
	_map._clamp()


func _refresh() -> void:
	var j: Dictionary = _save.play.journey
	var day := int(_save.play.get("day", 1))
	_status.text = tr("Circle %d of %d · %s") % [mini(_at + 1, int(_trip.circles)), int(_trip.circles), VrakiDate.short(day)]


func _process(delta: float) -> void:
	if _busy or _trip.is_empty():
		return
	_t += delta / (FAST_TIME if _hurry.button_pressed else STEP_TIME)
	if _t >= 1.0:
		_t = 0.0
		_arrive_at_circle()
	_place_traveller()


## He's done circle `_at`: what it holds, then the night if the day is over.
func _arrive_at_circle() -> void:
	var i := _at
	_at += 1
	_clear_note()
	var j: Dictionary = _save.play.journey
	var roll := RoadEvents.roll(int(j.get("day", 1)), _trip, i)
	_rng.seed = hash("road-outcome|%d|%d|%s" % [int(j.get("day", 1)), i, str(_trip.to)])
	if str(roll.get("kind", "")) == "encounter":
		_busy = true
		_show_event(RoadEvents.event(str(roll.id)), i)
		return
	if str(roll.get("kind", "")) == "omen":
		_say(tr(str(RoadEvents.omen(str(roll.id)).get("text", ""))), Color("9fc3d6"))
	_after_circle(i)


## Saves where he is, sleeps if the day is over, and arrives at the end.
func _after_circle(i: int, extra_nights := 0) -> void:
	var j: Dictionary = _save.play.journey
	j.at = _at
	var nights := extra_nights + (1 if RoadEvents.night_after(i, int(_trip.circles)) else 0)
	SaveManager.save_local()
	_refresh()
	if nights > 0:
		_night(nights)
		return
	if _at >= int(_trip.circles):
		_arrive()
		return
	_busy = false


## Nights on the road: sleeping rough, as any night (the loans, the sharks).
func _night(count: int) -> void:
	_busy = true
	var outcome := ""
	for n in count:
		outcome = Inn.stay(_save, Inn.ROUGH)
		_save.play.journey.nights = int(_save.play.journey.get("nights", 0)) + 1
		if outcome == "taken" or outcome == "lost":
			break
	SaveManager.save_local()
	_refresh()
	# A night falls after every circle (a circle is a day), so it joins the
	# circle's omen instead of hiding it.
	_say(tr("A night on the road under the stars."), Color("ffd166"), true)
	Sound.play("sleep")
	if outcome == "taken" or outcome == "lost":
		_save.play.journey = {}
		SaveManager.save_local()
		get_tree().change_scene_to_file(Trip.scene_after_sleep(outcome))
		return
	await get_tree().create_timer(0.3 if _hurry.button_pressed else 0.9).timeout
	if _at >= int(_trip.circles):
		_arrive()
	else:
		_busy = false


func _arrive() -> void:
	_busy = true
	_save.play.journey = {}
	SaveManager.save_local()
	_t = 0.0
	_place_traveller()
	_say(tr("Sinoi made it to %s.") % tr(str(Travel.place(str(_trip.to)).get("name", _trip.to))), Color("ffd166"))
	Sound.play("travel")
	await get_tree().create_timer(1.2).timeout
	get_tree().change_scene_to_file("res://scenes/play_map.tscn")


func _say(text: String, color := Color("c0cbdc"), keep := false) -> void:
	if not keep:
		_clear_note()
	var l := UiParts.small_label(color)
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(size.x - 12, 0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note.add_child(l)


func _clear_note() -> void:
	for c in _note.get_children():
		_note.remove_child(c)
		c.queue_free()


# --- Encounters --------------------------------------------------------------------------------

func _show_event(e: Dictionary, i: int) -> void:
	Sound.play("bite")
	var card := RoadEventCard.new()
	add_child(card)
	var choices: Array = (e.get("choices", []) as Array).duplicate()
	var j: Dictionary = _save.play.journey
	if int(j.get("slips", 0)) < int(Skills.senses_danger(_save).slips):
		choices.append({"slip": true})
	card.show_event(e, choices)
	card.chosen.connect(func(choice: Dictionary): _on_choice(card, e, choice, i))


func _on_choice(card: RoadEventCard, e: Dictionary, choice: Dictionary, i: int) -> void:
	if choice.get("slip", false):
		_save.play.journey.slips = int(_save.play.journey.get("slips", 0)) + 1
		card.show_result(tr("Sinoi slipped past."), [])
		card.done.connect(func(): _after_circle(i), CONNECT_ONE_SHOT)
		return
	if choice.has("play"):
		card.visible = false
		var escape := LandGameRun.new()
		add_child(escape)
		escape.start(str(choice.play), tr(str(e.title)), -1.0, "", "", str(choice.get("hero", "")))
		escape.finished.connect(func(won: bool):
			escape.queue_free()
			card.visible = true
			_resolve(card, choice.get("win" if won else "lose", {}), tr("Made it!") if won else tr("Didn't make it."), i))
		return
	_resolve(card, choice.get("do", {}), "", i)


func _resolve(card: RoadEventCard, effects: Dictionary, headline: String, i: int) -> void:
	var lines := RoadEvents.apply(_save, effects, _rng)
	SaveManager.save_local()
	var extra := 0
	for l in lines:
		if str(l.what) == "days":
			extra += int(l.amount)
	card.show_result(headline, lines)
	card.done.connect(func(): _after_circle(i, extra), CONNECT_ONE_SHOT)
