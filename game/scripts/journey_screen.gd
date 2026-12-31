class_name JourneyScreen
extends Control
## The road between towns (issue #253; Deovandski, 2026-12-04: "Have B!").
## Sinoi's marker walks the route's lane on the map from circle to circle.
## Each circle has already rolled (RoadEvents, like the weather): most pass
## quietly, an omen says a line, and an encounter stops him with a card of
## choices: pay, hand something over, wait, or run, which is played as a
## land game. A circle is a day and a night (issue #260: "1 circle = 1
## night"): at every circle he sleeps at a campfire, a road inn or rough
## (RoadNights), so the loans, the sharks and his energy go on as on any
## night. Danger sense lets him slip past an encounter or two, and he can turn
## back the way he came. The trip is kept in play.journey, so closing the
## game mid-way picks it up again from the Play map.
## Now and then Sinoi mumbles a line in a bubble over his marker (issue #626,
## RoadLines): setting off, at a circle, after a night.
##
##   JourneyScreen.begin(self, trip)    # after Travel.go() has paid for it

const SCENE := "res://scenes/journey.tscn"
const STEP_TIME := 0.55     # seconds from one circle to the next
const ZOOM := 2.0           # the map, closer on the road (issue #456: "Yes please!")
const ARRIVE_HOLD := 1.0    # "Sinoi made it": how long it shows before the map
const ARRIVE_FADE := 0.2    # then a short fade to dark (issue #301)

var _save: Dictionary
var _trip := {}
var _map: MapView
var _title: Label
var _status: Label
var _note: HBoxContainer
var _turn: Button
var _craft: Button
var _energy: Battery
var _pts: PackedVector2Array = PackedVector2Array()   # the route, in map fractions
var _lengths: PackedFloat32Array = PackedFloat32Array()
var _stops: PackedFloat32Array = PackedFloat32Array()  # how far along each stop is: the start, every circle, the end
var _at := 0                  # the stop he's at: 0 the start, 1..N the circles, N + 1 the end
var _t := 0.0                 # how far to the next stop, 0..1
var _busy := false            # a card, a fight or a night is showing
var _rng := RandomNumberGenerator.new()
var _line_rng := RandomNumberGenerator.new()   # his mumbles (#626), apart from the road's seeded rolls
var _since_line := 1000   # circles since his last line: the next few are quieter (#654)
var _line := ""
var _line_left := 0.0
var _bubble: Control
var _met := ""   # the encounter on the screen, counted once it's over


## Starts the journey: Travel.go() has paid and moved him; this records the
## trip and opens the road.
## `way` is how he travels (Travel.WAYS; issues #279, #282).
static func begin(from: Node, trip: Dictionary, way := Travel.DEFAULT_WAY) -> void:
	var save: Dictionary = from.get_node("/root/SaveManager").data
	save.play.journey = {"from": str(trip.from), "to": str(trip.to), "day": int(save.play.get("day", 1)), "set_out": int(trip.get("day", 0)), "at": 0, "slips": 0, "nights": 0, "back": false, "walked": 0, "sleep": "", "camp": "", "way": way, "slept": {}, "step": "", "extra": 0}
	from.get_node("/root/SaveManager").save_local()
	from.get_tree().change_scene_to_file(SCENE)


func _ready() -> void:
	theme = UiTheme.build()
	_save = SaveManager.data
	var j: Dictionary = _save.play.get("journey", {})
	_trip = Travel.trip_for(str(j.get("from", "")), str(j.get("to", "")), _way(), int(j.get("set_out", 0))) if not j.is_empty() else {}
	if _trip.is_empty():
		_save.play.journey = {}
		get_tree().change_scene_to_file.call_deferred("res://scenes/play_map.tscn")
		return
	_at = int(j.get("at", 0))
	# The road plays the inn's music: one group since issue #485.
	Sound.music_for("inn", TimeKeeper.is_night(_save))
	var bg := ColorRect.new()
	bg.color = Color("124e89")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_map = MapView.new()
	_map.set_anchors_preset(Control.PRESET_FULL_RECT)
	_map.offset_top = 20   # under the top row, as tall as Sinoi's upright battery (#836)
	_map.offset_bottom = -46
	TapSize.under_bar(_map)
	_map.mouse_filter = Control.MOUSE_FILTER_IGNORE   # the camera follows him
	add_child(_map)
	_map.texture = Art.tex(MapView.ART)
	_map.here = ""
	_map.trip = _trip

	var top := HBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 3
	top.offset_right = -3
	top.offset_top = 2
	top.offset_bottom = 18
	add_child(top)
	_title = UiParts.line("", 9, Color("f3e3b3"))
	top.add_child(_title)
	# His battery (#783, #798): a circle of travel takes half a bar, and the
	# night's bed gives it back.
	_energy = Battery.new()
	_energy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_energy.show_for(_save)
	Explain.attach(_energy, func() -> Dictionary: return Explainers.road_energy(_save))
	top.add_child(_energy)
	top.add_child(Money.new(int(_save.get("pearls", 0)), 7, Color("ffd166")))
	# The Journal from the road (issue #462): its Merchants map rings the
	# circle he's at, and Back comes back here. Not while a card or a night is
	# showing: coming back starts again from the circle he's at.
	var journal := UiParts.small_button("", func():
		if _busy:
			return
		_busy = true
		JournalBack.scene = SCENE
		get_tree().change_scene_to_file("res://scenes/journal.tscn"))
	journal.icon = HudIcons.journal()
	journal.tooltip_text = tr("Journal")
	journal.accessibility_name = tr("Journal")
	top.add_child(journal)

	var bottom := VBoxContainer.new()
	bottom.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_left = 4
	bottom.offset_right = -4
	bottom.offset_top = -44
	bottom.offset_bottom = -3
	bottom.add_theme_constant_override("separation", 2)
	# It grows upward from the bottom edge (#828: a rumour on two lines pushed
	# the buttons off the screen).
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bottom.minimum_size_changed.connect(func():
		bottom.offset_top = bottom.offset_bottom - maxf(41.0, bottom.get_combined_minimum_size().y)
		_map.offset_bottom = minf(-46.0, bottom.offset_top - 2.0))
	add_child(bottom)
	_status = UiParts.small_label(Color("d7e6ec"))
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bottom.add_child(_status)
	_note = HBoxContainer.new()
	_note.alignment = BoxContainer.ALIGNMENT_CENTER
	_note.size_flags_horizontal = Control.SIZE_FILL
	_note.custom_minimum_size = Vector2(0, 10)
	bottom.add_child(_note)
	# Turn back and Craft, wrapping onto a second line rather than off the
	# screen (#828). Hurry went (Deovandski: "remove the Hurry buttons and its
	# system. We make UX changes to make things smooth while also having the
	# sense of time passing by").
	var row := UiParts.flow_row(3, true)
	bottom.add_child(row)
	_turn = FitButton.new("", 8)
	_turn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_turn.pressed.connect(_turn_round)
	row.add_child(_turn)
	Explain.attach(_turn, func() -> Dictionary: return Explainers.road())
	# He can craft on the road: on deck on a boat (issue #351; Deovandski: "or
	# on boat travelling"), by the fire on land, now that every night on land
	# has a campfire and nights without an inn pick themselves (#783).
	_craft = FitButton.new(tr("Craft"), 8)
	_craft.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_craft.pressed.connect(_open_craft)
	_craft.set_meta("pad_start", true)   # a controller starts here, not on Turn back
	row.add_child(_craft)

	_build_route()
	_place_traveller()
	_refresh()
	# His mumbles, over his marker (#626).
	_bubble = Control.new()
	_bubble.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubble.draw.connect(_draw_bubble)
	add_child(_bubble)
	_line_rng.randomize()
	if _at == 0:
		mumble("start")
	_resume()


