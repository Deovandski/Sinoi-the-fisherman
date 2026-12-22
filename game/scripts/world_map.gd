extends Control
## The world map (issue #47; docs/white-paper/09-world-map.md): see where
## Sinoi is, tap a place to see the way there (the fewest circles on the
## Vraki West March travel map) and what it costs, and travel. A new game
## starts at Sanbi; travel costs a flat price per circle, paid in pearls.
## Running out of pearls means a loan, later (issue #49).

const TEST_PEARLS := 50

var _map: MapView
var _status: Label
var _purse: Money
var _title: Label
var _info: Label
var _go: Button
var _selected := ""
var _paper_at := 0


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
	_status = UiParts.small_label()
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_status)
	_purse = Money.new(0, 7)
	top.add_child(_purse)
	# Development help: pearls to try travelling with (catch fish in the
	# fish test to earn real ones).
	var plus := Money.button(tr("+%s (test)"), [TEST_PEARLS], _add_test_pearls, 7)
	plus.custom_minimum_size.y = 13
	top.add_child(plus)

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
	add_child(_map)
	_map.picked.connect(_on_picked)

	# The place panel sits at the bottom and grows upwards to fit what it
	# says; the map ends just above it (issue #115: a fixed 72 px pushed the
	# Travel button off the screen).
	var panel := VBoxContainer.new()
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

	_map.here = _here()
	_map.center_on.call_deferred(_map.here)
	_on_picked("")


## Every card the play map can show at once (#804; Deovandski: "on the world
## map debug screen, show all sinoi and warnings on screen of the world map"),
## to check how they sit together: Sinoi's battery nearly empty, his status
## with every chip (an inn's buff, Steen withdrawal, balls stored with
## Forway), the sharks' danger and Forway's notice. They come from a
## ready-made save built in code ("Behind on Forway and a shark", made worse);
## the player's own save isn't touched. The Warnings button hides them.
func _add_warnings(buttons: Control) -> void:
	var save := DebugSaves.build("debt_both", SaveManager.data)
	save.play["energy"] = 1
	save.play["bar_used"] = TimeKeeper.timehunk_seconds() * 0.5
	save.play["buff"] = "sapphire"
	save.play["steen"] = {"sticks": 0, "without": 99}
	Bank.state(save)["stored"] = 1200.0
	var cards: Array[Control] = []
	var battery := Battery.new()
	battery.card = true
	battery.show_for(save)
	battery.position = Vector2(2, 20)   # under the top bar, his cards stacked, as on the play map (#808)
	add_child(battery)
	cards.append(battery)
	var status := SinoiStatus.new()
	status.column = true
	add_child(status)
	status.position = Vector2(2, 20.0 + battery.get_combined_minimum_size().y + 2.0)
	cards.append(status)
	var danger := DangerBar.new()
	add_child(danger)
	danger.refresh(save)
	danger.place_at(19)   # touching the top bar, side by side (#808), as on the play map
	cards.append(danger)
	var forway := ForwayCard.new()
	add_child(forway)
	forway.refresh(save)
	forway.place_at(19, 4 + DangerBar.W)
	cards.append(forway)
	var fit := func():
		status.refresh(save, size.x - status.position.x - 2.0 * (DangerBar.W + 2.0) - 6.0)
	fit.call_deferred()
	resized.connect(fit)
	var toggle := UiParts.small_button(tr("Warnings"), func(): pass)
	toggle.pressed.connect(func():
		var show := not battery.visible
		for c in cards:
			c.visible = show
		if show:
			fit.call()
			danger.refresh(save)
			forway.refresh(save))
	buttons.add_child(toggle)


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
	var here := _here()
	_status.text = tr("At %s") % tr(here)
	_purse.amount = int(SaveManager.data.get("pearls", 0))
	if id == "":
		_map.trip = {}
		_title.text = tr(here)
		_info.text = _spots_line(here) + "\n" + tr("Tap a place to see the way there.")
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
