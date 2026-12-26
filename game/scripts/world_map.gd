extends Control
## The world map (issue #47; docs/white-paper/09-world-map.md): see where
## Sinoi is, tap a place to see the way there (the fewest circles on the
## Vraki West March travel map) and what it costs, and travel. A new game
## starts at Sanbi; travel costs a flat price per circle, paid in pearls.
## Running out of pearls means a loan, later (issue #49).
##
## Every road's odds are in Vraki Atlas's Danger panel (Deovandski, 2026-12-26:
## "remove some of those things on the sinoi debug menu because it will be on
## the atlas"). The Atlas has no circles where no road goes, so the way on to
## Aldemeri keeps its odds here: a dot on each of its circles with the chance of
## anything happening there this season, in %, and tapping one tells its danger
## and its likeliest events (RoadEvents.odds(), what the road rolls with).

const TEST_PEARLS := 50

var _map: MapView
var _status: Label
var _purse: Money
var _title: Label
var _info: Label
var _go: Button
var _selected := ""
var _paper_at := 0
var _circles: Array = []     # the circles off the roads: {"at", "trip", "i", "from", "to", "n", "odds"}
## The performance counter always shows here, over the quests and the warnings
## (FpsGraph; Deovandski, 2026-12-25: "also show the performance mode always and
## a quest box with Different type of quests on it So that it debugs properly").
var shows_performance := true
var _battery: Battery
var _chips: SinoiStatus
var _quests: QuestTracker
var _panel: Control
var _danger: DangerBar
var _forway: ForwayCard
const ODDS_COLOR := Color("feae34")


func _ready() -> void:
	theme = UiTheme.build()
	var bg := ColorRect.new()
	bg.color = Color("0d1b2a")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	var top := HBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 2
	top.offset_right = -2
	top.offset_top = 2
	top.offset_bottom = 16
	top.add_theme_constant_override("separation", 4)
	add_child(top)
	top.add_child(UiParts.back_button(tr("< Back"), func(): get_tree().change_scene_to_file("res://scenes/debug.tscn")))
	# Sinoi's battery by the way back, as on the play map (_add_warnings fills it).
	_battery = Battery.new()
	_battery.card = true
	_battery.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(_battery)
	_status = UiParts.small_label()
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_status)
	_purse = Money.new(0, 7)
	top.add_child(_purse)

	# Every map paper, to flip through (#660; Deovandski: "On the World map
	# debug screen give me the option to switch between all different world
	# maps available"). A preview: the save's own skin doesn't change.
	var paper := UiParts.small_button(_paper_name(""), func(): pass)
	paper.pressed.connect(func():
		_paper_at = (_paper_at + 1) % MapView.PAPERS.size()
		var kind: String = MapView.PAPERS[_paper_at]
		_map.set_paper(kind)
		paper.text = _paper_name(kind))

	_map = MapView.new()
	_map.set_anchors_preset(Control.PRESET_FULL_RECT)
	_map.offset_top = 19
	_map.offset_bottom = -74
	top.resized.connect(func(): _map.offset_top = maxf(18.0, top.position.y + top.size.y + 1.0))
	add_child(_map)
	_map.picked.connect(_on_picked)
	_map.mark_picked.connect(_on_mark)

	# The place panel sits at the bottom and grows upwards to fit what it
	# says; the map ends just above it (issue #115: a fixed 72 px pushed the
	# Travel button off the screen).
	var panel := VBoxContainer.new()
	_panel = panel
	panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.offset_top = -2
	panel.offset_bottom = -2
	panel.offset_left = 4
	panel.offset_right = -4
	panel.add_theme_constant_override("separation", 1)
	add_child(panel)
	panel.resized.connect(func(): _map.offset_bottom = -(panel.size.y + 4.0))
	_title = UiParts.small_label(Color("ffd166"))
	_title.add_theme_font_size_override("font_size", 9)
	panel.add_child(_title)
	_info = UiParts.paragraph("", 7, Color("c9dbe4"))
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(_info)
	_go = Button.new()
	_go.focus_mode = Control.FOCUS_NONE
	_go.custom_minimum_size.y = 18
	_go.pressed.connect(_travel)
	panel.add_child(_go)
	# The paper switcher and the Warnings button sit in the footer (#808;
	# Deovandski: "On the world map debug screen move the map and warnings
	# buttons to the footer"), so the map's top corners are the play map's.
	var tools := UiParts.flow_row(3)
	tools.add_child(paper)
	panel.add_child(tools)
	_add_warnings(tools)
	# Development help: pearls to try travelling with (catch fish in the
	# fish test to earn real ones). In the footer: the top bar holds the battery.
	var plus := Money.button(tr("+%s (test)"), [TEST_PEARLS], _add_test_pearls, 7)
	plus.custom_minimum_size.y = 13
	tools.add_child(plus)
	_mark_off_road()

	_map.here = _here()
	_map.center_on.call_deferred(_map.here)
	_on_picked("")


