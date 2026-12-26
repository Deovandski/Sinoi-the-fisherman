extends Control
## The world map (issue #47; docs/white-paper/09-world-map.md): see where
## Sinoi is, tap a place to see the way there (the fewest circles on the
## Vraki West March travel map) and what it costs, and travel. A new game
## starts at Sanbi; travel costs a flat price per circle, paid in pearls.
## Running out of pearls means a loan, later (issue #49).
##
## The road's odds (Deovandski, 2026-12-22: "On the world map debug screen,
## have the circles show the odds of a given event happening"): a dot on every
## circle of every road, coloured from grey (never) through green (the least
## likely) and yellow to red (the likeliest circle on the map), with the chance in % over it when
## zoomed in enough. The picker in the footer says which odds: anything at
## all, an encounter, a sign, word of a legend, a roadside find, or one road
## event (grouped by kind, as in Debug › Road events); the season button
## picks the season they're for (today's to start). Tapping a circle tells
## its road, its danger and Hash band, and its likeliest events. The odds come
## from RoadEvents.odds(), the same chances and weights the road rolls with.

const TEST_PEARLS := 50

var _map: MapView
var _status: Label
var _purse: Money
var _title: Label
var _info: Label
var _go: Button
var _selected := ""
var _paper_at := 0
var _season := ""
var _odds_key := "any"       # what the circles show: "off", "any", "encounter", "omen", "legend", "forage" or an event id
var _circles: Array = []     # every road's circles: {"at", "trip", "i", "from", "to", "region", "k", "n"}
var _odds_cache := {}        # season -> [RoadEvents.odds() of each circle]
var _season_button: Button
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
const ODDS_NONE := Color("575757")
const ODDS_LOW := Color("63c74d")
const ODDS_MID := Color("feae34")
const ODDS_HIGH := Color("e43b44")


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
	panel.add_child(_odds_picker())
	var tools := UiParts.flow_row(3)
	tools.add_child(paper)
	panel.add_child(tools)
	_add_warnings(tools)
	# Development help: pearls to try travelling with (catch fish in the
	# fish test to earn real ones). In the footer: the top bar holds the battery.
	var plus := Money.button(tr("+%s (test)"), [TEST_PEARLS], _add_test_pearls, 7)
	plus.custom_minimum_size.y = 13
	tools.add_child(plus)
	_season = Seasons.now(SaveManager.data)
	_season_button = UiParts.small_button("", func():
		_season = Seasons.ALL[(Seasons.ALL.find(_season) + 1) % Seasons.ALL.size()]
		_refresh_marks()
		if _map.mark_selected >= 0:
			_on_mark(_map.mark_selected))
	tools.add_child(_season_button)
	_build_circles()
	_refresh_marks()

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


# --- The road's odds on the circles -----------------------------------------------------------

## The footer's picker of what the circles show: nothing, the kinds of thing
## a circle can bring, then each road event under its kind.
func _odds_picker() -> OptionButton:
	var p := UiParts.picker(PackedStringArray(), func(_i: int): pass)
	var add := func(label: String, key: String):
		p.add_item(label)
		p.set_item_metadata(p.item_count - 1, key)
	add.call(tr("Odds: off"), "off")
	add.call(tr("Odds: anything happens"), "any")
	add.call(tr("Odds: an encounter"), "encounter")
	add.call(tr("Odds: a sign"), "omen")
	add.call(tr("Odds: word of a legend"), "legend")
	add.call(tr("Odds: a roadside find"), "forage")
	for g in RoadEvents.groups():
		p.add_separator(str(g.name))
		for e in g.events:
			p.add_icon_item(RoadEventStatus.light(str(e.id)), tr(str(e.title)))
			p.set_item_metadata(p.item_count - 1, str(e.id))
	p.select(1)
	p.item_selected.connect(func(i: int):
		_odds_key = str(p.get_item_metadata(i))
		_refresh_marks()
		if _map.mark_selected >= 0:
			_on_mark(_map.mark_selected))
	return p


## Every circle of every road that has its circles on the map, each as a
## one-leg trip of that road (a circle's odds are the same either way along it).
func _build_circles() -> void:
	_circles.clear()
	for r in Travel.routes():
		var via := str(r.get("via", ""))
		var n := int(r.circles)
		var dots := Travel.circles(str(r.from), str(r.to), via)
		if dots.size() != n:
			continue
		var trip := {"legs": [{"from": str(r.from), "to": str(r.to), "via": via, "circles": n}], "circles": n, "to": str(r.to)}
		for k in n:
			_circles.append({"at": dots[k].at, "trip": trip, "i": k, "from": str(r.from), "to": str(r.to), "region": str(r.get("region", "")), "k": k, "n": n})