## The game was closed at a circle before its event or its night was over
## (journey "step"): they come back, so closing it skips neither. The circle's
## roll is the same one (day and place), and nothing it gave is given twice.
func _resume() -> void:
	var j: Dictionary = _save.play.journey
	if _at < 1 or _at > int(_trip.circles):
		return
	match str(j.get("step", "")):
		"event":
			_busy = true
			_circle.call_deferred(_at - 1, int(j.get("day", 1)) + maxi(int(j.get("walked", 1)) - 1, 0), true)
		"night":
			_busy = true
			_after_circle.call_deferred(_at - 1, int(j.get("extra", 0)))


## Back can't skip the road: it says how to turn round instead (issue #108).
## The button strip. No Back: on the road B only says to press Turn back.
func prompts() -> Array:
	return [["move", tr("Move")], ["ui_accept", tr("Select")]]


func go_back() -> bool:
	_say(tr("Sinoi is on the road. Press Turn back to head home."), Color("ffd166"))
	return true


func _back() -> bool:
	return bool(_save.play.journey.get("back", false))


## Where this way of the road ends.
func _goal() -> String:
	return str(_trip.from) if _back() else str(_trip.to)


func _name(id: String) -> String:
	return tr(str(Travel.place(id).get("name", id)))


func _build_route() -> void:
	var leg_ends: Array[int] = []   # the last point of each leg
	var on_circles: Array = []      # per leg: the points of its circles, or [] (issue #456)
	for leg in _trip.get("legs", []):
		var path := Travel.path(str(leg.from), str(leg.to), str(leg.get("via", "")))
		if path.size() < 2:
			path = [Travel.point(str(leg.from)), Travel.point(str(leg.to))]
		var dots := Travel.circles(str(leg.from), str(leg.to), str(leg.get("via", "")))
		var marks: Array[int] = []   # where each of the leg's circles is in _pts
		for p in path:
			if _pts.is_empty() or _pts[_pts.size() - 1].distance_to(p) > 0.0001:
				_pts.append(p)
			if marks.size() < dots.size() and p.is_equal_approx(dots[marks.size()].at):
				marks.append(_pts.size() - 1)
		on_circles.append(marks)
		leg_ends.append(_pts.size() - 1)
	_lengths.append(0.0)
	for i in range(1, _pts.size()):
		_lengths.append(_lengths[i - 1] + _pts[i - 1].distance_to(_pts[i]))
	# The stops: the start, each circle, and the end. A circle is where the
	# lore map puts it (issue #456); a road without them spreads its circles
	# evenly between its two towns (n circles, n + 1 stretches).
	_stops.append(0.0)
	var start := 0.0
	var legs: Array = _trip.get("legs", [])
	for li in legs.size():
		var end := _lengths[leg_ends[li]]
		var n := int(legs[li].circles)
		var marks: Array = on_circles[li]
		for k in n:
			_stops.append(_lengths[int(marks[k])] if marks.size() == n else lerpf(start, end, float(k + 1) / (n + 1)))
		start = end
	_stops.append(_lengths[_lengths.size() - 1] if not _lengths.is_empty() else 0.0)


## Where `at` (a length along the route) is on the map, in fractions.
func _point_at(at: float) -> Vector2:
	if _pts.is_empty():
		return Vector2.ZERO
	var i := 1
	while i < _pts.size() - 1 and _lengths[i] < at:
		i += 1
	if _pts.size() < 2:
		return _pts[0]
	return _pts[i - 1].lerp(_pts[i], clampf((at - _lengths[i - 1]) / maxf(_lengths[i] - _lengths[i - 1], 0.00001), 0.0, 1.0))