## Every card the play map can show at once (#804; Deovandski: "on the world
## map debug screen, show all sinoi and warnings on screen of the world map"),
## to check how they sit together: Sinoi's battery nearly empty, his status
## with every chip (an inn's buff, Steen withdrawal, balls stored with
## Forway), and the whole stack at the top right (TopRight): the performance
## counter, a quest of each kind, the sharks' danger and Forway's notice. They
## come from a ready-made save built in code ("Behind on Forway and a shark",
## made worse); the player's own save isn't touched. The Warnings button hides
## the warnings; the counter and the quests stay.
func _add_warnings(buttons: Control) -> void:
	var save := DebugSaves.build("debt_both", SaveManager.data)
	save.play["energy"] = 1
	save.play["bar_used"] = TimeKeeper.timehunk_seconds() * 0.5
	save.play["buff"] = "sapphire"
	save.play["steen"] = {"sticks": 0, "without": 99}
	Bank.state(save)["stored"] = 1200.0
	var cards: Array[Control] = []
	_battery.show_for(save)
	var status := SinoiStatus.new()
	status.column = true
	add_child(status)
	cards.append(status)
	_chips = status
	_quests = QuestTracker.new()
	add_child(_quests)
	_quests.refresh(Quests.one_of_each(save))
	_danger = DangerBar.new()
	add_child(_danger)
	_danger.refresh(save)
	cards.append(_danger)
	_forway = ForwayCard.new()
	add_child(_forway)
	_forway.refresh(save)
	cards.append(_forway)
	var fit := func():
		status.refresh(save, size.x - QuestTracker.WIDTH_LARGE - 8.0)
	fit.call_deferred()
	resized.connect(fit)
	var toggle := UiParts.small_button(tr("Warnings"), func(): pass)
	toggle.pressed.connect(func():
		var show := not status.visible
		for c in cards:
			c.visible = show
		if show:
			fit.call()
			_danger.refresh(save)
			_forway.refresh(save))
	buttons.add_child(toggle)


func _process(_delta: float) -> void:
	if _quests == null or _map == null:
		return
	_chips.position = Vector2(2, _map.offset_top + 1.0)   # under the header, as on the play map (#808)
	# On a wide screen the tall panel leaves the cards their column, so they
	# stack as on the play map, whose footer is lower.
	var wide := ScreenFit.landscape(size)
	var aside := DangerBar.W + 8.0 if wide else 4.0
	if is_layout_rtl():   # its offsets are mirrored, the cards aren't
		_panel.offset_left = aside
	else:
		_panel.offset_right = -aside
	var bottom := size.y if wide else _map.position.y + _map.size.y
	var taken := TopRight.place(self, _map.offset_top, [_quests, [_danger, _forway]], 0.0, bottom - 2.0)
	_map.clear_zoom(Rect2(taken.position - _map.position, taken.size))


## Where the performance counter goes: right below the header (FpsGraph).
func counter_spot(box: Vector2) -> Vector2:
	return TopRight.at(self, _map.offset_top if _map != null else 18.0, box)


## A map paper's name, from the tailor's styles (the plain map's for "").
func _paper_name(kind: String) -> String:
	for st in Styles.all():
		if str(st.kind) == "map_paper" and str(st.get("paper", "")) == kind:
			return tr(str(st.name))
	return kind


func _here() -> String:
	var at := str(SaveManager.data.get("location", Travel.start()))
	return at if not Travel.place(at).is_empty() else Travel.start()


