extends Control
## Debug › Road events (issue #261; Deovandski, 2026-12-04: "Add a
## debug menu to test those random events"). Pick any road event (or a night
## on the road) and play its card as the road does, land games included. What
## it costs or gives lands on a copy of the save, so nothing real changes.
## The line under the picker says where the event happens, its kind, the
## season it's likelier in, and the West March row it comes from.

var _ids: Array = []       # event ids, then "night"
var _index := 0
var _info: Label
var _said: Label
var _copy := {}
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	theme = UiTheme.build()
	var bg := ColorRect.new()
	bg.color = Color("0d1b2a")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var names := PackedStringArray()
	for e in RoadEvents.config().get("events", []):
		_ids.append(str(e.id))
		names.append(tr(str(e.title)))
	_ids.append("night")
	names.append(tr("A night on a main road"))

	var top := HBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 2
	top.offset_right = -2
	top.offset_top = 2
	top.offset_bottom = 16
	top.add_theme_constant_override("separation", 2)
	add_child(top)
	top.add_child(UiParts.back_button(tr("< Back"), func(): get_tree().change_scene_to_file("res://scenes/debug.tscn")))
	var picker := UiParts.picker(names, func(i: int): _index = i; _describe())
	picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(picker)
	var play := Button.new()
	play.text = tr("Play")
	play.focus_mode = Control.FOCUS_NONE
	play.add_theme_font_size_override("font_size", 7)
	play.pressed.connect(_play)
	top.add_child(play)

	_info = UiParts.paragraph("", 7, Color("c0cbdc"))
	_info.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_info.offset_left = 4
	_info.offset_right = -4
	_info.offset_top = 19
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_info)
	# A long event name wraps the picker to two lines (issue #346): the
	# description starts under it.
	top.resized.connect(func(): _info.offset_top = maxf(19.0, top.position.y + top.size.y + 3.0))
	_said = UiParts.paragraph("", 7, Color("ffd166"))
	_said.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_said.offset_left = 4
	_said.offset_right = -4
	_said.offset_top = -30
	_said.offset_bottom = -4
	_said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_said.text = tr("Nothing here touches your real save.")
	add_child(_said)
	_describe()


## Back closes an open card first (it can't be closed on the road).
func go_back() -> bool:
	for c in get_children():
		if c is RoadEventCard or c is LandGameRun:
			c.queue_free()
			Sound.unscratch()
			return true
	return false


func _describe() -> void:
	var id := str(_ids[_index])
	if id == "night":
		_info.text = tr("The card Sinoi gets at every circle: a road inn, a campfire on a main road, or sleeping rough.")
		return
	var e := RoadEvents.event(id)
	# Placed by the World Lore (#999): its entries, lands and towns; else its regions.
	var regions := (RoadEvents.lore_where(e) if RoadEvents.grounded(e) else e.get("regions", []) as Array).map(func(r): return tr(str(r)))
	var likelier := []
	for season in Seasons.ALL:
		if RoadEvents.weight(e, season) > 1.0:
			likelier.append(Seasons.label(season))
	var lines := PackedStringArray([
		tr("Where: %s") % ", ".join(regions),
		tr("Kind: %s") % str(e.get("kind", "")) + (" · " + tr("good") if RoadEvents.is_good(e) else " · " + tr("trouble")),
	])
	if not likelier.is_empty():
		lines.append(tr("Likelier in: %s") % ", ".join(likelier))
	lines.append(tr("From: %s") % str(e.get("source", "")))
	_info.text = "\n".join(lines)


func _play() -> void:
	go_back()
	_copy = SaveManager.data.duplicate(true)
	_rng.randomize()
	var id := str(_ids[_index])
	var card := RoadEventCard.new()
	add_child(card)
	if id == "night":
		var trip := Travel.find("Sanbi", "Forway")
		var choices := []
		for o in RoadNights.options(trip, 0, "merchants", SaveManager.data, "private"):
			choices.append(JourneyScreen.night_choice(o, SaveManager.data))
		choices.append(Grill.craft_choice())   # the fire's Craft tile (#783)
		card.show_event({"title": tr("Night falls"), "text": tr("Where does Sinoi sleep tonight?")}, choices)
		card.chosen.connect(func(choice: Dictionary):
			card.queue_free()
			_said.text = tr("Picked: %s") % str(choice.text)
			if Grill.is_fire(str(choice.id)):
				grill(), CONNECT_ONE_SHOT)
		return
	var e := RoadEvents.event(id)
	var choices: Array = (e.get("choices", []) as Array).duplicate()
	choices.append({"slip": true})
	if not RoadEvents.is_good(e):
		Sound.scratch()   # as on the road (issue #255)
	card.show_event(e, choices)
	card.done.connect(Sound.unscratch, CONNECT_ONE_SHOT)
	card.chosen.connect(func(choice: Dictionary): _on_choice(card, e, choice), CONNECT_ONE_SHOT)


## By a fire: the grill's card and Grill the Fish (issue #430), on the
## copy (with a Karkoi and a Sanbi in its backpack if it has nothing to grill).
func grill() -> void:
	go_back()
	if _copy.is_empty():
		_copy = SaveManager.data.duplicate(true)
	if Grill.choices(_copy).is_empty():
		var bag := Bags.backpack(_copy.play)
		for id in ["karkoi", "sanbi"]:
			bag.add_to_hand(id, 0, {"fish": id})
		_copy.play.backpack = bag.to_dict()
	var card := RoadEventCard.new()
	add_child(card)
	JourneyScreen.grill_offer(card, _copy)
	card.chosen.connect(func(choice: Dictionary):
		if not choice.has("fish"):
			card.queue_free()
			return
		card.visible = false
		var run := LandGameRun.new()
		add_child(run)
		var view := GrillView.attach(run)
		run.start(Grill.GAME)
		run.finished.connect(func(won: bool):
			view.burnt = not won
			var bars := Grill.eat(_copy, str(choice.fish), won)
			await get_tree().create_timer(1.0).timeout
			run.queue_free()
			card.visible = true
			card.show_result(tr("Made it!") if won else tr("Didn't make it."), [])
			_said.text = tr("Wake with %d%% more energy.") % Battery.share(maxi(bars, 0), _copy)), CONNECT_ONE_SHOT)


func _on_choice(card: RoadEventCard, e: Dictionary, choice: Dictionary) -> void:
	if choice.get("slip", false):
		card.show_result(tr("Sinoi slipped past."), [])
		return
	if choice.has("play"):
		card.visible = false
		var run := LandGameRun.new()
		add_child(run)
		run.start(str(choice.play), tr(str(e.title)))
		run.finished.connect(func(won: bool):
			run.queue_free()
			card.visible = true
			card.show_result(tr("Made it!") if won else tr("Didn't make it."), RoadEvents.apply(_copy, choice.get("win" if won else "lose", {}), _rng)))
		return
	card.show_result("", RoadEvents.apply(_copy, choice.get("do", {}), _rng))