## The trip's circles for the map (issue #456): stepping stones in their
## road's colour, darker where he has slept, with where he slept above them,
## or a road inn above the ones ahead: the inns are known before he goes,
## whatever his senses tell him.
func _show_stones() -> void:
	var slept: Dictionary = _save.play.journey.get("slept", {})
	var out := []
	var i := 0
	for leg in _trip.get("legs", []):
		var dots := Travel.circles(str(leg.from), str(leg.to), str(leg.get("via", "")))
		for k in int(leg.circles):
			var at: Vector2 = dots[k].at if dots.size() == int(leg.circles) else _point_at(_stops[i + 1])
			var color: Color = dots[k].color if dots.size() == int(leg.circles) else Travel.look_color("grey")
			var passed := slept.has(str(i))
			var icon: Texture2D = null
			if passed:
				icon = HudIcons.icon(str(night_look(str(slept[str(i)]))[0]))
			elif RoadNights.inn_at(_trip, i) != "":
				icon = HudIcons.icon("inn")
			out.append({"at": at, "color": color, "passed": passed, "icon": icon})
			i += 1
	_map.stones = out
	_map.stones_back = _back()


## The stop he's walking to.
func _target() -> int:
	return _at - 1 if _back() else _at + 1


## Where he is: between stop `_at` and the next, `_t` of the way.
func _place_traveller() -> void:
	if _stops.is_empty():
		return
	var last := _stops.size() - 1
	var from := _stops[clampi(_at, 0, last)]
	var to := _stops[clampi(_target(), 0, last)]
	var p := _point_at(lerpf(from, to, _t))
	_map.traveller = p
	_map.zoom = ZOOM
	_map.offset = (_map.size / 2.0 - p * _map.map_size() * ZOOM).round()
	_map._clamp()


func _refresh() -> void:
	_show_stones()
	if _energy != null:
		_energy.show_for(_save)
	var day := int(_save.play.get("day", 1))
	var n := int(_trip.circles)
	_title.text = (tr("Heading back to %s") if _back() else tr("On the road to %s")) % _name(_goal())
	_status.text = (tr("Circle %d of %d · %s") % [clampi(_at, 1, n), n, VrakiDate.short(day)] if _at >= 1 else VrakiDate.short(day)) + " · " + Travel.way_name(_way(), _trip)
	_turn.text = tr("Go on to %s") % _name(str(_trip.to)) if _back() else tr("Turn back")
	_craft.visible = true


func _process(delta: float) -> void:
	if _line_left > 0.0:
		_line_left -= delta
		_bubble.queue_redraw()
	if _busy or _trip.is_empty():
		return
	_t += delta / STEP_TIME
	if _t >= 1.0:
		_t = 0.0
		_reach_stop()
	_place_traveller()


## He reached the next stop: a circle (its roll, then the night) or the end.
func _reach_stop() -> void:
	var target := _target()
	if target <= 0 or target > int(_trip.circles):
		_arrive()
		return
	_at = target
	_clear_note()
	var j: Dictionary = _save.play.journey
	var i := _at - 1                                     # the circle he's at
	var day := int(j.get("day", 1)) + int(j.get("walked", 0))
	j.walked = int(j.get("walked", 0)) + 1
	j.at = _at
	j.step = "event"   # not over yet: closing the game here comes back to it
	_since_line += 1
	# Each circle takes half a bar (#783; Deovandski: "spend half/bar energy
	# with every travel circle"); the night's bed gives it back.
	TimeKeeper.spend(_save, Travel.energy_per_circle() * Awake.drain(_save) * ItanemaCare.drain(_save))   # faster when he's tired (#814)
	_energy.show_for(_save)
	_circle(i, day)


## What circle `i` rolled on `day`, then the night. `again`: the game was
## closed during it, and it plays once more.
func _circle(i: int, day: int, again := false) -> void:
	var roll := RoadEvents.roll(day, _trip, i, Travel.encounter_cut(_save, _way()), Crafting.has_lamp(_save), Travel.fewer_bandits(_way()), RoadEvents.met(_save))
	_rng.seed = hash("road-outcome|%d|%d|%s" % [day, i, str(_trip.to)])
	if str(roll.get("kind", "")) == "encounter":
		var e := RoadEvents.event(str(roll.id))
		if RoadGuards.meets(_save, _way(), e):
			_guarded(e, i, day, again)
			return
		_busy = true
		_met = str(e.id)
		_show_event(e, i, again)
		return
	if str(roll.get("kind", "")) == "legend":
		# Word of a legend (#828; Deovandski: "rumors should become quests
		# automatically if they are actionable by Sinoi. Also appear as a
		# popup"): a quest, and a card to say so.
		_busy = true
		_legend_word(roll, day, i)
		return
	if str(roll.get("kind", "")) == "omen":
		# The rest stay a line in the footer (Deo: "Otherwise having it in the footer is fine").
		_say(tr(str(RoadEvents.omen(str(roll.id)).get("text", ""))), Color("9fc3d6"))
	elif str(roll.get("kind", "")) == "forage":
		# Something by the roadside (issue #747), into the backpack, a line in the footer.
		_say(RoadEvents.forage_words(_save, roll), Color("63c74d"))
	elif _line_rng.randf() < RoadLines.chance("circle", _since_line):
		mumble("circle")
	_after_circle(i)


## Someone on the road tells Sinoi where a legend was seen (#828): it becomes
## a quest (tracked while there's room), and a card says so; the road goes on
## when it's closed.
func _legend_word(roll: Dictionary, day: int, i: int) -> void:
	var until := day + RoadEvents.legend_days()
	var id := Quests.add_rumour(_save, str(roll.fish), str(roll.place), until)
	_settled()   # the quest is his; only the card is left
	SaveManager.save_local()
	RumourCard.open(self, _save, id, tr("A rumour on the road"), func():
		_busy = false
		_after_circle(i))
	Sound.play("ui_tap")