func _on_picked(id: String) -> void:
	_selected = id
	_map.mark_selected = -1
	var here := _here()
	_status.text = tr("At %s") % tr(here)
	_purse.amount = int(SaveManager.data.get("pearls", 0))
	if id == "":
		_map.trip = {}
		_title.text = tr(here)
		_info.text = _spots_line(here) + "\n" + tr("Tap a place to see the way there.") + " " + tr("Tap a circle for its odds.")
		_go.visible = false
		return
	var place := Travel.place(id)
	_title.text = tr(str(place.get("name", id)))
	_go.visible = true
	if id == here:
		_map.trip = {}
		_info.text = _water_line(place) + "\n" + _spots_line(id)
		Money.plain(_go, tr("You are here"))
		_go.disabled = true
		return
	if Travel.off_limits(id):
		_map.trip = {}
		# A land past the map's edge (#1002) has no water of its own: which way it lies instead.
		_info.text = (Travel.edge_text(id) if Travel.is_edge(id) else _water_line(place)) + "\n" + Travel.off_limits_text(id)
		Money.plain(_go, tr("Can't go there"))
		_go.disabled = true
		return
	var trip := Travel.find(here, id)
	_map.trip = trip
	if trip.is_empty():
		_info.text = _water_line(place) + "\n" + tr("No road or sea lane leads there.")
		Money.plain(_go, tr("Can't go there"))
		_go.disabled = true
		return
	var stops := [tr(here)]
	for leg in trip.legs:
		stops.append(tr(str(leg.to)))
	var cost := Travel.price(trip)
	_info.text = "%s\n%s\n%s" % [
		tr_n("%d circle", "%d circles", int(trip.circles)) % int(trip.circles) + "  " + " > ".join(stops),
		_water_line(place), _spots_line(id)]
	var pearls := int(SaveManager.data.get("pearls", 0))
	_go.disabled = pearls < cost
	if pearls >= cost:
		Money.relabel(_go, tr("Travel: %s"), [cost])
	else:
		Money.relabel(_go, tr("Need %s (you have %s)"), [cost, pearls])
	_go.queue_redraw()


func _water_line(place: Dictionary) -> String:
	return tr("Water: %s") % tr(str(place.get("water", "")))


func _spots_line(id: String) -> String:
	var names := []
	for f in Travel.fishing(id):
		names.append(Travel.fishing_name(f))
	return tr("Fishing: %s") % ", ".join(names) if not names.is_empty() else tr("No fishing spot here yet")


func _travel() -> void:
	var result := Travel.go(SaveManager.data, _selected)
	if result.ok:
		SaveManager.save_local()
		_map.here = _selected
		_map.center_on(_selected)
	_on_picked(_selected)


func _add_test_pearls() -> void:
	SaveManager.data.pearls = int(SaveManager.data.get("pearls", 0)) + TEST_PEARLS
	SaveManager.save_local()
	_on_picked(_selected)


# --- The odds where no road goes --------------------------------------------------------------

## A mark on every circle past the end of the roads, with its odds this season.
## Each road is a one-leg trip: a circle's odds are the same either way along it.
func _mark_off_road() -> void:
	var season := Seasons.now(SaveManager.data)
	var marks := []
	for r in Travel.routes():
		var off: Array = r.get("off_road", [])
		var via := str(r.get("via", ""))
		var n := int(r.circles)
		var dots := Travel.circles(str(r.from), str(r.to), via)
		if off.size() != n or dots.size() != n:
			continue
		var trip := {"legs": [{"from": str(r.from), "to": str(r.to), "via": via, "circles": n}], "circles": n, "to": str(r.to)}
		for k in n:
			if int(off[k]) != 1:
				continue
			var odds := RoadEvents.odds(season, trip, k)
			_circles.append({"trip": trip, "i": k, "from": str(r.from), "to": str(r.to), "n": n, "odds": odds})
			marks.append({"at": dots[k].at, "color": ODDS_COLOR, "text": percent(odds.any)})
	_map.marks = marks


## A share in %: "12", "2.4", "0.3", "0".
static func percent(v: float) -> String:
	var p := v * 100.0
	return "%d" % roundi(p) if p >= 10.0 or p <= 0.0 else "%.1f" % p


## A circle was tapped: its road, its ground on the lore map and its odds.
func _on_mark(k: int) -> void:
	if k < 0 or k >= _circles.size():
		return
	_map.mark_selected = k
	var c: Dictionary = _circles[k]
	var o: Dictionary = c.odds
	var spot := RoadEvents.spot_at(c.trip, int(c.i))
	_title.text = tr("Circle %d of %d, %s to %s") % [int(c.i) + 1, int(c.n), tr(str(c.from)), tr(str(c.to))]
	var danger: Array = spot.get("danger", [1, 1])
	var ids := (o.events as Dictionary).keys()
	ids.sort_custom(func(a, b): return float(o.events[a]) > float(o.events[b]))
	var top := ids.slice(0, 3).map(func(id): return "%s %s%%" % [tr(str(RoadEvents.event(str(id)).get("title", id))), percent(o.events[id])])
	_info.text = "\n".join([
		tr("Bandits %d, nature %d, Hash band %d") % [int(danger[0]), int(danger[1]), int(spot.get("hash", 5))],
		tr("In %s: anything %s%%, an encounter %s%%, a sign %s%%, a legend %s%%, a find %s%%") % [Seasons.label(Seasons.now(SaveManager.data)),
			percent(o.any), percent(o.encounter), percent(o.omen), percent(o.legend), percent(o.forage)],
		tr("Likeliest: %s") % ", ".join(top) if not top.is_empty() else tr("No road event can happen here.")])
	_map.trip = {}
	_go.visible = false