## Each circle's odds in `season`, worked out once a season.
func _odds(season: String) -> Array:
	if not _odds_cache.has(season):
		_odds_cache[season] = _circles.map(func(c): return RoadEvents.odds(season, c.trip, int(c.i)))
	return _odds_cache[season]


## The share the picker asks for in odds `o`.
func _value(o: Dictionary) -> float:
	if ["any", "encounter", "omen", "legend", "forage"].has(_odds_key):
		return float(o.get(_odds_key, 0.0))
	return float((o.events as Dictionary).get(_odds_key, 0.0))


## A share as the circles show it, in %: "12", "2.4", "0.3"; "" for never.
static func percent(v: float) -> String:
	if v <= 0.0:
		return ""
	var p := v * 100.0
	return "%d" % roundi(p) if p >= 10.0 else ("%.1f" % p)


## Grey for never, then green (the least likely circle that has a chance)
## to yellow to red (the likeliest), so close odds still read apart.
static func heat(v: float, least: float, most: float) -> Color:
	if v <= 0.0 or most <= 0.0:
		return ODDS_NONE
	var t := clampf((v - least) / (most - least), 0.0, 1.0) if most > least else 1.0
	return ODDS_LOW.lerp(ODDS_MID, t * 2.0) if t < 0.5 else ODDS_MID.lerp(ODDS_HIGH, (t - 0.5) * 2.0)


func _refresh_marks() -> void:
	_season_button.text = tr("Season: %s") % Seasons.label(_season)
	if _odds_key == "off":
		_map.marks = []
		_map.mark_selected = -1
		return
	var all := _odds(_season)
	var most := 0.0
	var least := INF
	for o in all:
		var v := _value(o)
		most = maxf(most, v)
		if v > 0.0:
			least = minf(least, v)
	var out := []
	for k in _circles.size():
		var v := _value(all[k])
		out.append({"at": _circles[k].at, "color": heat(v, least, most), "text": percent(v)})
	_map.marks = out


## A circle was tapped: its road, its ground on the lore map and its odds.
func _on_mark(k: int) -> void:
	if k < 0 or k >= _circles.size() or _odds_key == "off":
		return
	_map.mark_selected = k
	var c: Dictionary = _circles[k]
	var o: Dictionary = _odds(_season)[k]
	var spot := RoadEvents.spot_at(c.trip, int(c.i))
	_title.text = tr("Circle %d of %d, %s to %s") % [int(c.k) + 1, int(c.n), tr(str(c.from)), tr(str(c.to))]
	var lines := PackedStringArray()
	var ground := tr(str(c.region))
	var danger: Array = spot.get("danger", [])
	if danger.size() >= 2:
		ground += " · " + tr("Bandits %d, nature %d, Hash band %d") % [int(danger[0]), int(danger[1]), int(spot.get("hash", 5))]
	lines.append(ground)
	lines.append(tr("In %s: anything %s%%, an encounter %s%%, a sign %s%%, a legend %s%%, a find %s%%") % [Seasons.label(_season),
		_shown(o.any), _shown(o.encounter), _shown(o.omen), _shown(o.legend), _shown(o.forage)])
	if not ["any", "encounter", "omen", "legend", "forage"].has(_odds_key):
		lines.append(tr("%s: %s%%") % [tr(str(RoadEvents.event(_odds_key).get("title", _odds_key))), _shown(float((o.events as Dictionary).get(_odds_key, 0.0)))])
	var ids := (o.events as Dictionary).keys()
	ids.sort_custom(func(a, b): return float(o.events[a]) > float(o.events[b]))
	var top := []
	for id in ids.slice(0, 3):
		top.append("%s %s%%" % [tr(str(RoadEvents.event(str(id)).get("title", id))), _shown(float(o.events[id]))])
	lines.append(tr("Likeliest: %s") % ", ".join(top) if not top.is_empty() else tr("No road event can happen here."))
	_info.text = "\n".join(lines)
	_map.trip = {}
	_go.visible = false


static func _shown(v: float) -> String:
	var p := percent(v)
	return p if p != "" else "0"