## Turns him round, or round again (Deovandski, 2026-12-04: "He can turn
## back"). The fare isn't given back.
func _turn_round() -> void:
	for c in get_children():   # not while a card or a land game is open
		if c is RoadEventCard or c is LandGameRun:
			return
	var j: Dictionary = _save.play.journey
	if j.is_empty():   # he has just arrived
		return
	var was_going_to := _target()
	j.back = not bool(j.get("back", false))
	# Part way to the next stop: he walks back to the one he left, from
	# where he stands.
	if _t > 0.0:
		_at = was_going_to
		_t = 1.0 - _t
	SaveManager.save_local()
	_refresh()
	_say(tr("Sinoi turns back.") if _back() else tr("Sinoi heads on to %s.") % _name(str(_trip.to)), Color("ffd166"))


## After the circle: the night (or nights, when the road held him up).
## Walking, every few circles takes one more night where he is (issue #282).
func _after_circle(i: int, extra_nights := 0) -> void:
	Sound.unscratch()
	_settled(extra_nights)
	SaveManager.save_local()
	_refresh()
	_busy = true
	var every := Travel.extra_night_every(_way())
	_night(i, extra_nights, 1 if every > 0 and (i + 1) % every == 0 else 0)


## The circle's event is over, its night (and any nights it cost) isn't.
func _settled(extra_nights := 0) -> void:
	if not _met.is_empty():   # Perderhora: rarer each time he meets her (#1175)
		RoadEvents.count_met(_save, _met)
		_met = ""
	_save.play.journey.step = "night"
	_save.play.journey.extra = extra_nights


# --- Nights ------------------------------------------------------------------------------------

## Tonight's choice after circle `i`: asks, unless the night picks itself
## (no road inn, or a way that sleeps by itself).
func _night(i: int, extra: int, slow := 0) -> void:
	var j: Dictionary = _save.play.journey
	var options := RoadNights.options(_trip, i, str(j.get("camp", "")), _save, _way())
	var auto := _auto_pick(options)
	if not auto.is_empty():
		_sleep(auto, i, extra, slow)
		return
	var card := RoadEventCard.new()
	add_child(card)
	var choices := []
	for o in options:
		choices.append(night_choice(o, _save))
	# Crafting by a fire is a tile here, not a second card after the fire
	# (Deovandski, 2026-12-13: "One less clicking"; issue #351).
	if options.any(func(o): return Grill.is_fire(str(o.id))):
		choices.append(Grill.craft_choice())
	var ask := tr("Where does Sinoi sleep tonight?")
	if slow > 0 and Travel.water(_trip) == "none":   # not working his passage on a boat
		ask += " " + tr("On foot, he stays two nights here.")
	card.show_event({"title": tr("Night falls"), "text": ask}, choices)
	card.chosen.connect(func(choice: Dictionary):
		card.queue_free()
		if choice.get("craft", false):   # craft, then pick the night again
			var bench := CraftPanel.open(self, tr("By the fire."), "fire")
			bench.closed.connect(func():
				var outcome := bench.outcome
				_refresh()
				if outcome == "threat" or outcome == "lost":
					_save.play.journey = {}
					SaveManager.save_local()
					get_tree().change_scene_to_file(Trip.scene_after_sleep(outcome))
					return
				_night(i, extra, slow))
			return
		if Grill.is_fire(str(choice.id)):   # a fish to grill by the fire
			_offer_grill(choice, i, extra, slow)
		else:
			_sleep(choice, i, extra, slow), CONNECT_ONE_SHOT)


## By a fire, he may grill a small or medium fish for supper (issue #430):
## Grill the Fish decides whether he eats it (more energy in the morning)
## or burns it. With no fish to grill he just sleeps: crafting is a tile on
## the night's card now (#783).
func _offer_grill(option: Dictionary, i: int, extra: int, slow: int) -> void:
	if Grill.choices(_save).is_empty():
		_sleep(option, i, extra, slow)
		return
	var card := RoadEventCard.new()
	add_child(card)
	grill_offer(card, _save)
	card.chosen.connect(func(choice: Dictionary):
		card.queue_free()
		if not choice.has("fish"):
			_sleep(option, i, extra, slow)
			return
		_grill(str(choice.fish), option, i, extra, slow), CONNECT_ONE_SHOT)


## The "By the fire" card: a fish to grill (its backpack item in "fish"),
## or not tonight. Also Debug › Road events'.
static func grill_offer(card: RoadEventCard, save: Dictionary) -> void:
	var choices := []
	for c in Grill.choices(save):
		var words := TranslationServer.translate("Grill a young %s") if c.young else TranslationServer.translate("Grill a %s")
		choices.append({"text": words % TranslationServer.translate(str(c.name)), "fish": str(c.item)})
	choices.append({"text": TranslationServer.translate("Not tonight")})
	var text := TranslationServer.translate("Grill a fish for supper? Cooked well, Sinoi wakes with more energy. Burnt, it's lost.")
	card.show_event({"title": TranslationServer.translate("By the fire"), "text": text}, choices)


func _grill(fish: String, option: Dictionary, i: int, extra: int, slow: int) -> void:
	var run := LandGameRun.new()
	add_child(run)
	var view := GrillView.attach(run)
	run.hold = FightStage.first_time_hold(_save, "land:" + Grill.GAME)
	run.start(Grill.GAME, tr("Grill the %s") % tr(str(FishCatalog.entry(fish).get("name", fish))))
	run.finished.connect(func(won: bool):
		view.burnt = not won
		var bars := Grill.eat(_save, fish, won)
		if won:   # By the Fire, Hot Meals, a land game won (issue #513)
			Achievements.count(_save, "grilled")
			Achievements.count(_save, "land_won")
			Achievements.add_to_set(_save, "land_games", Grill.GAME)
		SaveManager.save_local()
		await get_tree().create_timer(1.0).timeout
		run.queue_free()
		var fish_name := tr(str(FishCatalog.entry(fish).get("name", fish)))
		_say(tr("Sinoi eats the grilled %s.") % fish_name if won else tr("The %s burnt to a crisp.") % fish_name, Color("ffd166") if won else Color("f6757a"))
		_sleep(option, i, extra, slow, maxi(bars, 0)), CONNECT_ONE_SHOT)


## How he travels (Travel.WAYS; issues #279, #282).
func _way() -> String:
	return str(_save.play.journey.get("way", Travel.DEFAULT_WAY))


## A night's choice in words (also Debug › Road events').
static func option_name(id: String) -> String:
	match id:
		RoadNights.MERCHANTS:
			return TranslationServer.translate("The merchants' campfire (free)")
		RoadNights.CAMPFIRE:
			return TranslationServer.translate("Campfire (free)")
		RoadNights.ROUGH:
			return TranslationServer.translate("Sleep rough (free)")
		Inn.WAGON:
			return TranslationServer.translate("A bunk on board (free)")
		Inn.DECK:
			return TranslationServer.translate("Sleep on deck (free)")
	if id.begins_with(Inn.CAMP):
		var gear := Gear.entry(id.trim_prefix(Inn.CAMP).trim_suffix(Inn.FIRE))
		var words := TranslationServer.translate("Pitch the %s (free)") % TranslationServer.translate(str(gear.get("name", "")))
		return words + (" " + TranslationServer.translate("by the campfire") if id.ends_with(Inn.FIRE) else "")
	return TranslationServer.translate(str(Inn.tier(id).get("name", id)))


## A night's option as a choice for the card (issue #316): its words, and
## the icon, short word and what it does for the tile, like the map's place
## buttons. Also Debug › Road events'.
static func night_choice(o: Dictionary, save: Dictionary) -> Dictionary:
	var id := str(o.id)
	var c: Dictionary = o.duplicate()
	c["text"] = option_name(id)
	if o.has("name"):   # a road inn the World Lore names (issue #360)
		c["text"] = "%s (%s)" % [TranslationServer.translate(str(o.name)), option_name(id)]
	c["poor"] = int(o.price) > int(save.get("pearls", 0))
	var look: Array = night_look(id)
	c["icon"] = HudIcons.icon(look[0])
	c["caption"] = look[1]
	if _kind(id) == "inn":   # the inn's own name, or its level (issue #360)
		c["caption"] = TranslationServer.translate(str(o.name)) if o.has("name") else option_name(id)
	var about := ""
	if _kind(id) == "inn":
		about = TranslationServer.translate(str(Inn.tier(id).get("about", ""))) + " "
	var play: Dictionary = save.get("play", {})
	var wake := Inn.wake_energy(id, Skills.max_energy(save) if not save.is_empty() else 10, int(play.get("energy", 0)))
	c["about"] = about + TranslationServer.translate("Wake with %d%% energy.") % Battery.share(wake, save)
	return c


## A night's icon (HudIcons) and its short word on the tile.
static func night_look(id: String) -> Array:
	match id:
		RoadNights.MERCHANTS:
			return ["campfire", TranslationServer.translate("Merchants")]
		RoadNights.CAMPFIRE:
			return ["campfire", TranslationServer.translate("Campfire")]
		RoadNights.ROUGH:
			return ["rough", TranslationServer.translate("Rough")]
		Inn.WAGON:
			return ["wagon", TranslationServer.translate("Bunk")]
		Inn.DECK:
			return ["deck", TranslationServer.translate("Deck")]
	if id.begins_with(Inn.CAMP):
		var gear := id.trim_prefix(Inn.CAMP).trim_suffix(Inn.FIRE)
		match gear:
			"camp_bedroll":
				return ["bedroll", TranslationServer.translate("Bedroll")]
			"camp_fost_pavilion":
				return ["tent", TranslationServer.translate("Pavilion")]
		return ["tent", TranslationServer.translate("Tent")]
	return ["inn", TranslationServer.translate("Inn")]


## What kind of night an option is, for remembering it.
static func _kind(id: String) -> String:
	return RoadNights.kind(id)


func _auto_pick(options: Array) -> Dictionary:
	# No road inn tonight: the best free night, picked for him (#783): the
	# bunk, the merchants' campfire, his camp by the fire, or a campfire (on
	# deck at sea).
	if not RoadNights.has_inn(options):
		return RoadNights.auto_night(options, _save)
	if Travel.auto_nights(_way()):
		return RoadNights.auto_night(options, _save, _way())
	return {}


func _sleep(option: Dictionary, i: int, extra: int, slow := 0, meal := 0) -> void:
	var j: Dictionary = _save.play.journey
	var id := str(option.id)
	if _kind(id) != RoadNights.MERCHANTS:
		j.sleep = _kind(id)
	j.camp = ""
	j.step = ""   # the night is spent: closing the game now goes on to the next circle
	j.extra = 0
	var outcome := RoadNights.sleep(_save, id, int(option.price))
	var where := id
	if outcome == "poor":   # can't pay the inn: the campfire, or the deck at sea (#783)
		where = _rough_here(i)
		outcome = RoadNights.sleep(_save, where, 0)
	# Where he slept at this circle, for its stone on the map (issue #456).
	if not j.has("slept"):
		j.slept = {}
	j.slept[str(i)] = where
	j.nights = int(j.get("nights", 0)) + 1
	# On foot, a second night the same way if he can still pay (issue #282).
	for n in slow:
		if outcome == "threat" or outcome == "lost":
			break
		var again := RoadNights.sleep(_save, id, int(option.price)) if id != RoadNights.MERCHANTS else "poor"
		outcome = again if again != "poor" else RoadNights.sleep(_save, _rough_here(i), 0)
		j.nights = int(j.nights) + 1
	# A night lost to the road (waiting out a sandstorm) is slept rough.
	for n in extra:
		if outcome == "threat" or outcome == "lost":
			break
		outcome = RoadNights.sleep(_save, _rough_here(i), 0)
		j.nights = int(j.nights) + 1
	# A grilled fish for supper: more energy in the morning (issue #430).
	if outcome != "threat" and outcome != "lost":
		Grill.wake_fed(_save, meal)
	SaveManager.save_local()
	_refresh()
	_say(_night_words(id), Color("ffd166"), true)
	Sound.play("sleep")
	if outcome != "threat" and outcome != "lost" and _line_rng.randf() < RoadLines.chance("night"):
		mumble("night")
	if outcome == "threat" or outcome == "lost":
		_save.play.journey = {}
		SaveManager.save_local()
		get_tree().change_scene_to_file(Trip.scene_after_sleep(outcome))
		return
	await get_tree().create_timer(0.9).timeout
	# Never merchants who'd go round by another road (#1130).
	if id == RoadNights.MERCHANTS and _way() != "merchant" and Travel.same_road(_trip, "merchant") \
			and Merchants.campfire_offer(_save, _goal(), int(j.get("day", 1)), i):
		_merchants_offer()
		return
	_busy = false


## Sinoi says a line over his marker (#626): `when` is "start", "circle"
## or "night" (RoadLines.moments).
func mumble(when := "circle") -> void:
	var line := RoadLines.pick(_save, _trip, _way(), on_water(), _line_rng, when)
	if line == "":
		return
	_line = tr(line)
	_line_left = RoadLines.show_time()
	_since_line = 0
	_bubble.queue_redraw()


## The line's bubble, over his marker, its tail pointing down at him; kept
## inside the map.
func _draw_bubble() -> void:
	if _line_left <= 0.0 or _line == "" or _map.traveller.x < 0.0:
		return
	var at := _map.position + _map.offset + _map.traveller * _map.map_size() * _map.zoom
	var font := ThemeDB.fallback_font
	var fs := AccessSettings.text_size(7)
	# One line, or two when it's too wide for the screen (a long language):
	# split at the break nearest the middle.
	var room := size.x - 16.0
	var lines := PackedStringArray([_line])
	if font.get_string_size(_line, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > room:
		lines = split_line(_line)
	var w := 0.0
	for l in lines:
		w = maxf(w, font.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
	w = minf(w + 8.0, size.x - 8.0)
	var h := fs * lines.size() + 2.0 * (lines.size() - 1) + 6.0
	var box := Rect2(Vector2(at.x - w / 2.0, at.y - 12.0 - h), Vector2(w, h))
	box.position.x = clampf(box.position.x, 4.0, maxf(4.0, size.x - w - 4.0))
	box.position.y = maxf(box.position.y, _map.position.y + 2.0)
	var fade := clampf(_line_left / 0.3, 0.0, 1.0)
	var ink := Color(Color("262b44"), fade)
	var paper := Color(Color("f4f4f4"), fade)
	_bubble.draw_rect(box.grow(1.0), ink)
	_bubble.draw_rect(box, paper)
	var tail_x := clampf(at.x, box.position.x + 3.0, box.end.x - 3.0)
	_bubble.draw_colored_polygon(PackedVector2Array([Vector2(tail_x - 3.0, box.end.y), Vector2(tail_x + 3.0, box.end.y), Vector2(at.x, at.y - 6.0)]), paper)
	for k in lines.size():
		_bubble.draw_string(font, (box.position + Vector2(4.0, 3.0 + fs * (k + 1) + 2.0 * k - 1.0)).round(), lines[k], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)


## A line in two halves, broken at the space or apostrophe nearest its middle
## (#634: a long language's mumble); one piece when there's nowhere to break.
static func split_line(text: String) -> PackedStringArray:
	var best := -1
	for i in text.length():
		if text[i] in [" ", "’", "…"] and i > 0 and i < text.length() - 1:
			if best < 0 or absi(i - text.length() / 2) < absi(best - text.length() / 2):
				best = i
	if best < 0:
		return PackedStringArray([text])
	var cut := best + (0 if text[best] == " " else 1)
	return PackedStringArray([text.substr(0, cut).strip_edges(), text.substr(cut).strip_edges()])


## Whether the boat is on the water now: the leg to the next circle (or
## the one he's at) is a sea crossing.
func on_water() -> bool:
	var n := int(_trip.get("circles", 0))
	if n <= 0:
		return false
	return _rough_here(clampi(_target() - 1, 0, n - 1)) == Inn.DECK


## The craft bench on deck (issue #351): the road waits while it's open.
func _open_craft() -> void:
	if _busy:
		return
	for c in get_children():   # not over a card or a land game
		if c is RoadEventCard or c is LandGameRun:
			return
	_busy = true
	var bench := CraftPanel.open(self, tr("On deck.") if on_water() else tr("By the fire."), "deck" if on_water() else "fire")
	bench.closed.connect(func():
		var outcome := bench.outcome
		if outcome == "threat" or outcome == "lost":
			_save.play.journey = {}
			SaveManager.save_local()
			get_tree().change_scene_to_file(Trip.scene_after_sleep(outcome))
			return
		_busy = false
		_refresh())


## The free night where he is: a campfire on land (#783: rough is no longer
## a road night), the deck at sea.
func _on_water_at(i: int) -> bool:
	return _rough_here(i) == Inn.DECK


func _rough_here(i: int) -> String:
	var leg := RoadEvents.leg_at(_trip, i)
	return Inn.DECK if not leg.is_empty() and Travel.water_on(str(leg.from), str(leg.to), int(leg.k), str(leg.get("via", ""))) else RoadNights.CAMPFIRE


## The travelling merchants are heading his way: the rest of the trip on
## their wagon, for free (issue #282).
func _merchants_offer() -> void:
	var card := RoadEventCard.new()
	add_child(card)
	Sound.play("bite")
	card.show_event({"title": tr("The merchants' offer"), "text": tr("Over breakfast, the merchants say they're heading to %s too. There's room on their wagon for the rest of the way.") % _name(_goal())}, [{"text": tr("Ride along"), "ride": true}, {"text": tr("Thanks, but no")}])
	card.chosen.connect(func(choice: Dictionary):
		card.queue_free()
		if choice.get("ride", false):
			_save.play.journey.way = "merchant"
			SaveManager.save_local()
			_refresh()
			_say(tr("Sinoi rides the rest of the way with the merchants."), Color("ffd166"))
		_busy = false, CONNECT_ONE_SHOT)


func _night_words(id: String) -> String:
	match id:
		RoadNights.MERCHANTS:
			return tr("A night of stew and songs with the merchants.")
		RoadNights.CAMPFIRE:
			return tr("A night by the campfire.")
		RoadNights.ROUGH:
			return tr("A night on the road under the stars.")
		Inn.WAGON:
			return tr("A night in a bunk, rocking gently.")
		Inn.DECK:
			return tr("A night on deck under the stars.")
	if id.begins_with(Inn.CAMP):
		return tr("A night in his own camp.")
	return tr("A night at the road inn.")


func _arrive() -> void:
	_busy = true
	var goal := _goal()
	_save.location = goal
	_save.play.journey = {}
	ForwayEscort.done(_save)   # issue #968
	DayLedger.end_trip(_save)   # the map shows the end of trip card
	SaveManager.save_local()
	_t = 0.0
	_at = 0 if goal == str(_trip.from) else int(_trip.circles) + 1
	_place_traveller()
	_say((tr("Sinoi is back in %s.") if goal == str(_trip.from) else tr("Sinoi made it to %s.")) % _name(goal), Color("ffd166"))
	Sound.play("travel")
	# "Made it", then the Play map opens at this same framing, with the place
	# where it is now, and the destination's pop-up zooms up softly (issues
	# #297, #299: no punch-in, Deo: "just the soft zoom up as the pop-up of
	# the destination opens").
	await get_tree().create_timer(ARRIVE_HOLD).timeout
	MapOpening.arrive(_map.zoom, _map.global_position + _map.screen_pos(goal))
	# A short dark fade hides the hand-over (issue #301; Deo: "put up a dark
	# fade to handle it"): the map lifts it once it's in place.
	await ScreenFade.to_dark(self, ARRIVE_FADE)
	get_tree().change_scene_to_file("res://scenes/play_map.tscn")


func _say(text: String, color := Color("c0cbdc"), keep := false) -> void:
	if not keep:
		_clear_note()
	var l := UiParts.paragraph("", 7, color)
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# The footer's width, whatever the window (#828: a width taken from the
	# screen once could be wider than the footer later, and push it off).
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note.add_child(l)


func _clear_note() -> void:
	for c in _note.get_children():
		_note.remove_child(c)
		c.queue_free()


# --- Encounters --------------------------------------------------------------------------------

## Trouble on a guarded trip plays out by itself (issue #1140): a line and on
## he goes, or, when the guards don't hold, a card with what it cost.
func _guarded(e: Dictionary, i: int, day: int, again: bool) -> void:
	if not again:
		Achievements.count(_save, "encounters")
	Factions.meet(_save, Factions.of_event(e))
	if RoadGuards.holds(_save, _way(), e, day, RoadEvents.leg_at(_trip, i)):
		var words := tr("The Forway escort waves off: %s.") if RoadGuards.who(_save, _way(), e).has("forway") else tr("The guards deal with it: %s.")
		_say(words % tr(str(e.get("title", ""))), Color("8fd3ff"))
		_after_circle(i)
		return
	_busy = true
	Sound.scratch()
	var card := RoadEventCard.new()
	add_child(card)
	_resolve(card, RoadGuards.loss(e), tr(str(e.get("title", ""))), i)


func _show_event(e: Dictionary, i: int, again := false) -> void:
	# Trouble scratches the music to a stop; it comes back after (issue #255).
	if RoadEvents.is_good(e):
		Sound.play("bite")
	else:
		Sound.scratch()
	if not again:
		Achievements.count(_save, "encounters")   # Eventful (issue #513)
	var card := RoadEventCard.new()
	add_child(card)
	# An Emerenthy shaken as a torch (issue #967): the Wood People guide him past.
	if RoadEvents.torch_for(str(e.id)) == "pass" and RoadEvents.use_torch(_save):
		_settled()
		SaveManager.save_local()
		card.show_event(e, [])
		card.show_result(tr("Your Emerenthy lights the way: the Wood People guide Sinoi past."), [])
		card.done.connect(func(): _after_circle(i), CONNECT_ONE_SHOT)
		return
	# His standing with Forway, the Blue Wozens and the Cruros (issue #969).
	Factions.meet(_save, Factions.of_event(e))   # the Journal shows them from now on (#983)
	var choices: Array = Factions.dress(_save, e, e.get("choices", []) as Array)
	for k in choices.size():   # a festival's games: once a year (#765)
		if (choices[k] as Dictionary).has("festival") and not Festival.can_play(_save, str(choices[k].festival)):
			choices[k] = (choices[k] as Dictionary).merged({"poor": true})
	var j: Dictionary = _save.play.journey
	if int(j.get("slips", 0)) < int(Skills.senses_danger(_save).slips):
		choices.append({"slip": true})
	# What the guards leave to him (people with something to say) he can still
	# leave to them (issues #279, #282); on the guild's boat, trouble to its crew (#1140).
	if Travel.has_escort(_way()) and not RoadEvents.is_good(e):
		choices.append({"escort": true})
	elif Travel.has_crew(_way()) and RoadGuards.is_trouble(e) and _on_water_at(i):
		choices.append({"crew": true})
	card.show_event(e, choices)
	card.chosen.connect(func(choice: Dictionary): _on_choice(card, e, choice, i))


func _on_choice(card: RoadEventCard, e: Dictionary, choice: Dictionary, i: int) -> void:
	if choice.get("slip", false):
		_save.play.journey.slips = int(_save.play.journey.get("slips", 0)) + 1
		Achievements.count(_save, "slipped")   # Slipped Past (issue #513)
		_settled()
		card.show_result(tr("Sinoi slipped past."), [])
		card.done.connect(func(): _after_circle(i), CONNECT_ONE_SHOT)
		return
	if choice.get("escort", false):
		_settled()
		card.show_result(tr("The escort handled it. Nothing lost."), [])
		card.done.connect(func(): _after_circle(i), CONNECT_ONE_SHOT)
		return
	if choice.get("crew", false):
		var j: Dictionary = _save.play.journey
		if RoadGuards.crew_holds(int(j.get("day", 1)) + int(j.get("walked", 1)) - 1, RoadEvents.leg_at(_trip, i)):
			_settled()
			card.show_result(tr("The crew handled it. Nothing lost."), [])
			card.done.connect(func(): _after_circle(i), CONNECT_ONE_SHOT)
		else:
			_resolve(card, RoadGuards.alone(e), tr("It was too much for the crew."), i)
		return
	if choice.has("festival"):   # a festival's three games (#765)
		card.visible = false
		var fest := FestivalRun.new()
		add_child(fest)
		fest.finished.connect(func(total: int, scores: Array):
			fest.queue_free()
			var got := Festival.finish(_save, str(choice.festival), total, false)   # the card pays it
			var headline := tr("Festival score: %d") % total + ("  " + tr("A new record!") if bool(got.record) else "")
			card.visible = true
			_resolve(card, {"pearls": int(got.prize)} if int(got.prize) > 0 else {}, headline, i))
		fest.start(str(choice.festival), _save)
		return
	if choice.has("play"):
		choice = choice.duplicate()
		choice["play"] = LandGames.road_game(str(choice.play), _save)   # on his Egua (#748)
		card.visible = false
		var escape := LandGameRun.new()
		add_child(escape)
		escape.hold = FightStage.first_time_hold(_save, "land:" + str(choice.play))
		escape.shake = Crafting.shake(_save)   # shaky hands while he craves (issue #435), unless he drank Girdol Tea (#753)
		# Days without Steen make the road's games harder too (issue #435).
		var level := -1.0
		var extra := Steen.difficulty(_save) + Awake.difficulty(_save) + ItanemaCare.difficulty(_save)
		# An Emerenthy shaken as a torch (issue #967): two steps easier.
		var torch := RoadEvents.torch_for(str(e.id)) == "easier" and RoadEvents.use_torch(_save)
		if torch:
			extra -= RoadEvents.torch_ease()
			SaveManager.save_local()
		if extra != 0.0:
			level = clampf(float(LandGames.rules(str(choice.play)).difficulty) + extra, 0.0, 1.0)
		escape.start(str(choice.play), tr(str(e.title)), level, "", "", str(choice.get("hero", "")), Egua.escape_bonus(_save), LandGames.road_tuning(str(choice.play), _save))
		escape.finished.connect(func(won: bool):
			escape.queue_free()
			var headline := tr("Made it!") if won else tr("Didn't make it.")
			if torch:
				headline += " " + tr("Your Emerenthy lit the way.")
			# A Tarukapa Charm (issue #753): a lost Ride the Swell, and it gets him through anyway.
			if not won and str(choice.play) == "ride_the_swell" and Crafting.use_charm(_save, Bags.backpack(_save.play)):
				won = true
				headline = tr("The Tarukapa Charm held: Sinoi made it!")
			if won:   # Road Runner, Every Escape (issue #513)
				Achievements.count(_save, "land_won")
				Achievements.add_to_set(_save, "land_games", str(choice.play))
			Factions.chose(_save, choice, won)   # issue #969
			card.visible = true
			_resolve(card, choice.get("win" if won else "lose", {}), headline, i))
		return
	Factions.chose(_save, choice)   # issue #969
	_resolve(card, choice.get("do", {}), "", i)


func _resolve(card: RoadEventCard, effects: Dictionary, headline: String, i: int) -> void:
	if effects.has("catch"):   # a school's fish come from where the boat is (issue #375)
		effects = effects.duplicate()
		effects["at"] = RoadEvents.near_place(_trip, i)
	if effects.has("legend"):   # pointed to a legend near this road (issue #1090)
		effects = effects.duplicate()
		effects["leg"] = RoadEvents.leg_at(_trip, i)
	var lines := RoadEvents.apply(_save, effects, _rng)
	var extra := 0
	for l in lines:
		if str(l.what) == "days":
			extra += int(l.amount)
		elif str(l.what) == "camp":
			_save.play.journey.camp = str(l.name)
	_settled(extra)
	SaveManager.save_local()
	card.show_result(headline, lines)
	card.done.connect(func(): _after_circle(i, extra), CONNECT_ONE_SHOT)
