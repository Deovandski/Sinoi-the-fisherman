extends Control
## A fishing trip (issue #59; docs/white-paper/10-main-loop.md). Sinoi fishes
## the spot picked on the Play map. The Time Keeper is the clock (issue #467):
## its watch sits at the top right of the scene, and it runs while he waits
## for a bite and while the fight box is played; each timehunk of that uses
## one energy bar (the bars stand behind him, on the left; the top one empties
## as he fishes). Crossing Monnalow is sunset (the night's harder fish from the
## next bite), crossing Sunnalow sunrise, a new day. A fish has no time limit:
## it gets away when its meter runs dry, or when his last bar does. A catch can
## be kept, and packed into the backpack, or thrown back. When the bars are
## gone the trip is over: the market at the place (issue #60), then Sinoi
## sleeps (energy back, a new day).
##
## The rules live in scripts/map/trip.gd; this screen only plays them.

const STAGE_TOP := 18.0
## Where the scene starts: STAGE_TOP, or lower when the top bar wraps.
var _stage_top := STAGE_TOP
var _below_top: Array[Control] = []   # what sits on the scene's top edge

var _save: Dictionary
var _trip: Dictionary
var _night := false
var _fight: FishFight
## A fish too heavy for the rod just snapped the line (issue #45).
var _snapped := false
var _snapped_last := false
## Gear wear (issue #950): how long this fight has run, and what broke in it.
var _fight_secs := 0.0
var _broken: Array = []
var _broke_card := false
var _bag: Backpack
var _streak := 0
var _caught := 0
var _over := false
var _catch := {}        # the fish in the catch dialog
## A net's haul, all kept at once (issue #349): [catch data].
var _haul: Array = []
## The True King's gift is being landed (issue #690): a sure Prime Sanbi.
var _king_gift := false
## The net is out instead of the rod (issue #349): only from a boat.
var _net_on := false
var _net_button: Button
## The leather bag's balls went straight into the purse: nothing to pack.
var _purse_only := false
var _rng := RandomNumberGenerator.new()

var _sky: WeatherOverlay
var _clock := FightClock.new()   # so a frozen frame can't eat his time (issue #449)
var _wait_left := -1.0           # seconds until the bite (issue #467)
## Watch the float (issue #674): the bite waits in the fight box for a tap or
## A; a miss shows for a moment before the next wait.
var _float_watch: BiteWatch
var _water_read: WaterRead      # Read the Water before the first cast at a spot each day (#740)
var _read_ease := 0.0           # a good read: the next fish's first section is this much easier
var _net_spread := 0.0          # the cast net's widest spread that landed fish (#737)
var _line_button: Button        # Set or run a line here, from a boat (#737)
var _bait_button: Button        # the bait on the hook, and picking another (#938)
var _line_hooks: Array = []     # the line's hooks while it's run: {"keep", "fish"}
var _line_kept: Array = []      # the hooks kept, once it's in
var _slip_left := -1.0
var _watch: TimeKeeperWatch
var _watch_box: Control
var _watch_name: Label
## Landscape (issue #552): the big watch, alone in the right column, its name under it.
var _side_watch: TimeKeeperWatch
var _side_box: Control
var _side_name: Label
var _chips_box: Control
var _sense_row: Control
var _tracker: QuestTracker   # the quests he tracks, at the top right (#826, TopRight)
var _stack := Rect2()        # what's at the top right, right below the header
var _counter := Vector2.ZERO # the performance counter's room in it
## The chips' narrowest, and the room a full row of them takes (a group icon
## and six fish chips), below which the Fish sense row moves under them (#672).
const CHIPS_MIN := 84.0
const CHIPS_ROW := 112.0
var _placing_tracker := false
var _names_tall := ""   # the names didn't fit above the Time Keeper for this (_names_key)
var _status_card: Control   # Sinoi's status, when it shows (#859: the quests' names stay clear of it)
var _left_w := 0.0   # landscape (#552): the scene's column, left of the fight box; 0 in portrait
## The scene's tints on the way through sunset and sunrise (issue #467).
var _scene: FishingScene
var _stage: FightStage
var _dialog: CatchDialog
var _over_actions: Array = []   # what each button of the out-of-energy card does (#802)
var _standing_by := false       # the out-of-energy card closed with no energy: he stands, time passes (#818)
var _stand_button: Button       # over the fight box while he stands by: the card again
var _snack_at := 0              # the snacks' reel stays on the kind he was eating (#818)
var _pack: PackOverlay
var _title: Label
var _bag_button: Button
var _eat_button: Button


func _ready() -> void:
	theme = UiTheme.build()
	_rng.randomize()
	_save = SaveManager.data
	_trip = _save.play.get("trip", {})
	if _trip.is_empty():
		_leave.call_deferred()
		return
	_night = TimeKeeper.is_night(_save)   # the Time Keeper's (issue #467)
	_bag = Bags.backpack(_save.play)

	_scene = FishingScene.new()
	_scene.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scene.scene_top = STAGE_TOP
	_scene.switchable = false
	# An inn can wake him with more than full (issue #126).
	_scene.energy_max = maxi(Skills.max_energy(_save), int(_save.play.get("energy", 0)))
	_scene.wait_moment = Steen.moment(_save)
	add_child(_scene)
	# The weather over the water (issue #145), stopping above the fight box.
	_sky = WeatherOverlay.new()
	_sky.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_sky)
	_stage = FightStage.new()
	_stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage.offset_top = STAGE_TOP
	_stage.changed.connect(_on_changed)
	_stage.ticked.connect(_on_ticked)
	add_child(_stage)
	_scene.stage = _stage
	_float_watch = BiteWatch.new()
	_stage.box_view().add_child(_float_watch)
	_float_watch.nibble_tapped.connect(_on_nibble)
	_float_watch.hooked.connect(_on_hooked)
	_float_watch.missed.connect(_on_missed)
	_water_read = WaterRead.new()
	_stage.box_view().add_child(_water_read)
	_water_read.landed.connect(_on_cast)
	_water_read.chose.connect(_on_water_read)
	_water_read.skipped.connect(_on_water_skipped)
	_sky.kind = _weather()
	_sky.always = SpotCatalog.spot(str(_trip.get("spot", ""))).get("always", [])   # Endlessfog's fog (#838)
	_scene.weather = _sky.kind
	_stage.fog = _foggy()   # fog dims the fight box's edges (#741)
	_sky.offset_top = STAGE_TOP
	_sky.bottom_from = func() -> float: return size.y if _stage.beside else _stage.meter_top() - 2.0
	_scene.season = Seasons.now(_save)   # the backgrounds follow the seasons (issue #154)
	_stage.season = _scene.season        # and so does the fight box (issue #173)
	_scene.set_spot(str(_trip.get("spot", "")))
	# No place name on the scene: the header names it (#672; Deovandski: "I
	# think it is the scenario name which you can hide as the location appears
	# on the header").
	_scene.show_name = false
	_trip_music()
	# Until the night art exists (issue #48), the scene is tinted, by the clock (#834).
	_scene.modulate = FishingScene.tint_at(TimeKeeper.minute(_save), _weather())

	var top := HBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 2
	top.offset_right = -2
	top.offset_top = 2
	top.offset_bottom = 15
	top.add_theme_constant_override("separation", 4)
	add_child(top)
	top.add_child(UiParts.back_button(tr("< Map"), _leave))
	_title = UiParts.small_label(Color("d7e6ec"))
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_title)
	# No loan sharks' danger here: their screen and card live on the world
	# map only (issue #429: "hide the loan shark screen during gameplay").
	# The net (issue #349; Deovandski: boats only): rod or net, from a boat.
	if not _net().is_empty() and _from_boat():
		# It says what he casts: the rod, or the net (gold).
		_net_button = UiParts.small_button(tr("Rod"), _toggle_net)
		_net_button.toggle_mode = true
		top.add_child(_net_button)
		Explain.attach(_net_button, func() -> Dictionary: return {"title": tr(str(_net().get("name", ""))), "text": Gear.about(_net())})
	# Food he carries from a restaurant (issue #712): eaten between bites for
	# energy. Shown only while he has some.
	_eat_button = UiParts.small_button("", _eat)
	top.add_child(_eat_button)
	Explain.attach(_eat_button, func() -> Dictionary: return Explainers.place("eat"))
	_bag_button = UiParts.small_button("", _open_bag)
	top.add_child(_bag_button)
	Explain.attach(_bag_button, func() -> Dictionary: return Explainers.backpack())

	_add_sense_badges()
	_add_chips()
	# A fishing competition here today (#725): a word as he starts.
	var comp := Competitions.on_at(_save, str(_trip.get("place", "")), str(_trip.get("spot", "")))
	if comp != "":
		var c := Competitions.entry(comp)
		_toast.call_deferred(tr(str(c.name)), Competitions.type_text(str(c.type)))
	# Worn gear (issue #950): a word as he starts, after the competition's.
	var worn := Wear.warning(_save, _bag)
	if worn != "":
		get_tree().create_timer(3.2 if comp != "" else 0.1).timeout.connect(func(): if is_inside_tree(): _toast(tr("Worn gear"), worn))
	_add_watch()
	# A title that wraps to a second line (a long place and weather in a
	# long language, issue #346) moves the scene down under it.
	top.resized.connect(func(): _fit_top(top))
	# A landscape screen (the Steam Deck, a computer; issue #552): the fight
	# box beside the scene, not under it.
	resized.connect(_fit_landscape)
	_fit_landscape.call_deferred()
	_dialog = CatchDialog.new()
	add_child(_dialog)
	_dialog.chosen.connect(_on_dialog)
	_pack = PackOverlay.new()
	add_child(_pack)
	_pack.changed.connect(_store_bag)
	_pack.closed.connect(_after_pack)
	# A panel over the screen (a fish chip's pop-up, a hold's explainer)
	# pauses the fight while it's open, so a fish can't get away behind it
	# (issue #309).
	child_entered_tree.connect(_on_child_entered)
	_refresh()
	_next_fish.call_deferred()


var _panels_open := 0
var _held_before := false


func _on_child_entered(node: Node) -> void:
	if not node is OverlayPanel or _stage == null:
		return
	if _panels_open == 0:
		_held_before = _stage.held
		_stage.held = true
	_panels_open += 1
	node.tree_exiting.connect(func():
		_panels_open -= 1
		if _panels_open == 0 and is_instance_valid(_stage):
			_stage.held = _held_before, CONNECT_ONE_SHOT)


## Today's weather and the season, and what they do to the fish, as chips
## at the top left of the scene (issue #284); hold one for the sentence, tap
## a fish for its pop-up (issue #290).
func _add_chips() -> void:
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_TOP_LEFT)
	box.offset_left = 3
	box.offset_top = STAGE_TOP + 3
	_below_top.append(box)
	# Its width follows the room it has (#672: _fit_rows), so a row of chips
	# keeps going sideways instead of wrapping.
	box.add_theme_constant_override("separation", 1)
	box.resized.connect(_fit_rows)
	# Sinoi's status first, flashing while something is bad (issue #640;
	# Deovandski: "Sinoi status should appear on the fight screen as well, but
	# flashing upper left").
	var status := SinoiStatus.new()
	status.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	status.refresh(_save, 120.0 if Quests.tracked(_save).is_empty() or ScreenFit.landscape(get_viewport_rect().size) else minf(120.0, get_viewport_rect().size.x - QuestTracker.WIDTH - 10.0))
	if status.visible:
		box.add_child(status)
		_status_card = status
	else:
		status.free()
	# A line or pots (#737): set one here from a boat, run it on a later trip.
	# Under Sinoi's status, not in the top bar: there's no room left there.
	if _from_boat():
		_line_button = UiParts.small_button(tr("Set line"), _on_line)
		_line_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		box.add_child(_line_button)
		Explain.attach(_line_button, func() -> Dictionary: return {"title": tr("Run the Line"), "text": _line_words()})
	# The bait on the hook, and picking another (#938): only while he has some.
	_bait_button = UiParts.small_button(tr("Bait"), _on_bait)
	_bait_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	box.add_child(_bait_button)
	Explain.attach(_bait_button, func() -> Dictionary: return {"title": tr("Bait"), "text": _bait_words()})
	_refresh_bait()
	var kind := _weather()
	# Only the fish that can bite at this spot now (#800).
	var here := func(c: Dictionary) -> Dictionary:
		return Trip.changes_here(c, str(_trip.get("kind", "shore")), _night, str(_trip.get("place", "")), str(_trip.get("water", "")), TimeKeeper.is_dusk(_save))
	var w: Dictionary = here.call(Weather.changes(kind))
	# Only the fish there will be more of (issue #494): a row with none of
	# those (and no change to the fights) isn't shown.
	if FishChips.has_positive(w):
		box.add_child(FishChips.new(Weather.icon(kind), w, _save, tr("%s today") % Weather.label(kind), Weather.describe(kind), true))
	var season := Seasons.now(_save)
	var sc: Dictionary = here.call(Seasons.changes(season))
	if FishChips.has_positive(sc):
		box.add_child(FishChips.new(Seasons.icon(season), sc, _save, Seasons.label(season), Seasons.describe(season), true))
	# Days without Steen make every fight harder (issue #435).
	if Steen.difficulty(_save) > 0.0:
		box.add_child(FishChips.new(HudIcons.icon("steen"), {"fight": 1}, _save, Steen.stage_name(_save), Steen.stage_about(_save)))
	# Itanema sad at home makes them harder too (issue #839).
	if ItanemaCare.difficulty(_save) > 0.0:
		box.add_child(FishChips.new(HudIcons.icon("heart"), {"fight": 1}, _save, tr(str(ItanemaCare.mood(_save).name)), ItanemaCare.about(_save)))
	# A tap opens the fish's pop-up (issue #290), with no Journal button:
	# leaving would end the trip.
	for chips in box.get_children():
		if chips is FishChips:
			chips.journal = false
	if box.get_child_count() > 0:
		add_child(box)
		_chips_box = box
	else:
		box.free()


## Fish sense (issue #82): what Sinoi senses can bite here, now, as badges
## at the top right of the scene, like fish badges.
func _add_sense_badges() -> void:
	var sense := Skills.sense_at(_save, str(_trip.get("place", "")), str(_trip.get("kind", "")))
	var fish: Array = sense["night" if _night else "day"]
	if TimeKeeper.is_dusk(_save):
		fish += (sense.dusk as Array).filter(func(f): return not fish.has(f))
	var school := Skills.senses_school(_save)
	if fish.is_empty() and not school:
		return
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	row.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	row.offset_left = -4.0 - fish.size() * 14.0
	row.offset_right = -3
	row.offset_top = STAGE_TOP + 3
	row.offset_bottom = STAGE_TOP + 17
	_below_top.append(row)
	row.add_theme_constant_override("separation", 2)
	row.alignment = BoxContainer.ALIGNMENT_END
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Whether today's school is mostly young or adult (issue #45), before the badges.
	if school:
		var age := UiParts.small_label(Color("ffe08a"))
		age.text = Skills.school_text(FishCatalog.school(str(_trip.get("place", "")), int(_save.play.get("day", 1)), _night))
		age.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		age.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(age)
	for f in fish:
		var badge := PanelContainer.new()
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.05, 0.1, 0.16, 0.8)
		style.border_color = Color("63c74d")
		style.set_border_width_all(1)
		badge.add_theme_stylebox_override("panel", style)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var pic := TextureRect.new()
		pic.texture = FishCatalog.art(str(f.id), 12)
		pic.custom_minimum_size = Vector2(12, 12)
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.add_child(pic)
		row.add_child(badge)
	add_child(row)
	_sense_row = row


## Today's weather where the trip is.
## Fog on the water: the weather's, or a spot that's always foggy (Endlessfog).
func _foggy() -> bool:
	return _sky.kind == "fog" or (_sky.always as Array).has("fog")


func _weather() -> String:
	return Weather.at(int(_save.play.get("day", 1)), str(_trip.get("place", "")))


func _refresh() -> void:
	_refresh_tracker()
	_refresh_bait()
	var place := tr(str(Travel.place(str(_trip.get("place", ""))).get("name", "")))
	# Out at sea, the zone he sailed to names the water (issue #432).
	var zone := Waters.name_of(str(_trip.get("water", "")))
	var spot_name := _spot_name()
	var water := tr(zone) if zone != "" else (spot_name if spot_name != "" else Travel.kind_name(str(_trip.get("kind", ""))))
	# No Day or Night (#672): the chips' sun or moon and the Time Keeper say it.
	_title.text = "%s · %s · %s" % [place, water, Weather.label(_weather())]
	var cells := [_bag.used_cells(), _bag.size.x * _bag.size.y]
	if AccessSettings.large_text:
		# The word doesn't fit beside the rest of the row then: its picture does.
		_bag_button.icon = HudIcons.icon("backpack")
		_bag_button.text = "%d/%d" % cells
	else:
		_bag_button.text = tr("Bag %d/%d") % cells
	var bites := Food.bites(_bag)
	_eat_button.visible = bites > 0
	_eat_button.text = tr("Eat %d") % bites
	_eat_button.disabled = _fight != null or int(_save.play.get("energy", 0)) >= Skills.max_energy(_save)
	_refresh_line()
	_scene.energy = int(_save.play.get("energy", 0))
	_scene.energy_part = TimeKeeper.bar_left(_save)
	_scene.tired = int(_save.play.get("energy", 0)) <= 1 or str(Awake.stage(_save).get("id", "")) == "delirious"   # #814


## The Time Keeper's watch (issue #467; Deovandski: "display the time keeper
## itself on top right of the fight mode"), with the half timehunk's name,
## over the water just above the meter, or in the bottom-right corner on a
## wide screen (#530). Tap it for its panel.
func _add_watch() -> void:
	_watch_box = HBoxContainer.new()
	_watch_box.add_theme_constant_override("separation", 2)
	_watch_box.alignment = BoxContainer.ALIGNMENT_END
	_watch_box.layout_direction = Control.LAYOUT_DIRECTION_LTR   # the name stays left of the watch
	_watch_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var name_box := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0.72)
	style.content_margin_left = 2
	style.content_margin_right = 2
	name_box.add_theme_stylebox_override("panel", style)
	name_box.size_flags_vertical = Control.SIZE_SHRINK_END
	name_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_watch_name = UiParts.small_label(Color("ffd166"))
	_watch_name.one_line = true   # a word, in a box that grows with it
	_watch_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_box.add_child(_watch_name)
	_watch_box.add_child(name_box)
	_watch = TimeKeeperWatch.new(10)
	_watch_box.add_child(_watch)
	add_child(_watch_box)
	# The landscape one (issue #552; Deovandski's mock: the watch to the right
	# of the box): the series' big picture of the watch, its name under it.
	_side_box = VBoxContainer.new()
	_side_box.add_theme_constant_override("separation", 2)
	_side_box.layout_direction = Control.LAYOUT_DIRECTION_LTR   # placed by hand, in screen pixels
	_side_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_side_box.visible = false
	_side_watch = TimeKeeperWatch.new(36)
	_side_watch.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_side_box.add_child(_side_watch)
	var side_name := PanelContainer.new()
	side_name.add_theme_stylebox_override("panel", style)
	side_name.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	side_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_side_name = UiParts.small_label(Color("ffd166"))
	_side_name.one_line = true   # a word, in a box that grows with it
	_side_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side_name.add_child(_side_name)
	_side_box.add_child(side_name)
	add_child(_side_box)
	_update_watch()


## Room the watch needs beside the fight box to sit in the corner.
const WATCH_ROOM := 8.0


## The watch's time and name, and its place: over the meter on a phone, in
## the bottom-right corner when the screen is wide enough, and big in the
## right column on a landscape screen (issue #552).
func _update_watch() -> void:
	if _watch == null:
		return
	if _tracker != null and _counter != TopRight.counter_size(self):
		_place_tracker.call_deferred()   # the performance counter came or went
	var minute := TimeKeeper.minute(_save)
	var name := tr(TimeKeeper.name_at(minute))
	for w in [_watch, _side_watch]:
		if not is_equal_approx(w.minute, minute):
			w.minute = minute
	for label in [_watch_name, _side_name]:
		if label.text != name:
			label.text = name
	_side_box.visible = _stage.beside
	_watch_box.visible = not _stage.beside
	if _stage.beside:
		# The right column: from the stage's right edge to the screen's, under
		# the top bar; the watch in its middle.
		var side := _side_box.get_combined_minimum_size()
		var left := _stage.position.x + _stage.size.x
		var spot := Vector2(left + (size.x - left - side.x) / 2.0, _stage_top + (size.y - _stage_top - side.y) / 2.0)
		# Lower when the quests above it reach down to it.
		spot.y = minf(maxf(spot.y, _stack.end.y + 3.0), size.y - side.y - 2.0)
		spot = spot.round()
		if _side_box.position != spot or _side_box.size != side:
			_side_box.position = spot
			_side_box.size = side
		return
	var want := _watch_box.get_combined_minimum_size()
	var at := Vector2(size.x - want.x - 3.0, _stage_top + _stage.meter_top() - want.y - 2.0).round()
	# A wide screen (a computer, a tablet, the Steam Deck; issue #530) has room
	# beside the fight box: the watch goes in the bottom-right corner there.
	var box_right := _stage.position.x + _stage.box_rect().end.x
	if size.x - box_right >= want.x + WATCH_ROOM:
		at = Vector2(size.x - want.x - 3.0, size.y - want.y - 3.0).round()
	# Beside the quests where even their icons reach down to it (the smallest
	# phones, with the performance counter on).
	if _stack.size.y > 0.0 and _tracker.name_width <= 0.0 and Rect2(at, want).intersects(_stack):
		at.x = _stack.position.x - want.x - 2.0
	if _watch_box.position != at or _watch_box.size != want:
		_watch_box.position = at
		_watch_box.size = want
		_place_tracker.call_deferred()   # the quests' names stay above it (#859)


func _process(delta: float) -> void:
	var step := _clock.step(delta)
	if _stage == null or _save.is_empty() or _trip.is_empty():
		return
	_sky.still = _stage.intro_showing()   # the weather holds still behind the intro card (#964)
	_update_watch()
	_refresh_line()   # the line's button follows the waiting (#737)
	# Standing by with no energy (#818; Deovandski: "Sinoi will just stand by
	# as time continue to pass by until they go back to the map"): the clock
	# moves, no energy is spent, nothing bites.
	if _standing_by and not _dialog.visible and not _pack.is_open() and _panels_open == 0:
		var r := TimeKeeper.advance(_save, step * TimeKeeper.minutes_per_second())
		if str(r.turned) != "":
			_turn(str(r.turned))
			SaveManager.save_local()
		if str(r.outcome) != "":
			_dawn_outcome(str(r.outcome))
		return
	if _over or _stage.held or _dialog.visible or _pack.is_open() or _panels_open > 0:
		return
	if _water_read.is_open():
		return   # reading the water: no time passes (#740)
	if _wait_left > 0.0:
		# Waiting for a bite counts (Deovandski: "have waiting for a bit count
		# as time. That way we can add value for having different type of tackles").
		if not _spend(step):
			return
		_wait_left -= step
		_float_watch.tick(step)
		if _wait_left <= 0.0:
			_wait_left = -1.0
			_start_bite()
	elif _float_watch.is_biting():
		# The bite waits for him (issue #674), and the clock runs meanwhile.
		if not _spend(step):
			return
		_float_watch.tick(step)
	elif _slip_left > 0.0:
		_slip_left -= step
		_float_watch.tick(step)
		if _slip_left <= 0.0:
			_slip_left = -1.0
			_next_fish()
	elif _fight != null and not _stage.intro_showing():
		# A section that fails costs time too (#596: Reef Slide boxed in).
		_spend(step + _stage.take_lost_seconds())


## `seconds` of fishing on the Time Keeper: the bar empties, the sun may turn,
## a sunrise is a new day. Returns false when the trip can't go on (out of
## energy, or the night brought the sharks).
func _spend(seconds: float) -> bool:
	# A net drains the energy twice as fast (issue #349; Deovandski), and so
	# does Endlessboil's heat (issue #708).
	var r := TimeKeeper.play(_save, seconds, (2.0 if _net_on else 1.0) * Trip.energy_rate(_save))
	_scene.energy_part = TimeKeeper.bar_left(_save)
	# The light follows the clock: it turns over the timehunk before sunset and sunrise (#834).
	_scene.modulate = FishingScene.tint_at(TimeKeeper.minute(_save), _sky.kind)
	if int(r.bars) > 0:
		SaveManager.save_local()
		_refresh()
		if int(_save.play.get("energy", 0)) == 1:
			_scene.say("tired", true)
	if str(r.turned) != "":
		_turn(str(r.turned))
	if str(r.outcome) != "":
		_dawn_outcome(str(r.outcome))
		return false
	# Five days without sleep: he collapses where he is (#814).
	if Awake.collapses(_save):
		_collapse()
		return false
	if int(_save.play.get("energy", 0)) <= 0:
		_tired_out()
		return false
	return true


## He collapses (#814): the trip is over, and the collapse scene decides
## whether he wakes.
func _collapse() -> void:
	_over = true
	_stage.held = true
	Trip.end(_save)
	SaveManager.save_local()
	get_tree().change_scene_to_file(CollapseScreen.SCENE)


## The last bar ran out (issue #467; Deovandski: "slip off. Bad energy
## management on the player"): a fish on the line slips off; waiting, the
## trip ends.
func _tired_out() -> void:
	_scene.say("tired", true)
	if _fight != null:
		_escaped(tr("Too tired! It slipped off"), false)
	else:
		_wait_left = -1.0
		_slip_left = -1.0
		_float_watch.stop()
		_scene.waiting = false
		_trip_over()


## The sun turns (issue #467): a card names the half timehunk, and from the
## next bite the night's fish (or the day's) bite. The light has already
## turned over the timehunk before (#834, `_spend`).
## A sunrise is a new day: the weather and the season may change.
func _turn(kind: String) -> void:
	_night = kind == TimeKeeper.SUNSET
	if not _night:
		_new_day()
	var minute := TimeKeeper.minute(_save)
	_toast(tr("Sunset") if _night else tr("Sunrise"), "%s · %s" % [tr(TimeKeeper.name_at(minute)), tr("Nighttime") if _night else tr("Daytime")])
	Sound.play("tock")
	_rebuild_badges()
	_refresh()


## A new day on the water: today's weather over the scene, the season's look.
func _new_day() -> void:
	_sky.kind = _weather()
	_scene.weather = _sky.kind
	_stage.fog = _foggy()
	var season := Seasons.now(_save)
	if season != _scene.season:
		_scene.season = season
		_stage.season = season
		_scene.set_spot(str(_trip.get("spot", "")))


## The chips and Fish sense badges follow the day and night.
func _rebuild_badges() -> void:
	var shift := _stage_top - STAGE_TOP
	for c in [_chips_box, _sense_row]:
		if c != null and is_instance_valid(c):
			_below_top.erase(c)
			c.queue_free()
	_chips_box = null
	_sense_row = null
	_add_sense_badges()
	_add_chips()
	for c in [_chips_box, _sense_row]:
		if c != null:
			c.offset_top += shift
			c.offset_bottom += shift
	_fit_rows()


## A card over the scene for a few seconds: "Sunset", "Monnalow · Nighttime".
func _toast(title: String, line: String) -> void:
	var card := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.05, 0.1, 0.85)
	style.border_color = Color("f4856b") if _night else Color("ffd166")
	style.set_border_width_all(1)
	style.set_content_margin_all(3)
	card.add_theme_stylebox_override("panel", style)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	col.custom_minimum_size.x = minf(120.0, size.x - 20.0)
	col.add_child(UiParts.line(title, 9, Color("f4856b") if _night else Color("ffd166")))
	col.add_child(UiParts.line(line, 7, Color("eef6fa")))
	card.add_child(col)
	add_child(card)
	card.set_anchors_preset(Control.PRESET_CENTER_TOP)
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	card.offset_top = _stage_top + 34.0
	card.offset_left = -col.custom_minimum_size.x / 2.0 - 3.0
	card.offset_right = col.custom_minimum_size.x / 2.0 + 3.0
	card.offset_bottom = card.offset_top
	var fade := card.create_tween()
	fade.tween_interval(2.5)
	fade.tween_property(card, "modulate:a", 0.0, 0.6)
	fade.tween_callback(card.queue_free)


## The sharks came at the sunrise he was awake for: the trip is over, and
## their scene shows.
func _dawn_outcome(outcome: String) -> void:
	_over = true
	Trip.end(_save)
	SaveManager.save_local()
	get_tree().change_scene_to_file(Trip.scene_after_sleep(outcome))


## The trip's music (issue #498): fast songs in water high on Hash fish,
## otherwise the day's or the night's. After a big fight it comes back here,
## and a fast song that fits carries on.
func _trip_music() -> void:
	Sound.music_for(music_screen(_trip, _night), _night)


## Which music screen a trip plays: "hash_waters" where the Hash band is 1
## or 2 (Deovandski, 2026-12-11: "Regions high on hash fish ... requires the
## \"fast\" tag"), else "day" or "night".
static func music_screen(trip: Dictionary, night: bool) -> String:
	var band := Waters.band(str(trip.get("place", "")), str(trip.get("kind", "shore")), str(trip.get("water", "")))
	if band == 1 or band == 2:
		return "hash_waters"
	return "night" if night else "day"


## A fight that plays a fast song (issue #498): a legend, or a Hash fish
## (Deo picked Hash and bounty fish as the "challenge fish"; every Forway
## bounty is a Hash fish).
static func big_fight(fish: Dictionary) -> bool:
	if bool(fish.get("junk", false)):
		return false
	return FishCatalog.is_legend(fish) or Market.is_hash(str(fish.get("id", "")))


## The next bite, if there's energy for it: first he waits for it (issue
## #467), the box empty, watching the bobber; the Time Keeper runs meanwhile.
func _next_fish() -> void:
	if int(_save.play.get("energy", 0)) <= 0:
		_trip_over()
		return
	_trip_music()   # back from a big fight's fast song, if it no longer fits
	# What he carries goes to use by itself (issue #508): cut bait onto the
	# hook, Rakuja gel onto the reel when it snows, the Night-Sight Gel once
	# it's night (issue #755), the Lure Glow Gel at dusk (issue #966).
	var night := TimeKeeper.is_night(_save)
	for item in Crafting.use_carried(_save, _bag, _weather(), night):
		_store_bag()
		Sound.play("pack")
		match item:
			"junk_cut_bait":
				_toast(tr("Cut Bait"), tr("On the hook: the next 3 bites come sooner."))
			var bait when Bait.is_bait(str(bait)):   # a bait that picks the fish, his pick (#938)
				_toast(Bait.tr_name(str(bait)), tr("On the hook: its fish bite more, and the next %d bites come sooner.") % Bait.bites())
			"junk_night_sight_gel":
				_toast(tr("Night-Sight Gel"), tr("A dab under his eyes: night bites come a little sooner this trip."))
			"junk_lure_glow_gel":   # issue #966
				_toast(tr("Lure Glow Gel"), tr("Rubbed on the lure: it glows like a courting Hotasol. The fish that eat Hotasol bite more until the trip ends."))
			"junk_hotasol_lantern":   # issue #750
				_toast(tr("Hotasol Lantern"), tr("Lit for the night: night bites come a little sooner this trip."))
			"junk_girdol_tea":   # issue #753
				_toast(tr("Girdol Tea"), tr("A cup for the craving: steady hands for the rest of the day."))
			"junk_girdol_tea:strong":
				_toast(tr("Girdol Tea"), tr("Steady hands for the rest of the day, but it was too strong: an energy bar lost."))
			"junk_luchuka_tooth_hook":
				_toast(tr("Luchuka Tooth Hook"), tr("On the line: the next 3 fights start a little further along."))
			_:
				_toast(tr("Rakuja Gel"), tr("On the reel: snow won't make fights harder this trip."))
	var wait := TimeKeeper.bite_wait()
	# Cut bait on the hook (a craft, issue #351): the next bites come sooner;
	# the Night-Sight Gel, a little sooner at night (issue #755).
	_wait_left = _rng.randf_range(wait.x, wait.y) * Crafting.use_bait(_save) * Crafting.night_wait(_save, night)
	_stage.clear()
	_scene.waiting = true
	# Read the Water (#740): before the first cast at a spot each day. It can
	# always be skipped; a good read brings the bite sooner and eases the
	# first section (Deovandski, 2026-12-18). Not before a new game's first
	# fish (#1068): that day's spots count as read, so it comes the next day
	# or at the next spot, never in the middle of the first trip.
	var read_key := WaterRead.key(int(_save.play.get("day", 1)), _trip)
	if WaterRead.due(_save, read_key):
		WaterRead.mark(_save, read_key)
		if WaterRead.taught(_save):
			_water_read.start(read_key, WaterRead.difficulty_for(night, _hash_band()))
			return
	_float_watch.helpers = BiteWatch.helps(_save)   # the red X and the green check (#882)
	_float_watch.start_wait()


## His float lands where he picked (#1068): a splash, and a chime for a good read.
func _on_cast(good: bool) -> void:
	Sound.play("splash")
	if good:
		Sound.play("hit")


## The water read: he has cast where he picked, and the wait for the bite
## starts with the float there (#1068).
func _on_water_read(good: bool) -> void:
	if good:
		var rules: Dictionary = TimeKeeper.rules().get("water_read", {})
		_wait_left *= float(rules.get("wait", 0.6))
		_read_ease = float(rules.get("ease", 0.1))
	_float_watch.helpers = BiteWatch.helps(_save)
	_float_watch.start_wait(_water_read.picked)


func _on_water_skipped() -> void:
	_float_watch.helpers = BiteWatch.helps(_save)
	_float_watch.start_wait()


## The World Lore water region he fishes (waters.json id): the sea zone he
## sailed to, else the spot's own water; "" where it's in none (End Lake).
## The Journal keeps it for its water chips (issue #923).
func _water_here() -> String:
	var zone := str(_trip.get("water", ""))
	if zone != "":
		return zone
	var place := str(_trip.get("place", ""))
	var kind := str(_trip.get("kind", "shore"))
	for f in Travel.fishing(place):   # the spot he's at, where a place has two of a kind (Waterfall's halves, #848)
		if str(f.get("kind", "")) == kind and str(f.get("spot", "")) == str(_trip.get("spot", "")):
			return str(f.get("water", ""))
	return str(Waters.spot(place, kind).get("water", ""))


## The Hash band of the water he fishes (issue #721: Hash finds come up there).
func _hash_band() -> int:
	return Waters.band(str(_trip.get("place", "")), str(_trip.get("kind", "shore")), str(_trip.get("water", "")))


## The bite (issue #674; Deovandski: "if a fish bits the user has to press A,
## click or touch the bobber to start fishing. Give the user 4 seconds to take
## action or the fish slips away"): the float goes under in the fight box.
func _start_bite() -> void:
	# The True Sanbi King (issue #690): once he's caught 100 Sanbi and every
	# species, his next bite on the Sanbi ocean is the King instead.
	if TrueKing.due(_save, _trip):
		_meet_king()
		return
	var rules: Dictionary = TimeKeeper.rules().get("bite_watch", {})
	var window := float(rules.get("generous_window" if AccessSettings.generous else "window", 4.0))
	Sound.play("bite")
	PadInput.buzz("bite")
	_float_watch.helpers = BiteWatch.helps(_save)
	_float_watch.bite(window / maxf(AccessSettings.game_speed, 0.1))


## The True Sanbi King rises (issue #690): his scene, then the deal's "dumb
## young one", a Sanbi at the best quality, and the blessing from then on.
func _meet_king() -> void:
	_float_watch.stop()
	_scene.waiting = false
	_stage.held = true
	var king := TrueKingScene.open(self)
	king.finished.connect(func():
		TrueKing.meet(_save)
		SaveManager.save_local()
		_stage.held = false
		_king_gift = true
		_fight = FishFight.new(TrueKing.gift(), _stage.pad_side())
		_on_caught()
		_king_gift = false
		_trip_music())   # back to the trip's own music after the dark scene


## A tap on a nibble (the Hooking skill): at first it scares the fish off for
## a moment; with points it does nothing, then brings the bite sooner, never
## closer than `min_wait` seconds.
func _on_nibble() -> void:
	var move := Skills.nibble_seconds(_save)
	var least := float(TimeKeeper.rules().get("bite_watch", {}).get("min_wait", 1.0))
	if move > 0.0:
		_wait_left += move
		_float_watch.note(tr("Scared it off!"), BiteWatch.RED)
	elif move < 0.0:
		_wait_left = maxf(_wait_left + move, minf(_wait_left, least))
		_float_watch.note(tr("It's curious…"), BiteWatch.GOLD)


## Hooked: the fight starts; within `quick` seconds, a Quick hook's head start.
func _on_hooked(seconds: float) -> void:
	_float_watch.stop()
	BiteWatch.count_hook(_save)   # the helpers go until 3 bites slip away in a row (#882)
	_scene.waiting = false
	_bite(true, seconds <= float(TimeKeeper.rules().get("bite_watch", {}).get("quick", 1.0)))


## The bite slipped away: it costs energy bars of fishing time, less with the
## Hooking skill (Deovandski: "Every lost hook costs a energy bar but it
## becomes nothing as user levels up the new skill"), then he waits again.
func _on_missed() -> void:
	Sound.play("escape")
	_float_watch.slip()
	BiteWatch.count_miss(_save)
	var bars := Skills.miss_bars(_save)
	if bars > 0.0 and not _spend(bars * TimeKeeper.timehunk_seconds()):
		return
	SaveManager.save_local()
	_slip_left = BiteWatch.SLIP_TIME


## Something bites. `hooked`: he hooked it in the fight box (issue #674), so
## the bite's sound has played; `quick`: within a second, a head start.
func _bite(hooked := false, quick := false) -> void:
	# The night's music from the first bite after sunset, the day's after
	# sunrise (the song playing finishes first, issue #371).
	_trip_music()
	# Today's weather picks who bites and how hard they fight (issue #145).
	var weather := _weather()
	# The gear in the backpack (issue #45): tackle draws rarer fish; right
	# after a snapped line only fish the rod can land bite.
	var fx := Gear.effects(_bag)
	var fish := {}
	# Sometimes it isn't a fish (issue #349): junk or treasure, more of it
	# with a net. It's a short, easy fight, and he finds out once it's landed.
	var junk := Junk.roll(str(_trip.get("kind", "shore")), str(_trip.get("place", "")), Seasons.now(_save), _rng,
		SpotCatalog.spot(str(_trip.get("spot", ""))), float(_net().get("junk", 1.0)) if _net_on else 1.0, _hash_band())
	if not junk.is_empty():
		fish = junk
	else:
		var landable := func(f: Dictionary) -> bool: return Gear.can_land(fx, f)
		var allowed: Callable = landable if _snapped_last else Callable()
		if _net_on:   # a net hauls light and medium fish, never a Hash one (Deovandski)
			allowed = Trip.net_can_haul
		# The bait this cast went out with draws its fish (issue #938); a net isn't baited.
		fish = Trip.pick(str(_trip.get("kind", "shore")), _night, _rng, str(_trip.get("place", "")), weather, Seasons.now(_save),
			float(fx.rarity), allowed, str(_trip.get("water", "")), "" if _net_on else Crafting.cast_bait(_save),
			not _net_on and LureGlow.on(_save), TimeKeeper.is_dusk(_save))   # the Lure Glow Gel (issue #966)
		var landable_only := _snapped_last
		_snapped_last = false
		# Young, adult or a legend (issues #45, #269).
		fish = Trip.age_roll(fish, _trip, int(_save.play.get("day", 1)), _night, fx, _rng, landable_only, _legend_boost(fish))
		if not _net_on and not Gear.can_land(fx, fish):
			_snap(fish)
			return
	# A competition fished with one game (#725: the Sanbi Fish Catch Fish is
	# fished by hand): every fight there that day is that game.
	var comp_mode := Competitions.mode_at(_save, str(_trip.get("place", "")), str(_trip.get("spot", "")))
	if comp_mode != "" and not bool(fish.get("junk", false)):
		fish = fish.duplicate(true)
		var sections: Array = fish.get("sections", [])
		fish.sections = [{"mode": comp_mode, "difficulty": (sections[0] as Dictionary).get("difficulty", [0.3, 0.5]) if not sections.is_empty() else [0.3, 0.5]}]
	elif _net_on and not bool(fish.get("junk", false)):
		# The net from a boat (#737): the bite is a school to throw the cast net over.
		fish = fish.duplicate(true)
		var sections: Array = fish.get("sections", [])
		fish.sections = [{"mode": "cast_net", "difficulty": (sections[0] as Dictionary).get("difficulty", [0.3, 0.5]) if not sections.is_empty() else [0.3, 0.5]}]
	_net_spread = 0.0
	_fight_secs = 0.0
	_fight = FishFight.new(fish, _stage.pad_side())
	# A legend or a Hash fish (every Forway bounty is one): a fast song for
	# the fight (issue #498).
	if big_fight(fish):
		Sound.music_for("big_fight", _night)
	# A better rod makes every fight easier; a reel gives a head start.
	# Rakuja gel on the reel (a craft, issue #351): snow adds nothing.
	_fight.difficulty_bonus = (Trip.night_difficulty() if _night else 0.0) + Crafting.weather_difficulty(_save, weather) + Steen.difficulty(_save) + ItanemaCare.difficulty(_save) + Awake.difficulty(_save) + Wear.difficulty(_save, _bag) - float(fx.ease)
	_stage.shake = Crafting.shake(_save)   # shaky hands while he craves (issue #435): the box shakes (#867), unless he drank Girdol Tea (#753)
	if bool(fish.get("junk", false)):   # junk is easy whatever the night or the weather
		_fight.difficulty_bonus = 0.0
	else:
		_fight.first_ease = _read_ease   # a good read of the water (#740)
	_read_ease = 0.0
	if float(fx.head_start) > 0.0:
		_fight.start = minf(_fight.start + float(fx.head_start), 0.9)
		_fight.restart()
	# A Luchuka Tooth Hook on the line (a craft, issue #750): a small head start.
	if not bool(fish.get("junk", false)) and Crafting.hook_left(_save) > 0:
		_fight.start = minf(_fight.start + Crafting.use_hook(_save), 0.9)
		_fight.restart()
	# The Safe Fishing Prayer (#752): the sea listened today, so a small head start.
	if not bool(fish.get("junk", false)) and Prayer.head_start(_save) > 0.0:
		_fight.start = minf(_fight.start + Prayer.head_start(_save), 0.9)
		_fight.restart()
	if quick and not bool(fish.get("junk", false)):
		# A Quick hook (issue #674; Deovandski: "Yes!"): a head start.
		_fight.start = minf(_fight.start + float(TimeKeeper.rules().get("bite_watch", {}).get("quick_head_start", 0.05)), 0.9)
		_fight.restart()
	if str(fish.id) == "fihi":
		Sound.play("shock")
	elif not hooked:
		Sound.play("bite")
		PadInput.buzz("bite")
	SaveManager.save_local()
	_refresh()
	var left := int(_save.play.energy)
	_stage.play(_fight.make_mode(_stage.pad_side()), {
		"title": tr("Quick hook!") if quick else tr("Something's biting!"),
		"body": tr(FightCatalog.entry(_fight.section_mode_id()).get("hint", "")),
		"footer": tr_n("%d energy bar left", "%d energy bars left", left) % left,
		# The first time this mini-game shows, the card holds (issue #347).
		"hold": FightStage.first_time_hold(_save, _fight.section_mode_id()),
	})
	_refresh_meter()


func _on_ticked(delta: float, judgement: Vector2) -> void:
	if _fight == null:
		return
	_fight.add_judgement(judgement)
	_fight_secs += delta
	if _stage.mode != null:
		_stage.mode.difficulty = _fight.difficulty()
	# No time limit since the Time Keeper (issue #467; Deovandski: "If the
	# user is not failing but not winning either let them stall until the
	# run out of energy or give up"): fish.json's time_limit is 0.
	if _fight.tick(delta) == FishFight.Result.ESCAPED:
		_escaped(tr("Out of time! It got away"))
		return


func _on_changed(amount: float) -> void:
	if _fight == null:
		return
	match _fight.add(amount):
		FishFight.Result.SECTION_DONE:
			var name: String = tr(FightCatalog.entry(_fight.section_mode_id()).get("name", ""))
			_stage.switch_to(_fight.make_mode(_stage.pad_side()), tr("Section %d/%d: %s") % [_fight.section + 1, _fight.section_count(), name])
			_stage.play_sound("tick")
		FishFight.Result.CAUGHT:
			if _stage.mode != null and _stage.mode.get("best_spread") != null:
				_net_spread = float(_stage.mode.get("best_spread"))   # the cast net's spread (#737)
			if _stage.mode != null and _stage.mode.get("kept") != null and bool(_fight.fish.get("line", false)):
				_line_kept = (_stage.mode.get("kept") as Array).duplicate()
			_caught += 1
			_on_caught()
		FishFight.Result.ESCAPED:
			if bool(_fight.fish.get("line", false)):   # the line snapped (#737): it's lost
				Lines.clear(_save, _trip)
				SaveManager.save_local()
				PadInput.buzz("snap")
				_escaped(tr("The line snapped!"), false)
				return
			_escaped(tr("It got away"))
			return
	_refresh_meter()


## A fish too heavy for the rod (issue #45): the line snaps. Tying a new one
## costs time on the Time Keeper (trips.json snap_seconds, issue #467; it was
## the bite's energy bar, Deovandski, 2026-12-04), shows what bit and the rod
## it takes, and the next bite is one the rod can land.
func _snap(fish: Dictionary) -> void:
	_snapped_last = true
	_snapped = true
	_wear(fish, 0.0, true)
	var r := TimeKeeper.play(_save, TimeKeeper.snap_seconds())
	if str(r.turned) != "":
		_turn(str(r.turned))
	if str(r.outcome) != "":
		_dawn_outcome(str(r.outcome))
		return
	if Awake.collapses(_save):   # #814
		_collapse()
		return
	SaveManager.save_local()
	_refresh()
	Sound.play("escape")
	PadInput.buzz("snap")
	_stage.held = true
	_scene.escaped()
	var need := Gear.weight_rank(Gear.fish_weight(fish))
	var takes := tr("It takes a heavy rod.") if need >= 2 else tr("It takes a medium or heavy rod.")
	if FishCatalog.is_legend(fish):   # issue #269: only the top rod holds a legend
		takes = tr("Only a heavy sapphire rod can hold a legend.")
	_dialog.open(FishCatalog.art(str(fish.get("item", fish.id)), 32), tr("Too heavy! The line snapped"), [
		tr("A %s bit, too heavy for your rod.") % FishCatalog.display_name(fish),
		takes,
		tr("Markets sell them."),
	], [tr("Fish on")], _stage.position + _stage.box_rect().get_center())


## The fish is gone (an empty meter, or the section's time ran out).
func _escaped(banner: String, second_try := true) -> void:
	# A Nutaranha Line (a craft, issue #750): the first fish that gets away
	# on a trip gets a second try, once.
	if second_try and _fight != null and not bool(_fight.fish.get("junk", false)) and Crafting.use_line(_save, _bag):
		_store_bag()
		_fight.restart()
		_stage.show_banner(tr("The Nutaranha Line holds! Once more!"))
		Sound.play("pack")
		var left := int(_save.play.energy)
		_stage.play(_fight.make_mode(_stage.pad_side()), {
			"title": tr("Nutaranha Line"),
			"body": tr(FightCatalog.entry(_fight.section_mode_id()).get("hint", "")),
			"footer": tr_n("%d energy bar left", "%d energy bars left", left) % left,
		})
		SaveManager.save_local()
		_refresh_meter()
		return
	_streak = 0
	if _fight != null:
		_wear(_fight.fish, _fight_secs)
	_stage.show_banner(banner)
	Sound.play("escape")
	_stage.play_sound("miss")
	_scene.escaped()
	_fight = null
	_stage.time_left = -1.0
	_after_fish.call_deferred()
	_refresh_meter()



func _on_caught() -> void:
	var fish := _fight.fish
	_haul = []
	_purse_only = false
	if bool(fish.get("line", false)):
		_line_haul()
		return
	if bool(fish.get("junk", false)):
		_on_junk(fish)
		return
	_catch = _land(fish, _fight.fight_accuracy())
	_streak += 1
	_wear(fish, _fight_secs)
	# XP: one a fish, double for a Hash fish (issue #82); a net's haul earns
	# the XP of the fish fought for only.
	var xp := Skills.xp_for(fish, _save)
	var levels := Skills.add_xp(_save, xp)
	if _net_on:
		_net_haul(fish, xp, levels)
		return
	var reward := {"quality_name": _quality_name(int(_catch.quality)), "size_cm": float(_catch.size_cm)}
	SaveManager.save_local()
	_stage.time_left = -1.0
	_stage.play_sound("catch")
	PadInput.buzz("catch")
	Sound.play("fanfare")
	Sound.play("splash")
	_stage.held = true
	_scene.locked = true
	var item := str(_catch.fish) + FishCatalog.age_suffix(_catch)   # a legend wears its crown
	_scene.caught(FishCatalog.art(item, 16), int(_catch.quality) >= 2 or bool(_catch.get("shiny", false)))
	var lines: Array = ["%s, %.1f cm" % [tr(reward.quality_name), reward.size_cm]]
	if _king_gift:   # issue #690
		lines.insert(0, tr("The True King's gift. From now on, his blessing: every Sanbi Sinoi lands is a quality better."))
	if bool(_catch.get("shiny", false)):   # Fost Run's shiny version (issue #360)
		lines.append(tr("A shiny one! Some markets pay more for its looks."))
	for kind in _catch.get("records", []):   # issue #954
		lines.append(Journal.news_text(str(kind), FishCatalog.display_name(fish), tr(str(Travel.place(str(_catch.place)).get("name", _catch.place)))))
	if levels > 0:
		lines.append(tr("+%d XP. Level up! Level %d") % [xp, int(Skills.progress(_save).level)])
		Sound.play("coins")
	else:
		lines.append(tr("+%d XP") % xp)
	_dialog.open(FishCatalog.art(item, 32), tr("Caught %s!") % FishCatalog.display_name(FishCatalog.shiny(fish) if bool(_catch.get("shiny", false)) else fish), lines + [
		Money.text(tr("Worth about %s"), [int(_catch.value)], 8, Color("c9dbe4")),
	], [tr("Keep"), tr("Throw back")], _stage.position + _stage.box_rect().get_center())
	_dialog.fish_id = item   # a tap on its picture: the fish pop-up (#940)


func _on_dialog(choice: int) -> void:
	if _over:
		if choice >= 0 and choice < _over_actions.size():
			(_over_actions[choice] as Callable).call()
		return
	if _snapped or _broke_card:
		_snapped = false
		_broke_card = false
		_stage.held = false
		_after_fish()
		return
	_scene.release()
	_scene.locked = false
	if _purse_only:   # the leather bag's balls are already in his purse
		_purse_only = false
		_stage.held = false
		_after_fish()
		return
	if choice == 0 and not _haul.is_empty():   # a net's haul goes in all at once (issue #349)
		Sound.play("pack")
		for c in _haul:
			_bag.add_to_hand(str(c.fish) + FishCatalog.age_suffix(c), 0, c.duplicate())
		_haul = []
		_store_bag()
		_pack.open(_bag)
		return
	_haul = []
	if choice == 0:
		Sound.play("pack")
		var item := str(_catch.fish) + FishCatalog.age_suffix(_catch)
		_bag.add_to_hand(item, 0, _catch.duplicate())
		_store_bag()
		_pack.open(_bag)
	else:
		Sound.play("throw_back")
		_stage.held = false
		_after_fish()


## A fish landed: rolled (tackle, the net), counted in the journal and the
## achievements, and its catch data for the backpack. No XP here.
func _land(fish: Dictionary, accuracy: float) -> Dictionary:
	# Tackle (issue #45): better quality, and more pearls; a net, worse (issue #349).
	var fx := Gear.effects(_bag)
	var rewards := FishCatalog.rewards().duplicate()
	rewards["quality_bonus"] = float(fx.quality) + (float(_net().get("quality", 0.0)) if _net_on else 0.0)
	rewards["pearls_bonus"] = float(fx.pearls_bonus)
	rewards["size_push"] = Waters.size_push(str(_trip.get("water", "")))   # The Deep (issue #432)
	rewards["quality_step"] = TrueKing.blessed(_save, fish)   # the True King's blessing (issue #690)
	if _king_gift:   # the deal's "dumb young one": a sure catch at the best quality, always big
		rewards["quality_step"] = 99
		rewards["size_floor"] = float(TrueKing.config().get("gift_size_floor", 0.8))
	var reward := CatchReward.roll(fish, _streak, accuracy, _rng, rewards)
	var c := {
		"fish": str(fish.id),
		"quality": int(reward.quality),
		"size_cm": float(reward.size_cm),
		"value": Trip.catch_value(reward, _night),
		"night": _night,
		"place": str(_trip.get("place", "")),
		"caught_at": Time.get_datetime_string_from_system(true),
	}
	var young := bool(fish.get("young", false))
	if young:   # issue #45: half the fish, half the backpack room
		c["young"] = true
	var legend := FishCatalog.is_legend(fish)
	if legend:   # issue #269: a legend, bigger in everything
		c["legend"] = true
		Quests.legend_landed(_save, str(fish.id), str(c.place))   # word of it was true (#828)
	# Fost Run's shiny version (issue #360): the same fish, a shinier look.
	var shiny := _rng.randf() < Waters.shiny_chance(c.place, str(_trip.get("kind", "")), str(_trip.get("water", "")))
	if shiny:
		c["shiny"] = true
	# The journal counts it now; its pearls come when it's sold (issue #60).
	var entry := {"fish": c.fish, "pearls": 0, "quality": c.quality, "size_cm": c.size_cm, "streak": _streak, "caught_at": c.caught_at,
		"day": int(_save.play.get("day", 1)), "place": c.place, "night": _night, "spot": str(_trip.get("spot", "")), "water": _water_here()}
	if young:
		entry["young"] = true
	if legend:
		entry["legend"] = true
	if shiny:
		entry["shiny"] = true
	CatchLog.add(_save, entry)
	Competitions.on_catch(_save, entry, TimeKeeper.minute(_save))   # a competition on here today (#725)
	c["records"] = Journal.news(_save.journal, entry)   # "New record!" on the card (#954)
	Journal.record(_save.journal, entry)
	# Achievements (issue #136): the catch, its kind, day or night; and its
	# quality, shiny or legend, weather, season and fish game (issue #513).
	Achievements.caught(_save, fish, _night)
	Achievements.landed(_save, {"quality": c.quality, "shiny": shiny, "legend": legend, "weather": _weather(),
		"season": Seasons.now(_save), "mode": _fight.section_mode_id()})
	return c


func _quality_name(q: int) -> String:
	var names: Array = FishCatalog.rewards().get("quality_names", ["Normal"])
	return str(names[clampi(q, 0, names.size() - 1)])


## Junk or treasure on the line (issue #349): what it is and what it's worth.
## The leather bag's balls go straight into his purse.
func _on_junk(item: Dictionary) -> void:
	Achievements.junk_landed(_save, str(item.id))   # issue #513
	var value := Junk.worth(item, _rng)
	var treasure := Junk.is_treasure(str(item.id))
	var place := str(_trip.get("place", ""))
	_stage.time_left = -1.0
	_stage.play_sound("catch")
	PadInput.buzz("catch")
	Sound.play("fanfare" if treasure else "splash")
	_stage.held = true
	_scene.locked = true
	_scene.caught(FishCatalog.art(str(item.id), 16), treasure)
	var title := (tr("Treasure! %s") if treasure else tr("Junk: %s")) % tr(str(item.name))
	var lines: Array = [tr(str(item.get("lore", "")))]
	if bool(item.get("purse", false)):
		_purse_only = true
		_save.pearls = int(_save.get("pearls", 0)) + value
		Achievements.purse(_save)
		Sound.play("coins")
		SaveManager.save_local()
		_refresh()
		lines.append(Money.text(tr("Found %s inside!"), [value], 8, Color("ffd166")))
		_dialog.open(FishCatalog.art(str(item.id), 32), title, lines, [tr("Finders keepers")], _stage.position + _stage.box_rect().get_center())
		return
	# The Send Away Collar (issue #749): it goes back to the sea, out of respect.
	if bool(item.get("release", false)):
		_purse_only = true   # nothing goes in the backpack
		SaveManager.save_local()
		lines.append(tr("It can't be sold. Sinoi lets it go back to the sea."))
		_dialog.open(FishCatalog.art(str(item.id), 32), tr("Found: %s") % tr(str(item.name)), lines, [tr("Let it go")], _stage.position + _stage.box_rect().get_center())
		return
	_catch = Junk.catch_data(item, value, place)
	SaveManager.save_local()
	if value > 0:
		lines.append(Money.text(tr("Worth about %s"), [value], 8, Color("c9dbe4")))
	else:
		lines.append(tr("Worth nothing."))
	_dialog.open(FishCatalog.art(str(item.id), 32), title, lines, [tr("Keep"), tr("Toss it")], _stage.position + _stage.box_rect().get_center())


## The net's haul (issue #349): the fish fought for and a few more from the
## same water, light and medium only, never Hash, plus whatever junk came up.
func _net_haul(first: Dictionary, xp: int, levels: int) -> void:
	var net := _net()
	var h: Array = net.get("haul", [2, 3])
	# The cast net (#737): a wider spread brings more of the net's range, 2 to 5 in all.
	var n := clampi(int(h[0]) + roundi(_net_spread * float(int(h[1]) - int(h[0]))), 2, 5)
	_haul = [_catch]
	var names := [FishCatalog.display_name(first)]
	var found := 0
	var fx := Gear.effects(_bag)
	for i in n - 1:
		var junk := Junk.roll(str(_trip.get("kind", "shore")), str(_trip.get("place", "")), Seasons.now(_save), _rng,
			SpotCatalog.spot(str(_trip.get("spot", ""))), float(net.get("junk", 1.0)), _hash_band())
		if not junk.is_empty():
			var worth := Junk.worth(junk, _rng)
			names.append(tr(str(junk.name)))
			if bool(junk.get("purse", false)):
				found += worth
			elif bool(junk.get("release", false)):
				pass   # the Send Away Collar goes back to the sea (issue #749)
			else:
				_haul.append(Junk.catch_data(junk, worth, str(_trip.get("place", ""))))
			Achievements.junk_landed(_save, str(junk.id))   # issue #513
			continue
		var fish := Trip.pick(str(_trip.get("kind", "shore")), _night, _rng, str(_trip.get("place", "")), _weather(), Seasons.now(_save),
			float(fx.rarity), Trip.net_can_haul, str(_trip.get("water", "")), "", false, TimeKeeper.is_dusk(_save))
		fish = Trip.age_roll(fish, _trip, int(_save.play.get("day", 1)), _night, fx, _rng, false, _legend_boost(fish))
		if not Trip.net_can_haul(fish):   # a legend slipped through the mesh
			continue
		_haul.append(_land(fish, _fight.fight_accuracy()))
		names.append(FishCatalog.display_name(fish))
	if found > 0:
		_save.pearls = int(_save.get("pearls", 0)) + found
		Achievements.purse(_save)
	SaveManager.save_local()
	_refresh()
	_stage.time_left = -1.0
	_stage.play_sound("catch")
	PadInput.buzz("catch")
	Sound.play("fanfare")
	Sound.play("splash")
	_stage.held = true
	_scene.locked = true
	_scene.caught(FishCatalog.art(str(_catch.fish) + FishCatalog.age_suffix(_catch), 16), false)
	var lines: Array = [", ".join(names)]
	if found > 0:
		lines.append(Money.text(tr("A purse in the net: %s"), [found], 8, Color("ffd166")))
	if levels > 0:
		lines.append(tr("+%d XP. Level up! Level %d") % [xp, int(Skills.progress(_save).level)])
		Sound.play("coins")
	else:
		lines.append(tr("+%d XP") % xp)
	_dialog.open(FishCatalog.art(str(_catch.fish) + FishCatalog.age_suffix(_catch), 32), tr_n("Hauled in %d catch!", "Hauled in %d catches!", names.size()) % names.size(),
		lines, [tr("Keep them all"), tr("Throw them back")], _stage.position + _stage.box_rect().get_center())


## The line here (#737): Set line, Line set (waiting for tomorrow) or Run line.
func _refresh_line() -> void:
	if _line_button == null:
		return
	var status := Lines.status(_save, _trip)
	var text := tr("Run line") if status == Lines.READY or status == Lines.ROTTED else (tr("Line set") if status == Lines.WAITING else tr("Set line"))
	if _line_button.text != text:   # only when it changes: it's checked every frame
		_line_button.text = text
	var waiting := _fight == null and not _water_read.is_open() and (_wait_left > 0.0 or _float_watch.state == BiteWatch.State.WAIT)
	var off := not waiting or status == Lines.WAITING
	if _line_button.disabled != off:
		_line_button.disabled = off


## The bait button (#938): what's on the hook and how many bites it has
## left, or just "Bait"; shown only while he has bait on the hook or with him.
func _refresh_bait() -> void:
	if _bait_button == null or not is_instance_valid(_bait_button):
		return
	var on := Crafting.bait_item(_save)
	var show := on != "" or not Bait.carried(_bag).is_empty()
	if _bait_button.visible != show:
		_bait_button.visible = show
	var text := tr("Bait")
	if on != "":
		text = tr("%s ×%d") % [Bait.tr_name(on), Crafting.bait_left(_save)]
	if _bait_button.text != text:
		_bait_button.text = text
	var off := _fight != null or _water_read.is_open()
	if _bait_button.disabled != off:
		_bait_button.disabled = off


func _bait_words() -> String:
	var on := Crafting.bait_item(_save)
	var words := tr("Bait on the hook makes bites come sooner, and a bait made from a fish's food draws that fish: it bites 3 times as often where it can bite.")
	if on == "":
		return words + "\n" + tr("Nothing on the hook now. Pick a bait from the backpack.")
	var draws := Bait.draws(on).map(func(id): return tr(str(FishCatalog.entry(str(id)).get("name", id))))
	if draws.is_empty():
		return words + "\n" + tr("On the hook: %s.") % Bait.tr_name(on)
	return words + "\n" + tr("On the hook: %s. It draws %s.") % [Bait.tr_name(on), ", ".join(draws)]


func _on_bait() -> void:
	if _fight != null or _water_read.is_open():
		return
	var here := Trip.pool(str(_trip.get("kind", "shore")), _night, str(_trip.get("place", "")), str(_trip.get("water", "")), TimeKeeper.is_dusk(_save)).map(func(f): return str(f.get("hash_of", f.id)))
	var panel := BaitPanel.make(_save, _bag, here)
	panel.hooked.connect(func(item: String):
		_store_bag()
		Sound.play("pack")
		_toast(Bait.tr_name(item), tr("On the hook: the next %d bites come sooner.") % Bait.bites() if not Bait.picks_fish(item) else tr("On the hook: its fish bite more, and the next %d bites come sooner.") % Bait.bites()))
	OverlayPanel.open(panel, self)


func _line_words() -> String:
	var keep := int(Lines.rules().get("keep", 3))
	match Lines.status(_save, _trip):
		Lines.WAITING:
			return tr("A line is set here. Run it from tomorrow, for %d days, before the catch rots.") % keep
		Lines.READY:
			return tr("The line set here is ready: pull it up.")
		Lines.ROTTED:
			return tr("The line set here was left too long: the catch has rotted, only junk is left on it.")
	return tr("Set a line or pots here from the boat, and run it on a later trip: from tomorrow, for %d days.") % keep


func _on_line() -> void:
	if _fight != null or _water_read.is_open():
		return
	var status := Lines.status(_save, _trip)
	if status == Lines.READY or status == Lines.ROTTED:
		_run_line(status == Lines.ROTTED)
		return
	if not Lines.can_set(_save, _trip):
		return
	# Setting it takes a little fishing time (trips.json lines.set_seconds).
	if not _spend(Lines.set_seconds()):
		return
	# A bait that picks the fish goes on the line with it (issue #938).
	var bait := Crafting.take_bait(_save) if Bait.picks_fish(Crafting.bait_item(_save)) else ""
	Lines.set_here(_save, _trip, bait)
	SaveManager.save_local()
	Sound.play("pack")
	if bait != "":
		_toast(tr("Line set"), tr("Baited with %s: its fish fill more of the hooks. Run it from tomorrow, for %d days.") % [Bait.tr_name(bait), int(Lines.rules().get("keep", 3))])
	else:
		_toast(tr("Line set"), tr("Run it from tomorrow, for %d days, before the catch rots.") % int(Lines.rules().get("keep", 3)))
	_refresh_bait()
	_refresh()


## Pulls the line up (#737): its hooks are fish to keep, young ones and junk
## to throw back; a rotted line has only junk.
func _run_line(rotted: bool) -> void:
	_wait_left = -1.0
	_slip_left = -1.0
	_float_watch.stop()
	_scene.waiting = false
	var kind := str(_trip.get("kind", "shore"))
	var place := str(_trip.get("place", ""))
	var season := Seasons.now(_save)
	var small := float(Lines.rules().get("small", 0.35))
	var bait := Lines.bait_of(_save, _trip)   # issue #938: its fish fill more hooks, less junk
	_line_hooks = []
	var for_mode := []
	for i in Lines.hook_count(_rng):
		var hook := {}
		if rotted or _rng.randf() < float(Lines.rules().get("junk", 0.3)) * Bait.line_junk(bait):
			var junk := Junk.as_catch(Junk.pick_item("junk", kind, place, season, _rng), _rng)
			hook = {"keep": false, "fish": junk}
		else:
			var fish := Trip.pick(kind, _night, _rng, place, _weather(), season, 0.0, Trip.net_can_haul, str(_trip.get("water", "")), bait, false, TimeKeeper.is_dusk(_save))
			if fish.is_empty():
				continue
			if _rng.randf() < small:
				hook = {"keep": false, "fish": FishCatalog.young(fish)}
			else:
				hook = {"keep": true, "fish": fish}
		_line_hooks.append(hook)
		var item := str(hook.fish.get("item", hook.fish.get("id", "")))
		for_mode.append({"keep": bool(hook.keep), "art": FishCatalog.art(item, 16)})
	var d := WaterRead.difficulty_for(_night, _hash_band())
	_fight = FishFight.new({"id": "line", "line": true, "sections": [{"mode": "run_line", "difficulty": [d, d]}]}, _stage.pad_side())
	_fight.time_limit = 0.0
	_line_kept = []
	var mode := FightCatalog.create("run_line", _stage.pad_side(), {}, d)
	mode.set("hooks", for_mode)
	var left := int(_save.play.energy)
	_stage.play(mode, {
		"title": tr("Run the Line"),
		"body": tr(FightCatalog.entry("run_line").get("hint", "")) + ("\n" + tr("Left too long: the catch has rotted.") if rotted else ""),
		"footer": tr_n("%d energy bar left", "%d energy bars left", left) % left,
		"hold": FightStage.first_time_hold(_save, "run_line"),
	})
	Sound.play("splash")
	_refresh()
	_refresh_meter()


## The line's in (#737): the keepers kept go in as a haul, and it's gone.
func _line_haul() -> void:
	Lines.clear(_save, _trip)
	var names := []
	var xp := 0
	for i in _line_kept:
		var hook: Dictionary = _line_hooks[int(i)]
		if not bool(hook.keep):
			continue
		var c := _land(hook.fish, _fight.fight_accuracy())
		_haul.append(c)
		names.append(FishCatalog.display_name(hook.fish))
		xp += Skills.xp_for(hook.fish, _save)
	var levels := Skills.add_xp(_save, xp) if xp > 0 else 0
	SaveManager.save_local()
	_refresh()
	_stage.time_left = -1.0
	_stage.held = true
	_scene.locked = true
	if _haul.is_empty():
		_purse_only = true   # nothing to keep: the card just closes
		_dialog.open(null, tr("The line's in"), [tr("Nothing worth keeping on it.")], [tr("OK")], _stage.position + _stage.box_rect().get_center())
		return
	_catch = _haul[0]
	_stage.play_sound("catch")
	PadInput.buzz("catch")
	Sound.play("fanfare")
	var lines: Array = [", ".join(names)]
	if levels > 0:
		lines.append(tr("+%d XP. Level up! Level %d") % [xp, int(Skills.progress(_save).level)])
		Sound.play("coins")
	else:
		lines.append(tr("+%d XP") % xp)
	var art := FishCatalog.art(str(_catch.fish) + FishCatalog.age_suffix(_catch), 32)
	_dialog.open(art, tr_n("Hauled in %d catch!", "Hauled in %d catches!", names.size()) % names.size(),
		lines, [tr("Keep them all"), tr("Throw them back")], _stage.position + _stage.box_rect().get_center())


## The net he carries ({} for none).
func _net() -> Dictionary:
	return Gear.carried(_bag).get("net", {})


## Fishing from a boat here (spots.json 'boat'; the net is for boats only).
func _from_boat() -> bool:
	return str(SpotCatalog.spot(str(_trip.get("spot", ""))).get("boat", "shore")) != "shore"


func _toggle_net() -> void:
	_net_on = _net_button.button_pressed
	_net_button.text = tr("Net") if _net_on else tr("Rod")
	_net_button.add_theme_color_override("font_color", Color("ffd166") if _net_on else Color("eef6fa"))
	_net_button.add_theme_color_override("font_pressed_color", Color("ffd166"))
	_scene.say("cast", true)


## A fight is over (issue #950): the rod and reel wear; a net, a line and
## junk wear nothing. What breaks is taken out of the backpack and told
## after the fish.
func _wear(fish: Dictionary, seconds: float, snapped := false) -> void:
	if _net_on:
		return
	var broke := Wear.after_fight(_save, _bag, fish, seconds, snapped)
	if not broke.is_empty():
		_broken.append_array(broke)
		_store_bag()
	SaveManager.save_local()


## The card for gear that broke (issue #950).
func _show_broken() -> void:
	var e: Dictionary = _broken.pop_front()
	_broke_card = true
	_stage.held = true
	Sound.play("escape")
	var lines := [tr("Worn down to nothing, it broke. It's gone from your backpack.")]
	if Gear.kind_of(str(e.get("id", ""))) == "rod":
		lines.append(tr("Until you buy another, you fish with your old starter rod."))
	lines.append(tr("Markets sell new ones, and repair worn ones before they break."))
	_dialog.open(Gear.icon(str(e.get("id", ""))), tr("Your %s broke!") % tr(str(e.get("name", ""))), lines,
		[tr("Fish on")], _stage.position + _stage.box_rect().get_center())


func _after_pack() -> void:
	_stage.held = false
	_refresh()
	_after_fish()


## After a fish (caught or not): the next bite, or the end of the trip.
func _after_fish() -> void:
	_fight = null
	if not _broken.is_empty():
		_show_broken()
		return
	if int(_save.play.get("energy", 0)) <= 0:
		FirstCatch.done(_save)   # the out-of-energy card says what's next
		_trip_over()
	elif FirstCatch.due(_save):
		_first_catch()
	else:
		_next_fish()


## After his first fish, three suggestions, then no more guidance (issue
## #724; Deovandski: "a pop-up "Fish until you drop" or " Go to the market" or
## "sleep" And then from there we just let the user "loose"").
func _first_catch() -> void:
	FirstCatch.done(_save)
	SaveManager.save_local()
	var tips := CatchDialog.new()
	add_child(tips)
	tips.open(null, tr("Your first fish!"), [tr("What's next is up to you.")], [
		{"icon": HudIcons.icon("hook"), "text": tr("Fish")},
		{"icon": HudIcons.icon("market"), "text": tr("Market")},
		{"icon": HudIcons.icon("home"), "text": tr("Sleep")},
	], _stage.position + _stage.box_rect().get_center())
	# Short words, and the Go fishing button's glow going round them (#854;
	# Deovandski: "have the text say "Fish", "Market", "Sleep" and cycle the
	# highlight through them").
	Glow.on(tips.tiles())
	_stage.held = true
	tips.chosen.connect(_on_first_catch.bind(tips), CONNECT_ONE_SHOT)


func _on_first_catch(choice: int, tips: CatchDialog) -> void:
	tips.queue_free()
	_stage.held = false
	if choice == 1:
		MarketMenu.reopen = true   # the map opens on the market's menu
		_leave()
	elif choice == 2:
		_sleep()
	else:
		_next_fish()


## Eats the next bite he carries (issue #712): energy back, never during a
## fight, never past full.
func _eat() -> void:
	if _fight != null or _over:
		return
	var ate := Food.eat_carried(_save, _bag)
	if ate.is_empty():
		return
	Sound.play("coin")
	SaveManager.save_local()
	_refresh()


func _open_bag() -> void:
	if _pack.is_open() or _dialog.visible:
		return
	_stage.held = true
	_pack.open(_bag)


func _store_bag() -> void:
	_save.play.backpack = _bag.to_dict()
	Crafting.notice(_save, _bag)   # what he holds shows its recipes (issue #351)
	SaveManager.save_local()
	_refresh()


func _trip_over() -> void:
	if _over:
		return
	_over = true
	# Back from the Fishmonger (#812): the card again, without the sound.
	if not Market.came_back:
		Sound.play("energy_out")
	Market.came_back = false
	_stage.held = true
	_scene.locked = true
	# The trip stays open until he leaves (#802): a snack puts him back on
	# the line.
	SaveManager.save_local()
	_out_of_energy()


## The card when he's out of energy (#802; Deovandski: "instead of forcing
## the user to the market or to sleep when Sinoi runs out of energy, We show
## the Fishmonger, eat, sleep buttons then below it \"Back to X\" with X being
## the location they are in"): the town's Fishmonger and restaurant where
## there are, Sleep, and under them the way back to the map.
func _out_of_energy() -> void:
	var here := str(_save.get("location", ""))
	var names := []
	_over_actions = []
	if Market.has_market(here):
		names.append({"icon": HudIcons.icon("fishmonger"), "text": tr("Fishmonger")})
		_over_actions.append(_to_fishmonger)
	if Food.has_restaurant(here):
		names.append({"icon": HudIcons.icon("eat"), "text": tr("Eat")})
		_over_actions.append(_to_restaurant)
	var home := Inn.at_home(_save)
	names.append({"icon": HudIcons.icon("home" if home else "inn"), "text": tr("Sleep")})
	_over_actions.append(_sleep)
	_over_actions.append(_leave)
	# He can eat several things here before he picks (#818), so the card says
	# how much energy he has now, and what its X does.
	var energy := int(_save.play.get("energy", 0))
	var lines := [
		tr_n("%d fish caught this trip", "%d fish caught this trip", _caught) % _caught,
		tr("Backpack: %d/%d cells") % [_bag.used_cells(), _bag.size.x * _bag.size.y],
	]
	if energy > 0:
		lines.append(tr("Energy: %d%%") % Battery.share(energy, _save))
		lines.append(tr("Close this card to keep fishing."))
	_dialog.open(null, tr("Out of energy") if energy <= 0 else tr("Energy back"), lines, names, Vector2(-1, -1), [tr("Back to %s") % tr(str(Travel.place(here).get("name", here)))])
	_add_snacks(_dialog.extra())
	# The X (#818): back on the line with energy, else he stands by.
	_dialog.closable(_close_card)
	if _stand_button != null:
		_stand_button.visible = false


## The out-of-energy card's X (or B): with energy he fishes again; with none
## he stands by on the fishing screen while the Time Keeper goes on, until
## the player opens the card again or goes back to the map (#818).
func _close_card() -> void:
	if int(_save.play.get("energy", 0)) > 0:
		_standing_by = false
		_resume()
		return
	_standing_by = true
	_scene.say("tired", true)
	if _stand_button == null:
		# A plain button sized to its words: it floats over the box, with
		# no container to give it a width.
		_stand_button = Button.new()
		_stand_button.text = tr("Out of energy")
		_stand_button.add_theme_font_size_override("font_size", 8)
		_stand_button.custom_minimum_size = Vector2(60, 16)
		_stand_button.pressed.connect(_out_of_energy)
		add_child(_stand_button)
		_stand_button.resized.connect(_place_stand_button)
	_stand_button.visible = true
	_stand_button.reset_size()
	_place_stand_button.call_deferred()
	var pad := get_node_or_null("/root/PadInput")
	if pad != null and pad.uses_buttons():
		_stand_button.grab_focus.call_deferred()


## The button that brings the card back, in the middle of the fight box.
func _place_stand_button() -> void:
	if _stand_button == null or not _stand_button.visible:
		return
	_stand_button.position = (_stage.position + _stage.box_rect().get_center() - _stand_button.size / 2.0).round()


## The snacks in his backpack, on a reel like the travel options (#802;
## Deovandski: "Option A. … Have a carousel system like the travel options so
## we support multiple options"): a card per kind (its backpack art, its name,
## the energy a bite gives, the bites left). A tap on the card in view (A on a
## controller) eats it, and the card stays, so he can eat several before he
## picks what's next (#818: "I want to allow players to eat multiple items
## then take another action"). Nothing shows when he carries none.
func _add_snacks(box: VBoxContainer) -> void:
	var kinds := Food.snack_kinds(_bag)
	if kinds.is_empty():
		return
	var head := UiParts.small_label(Color("ffd166"))
	head.text = tr("Snacks in your backpack")
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(head)
	var reel := ReelPicker.new()
	reel.card_height = 34
	reel.triggers = true
	reel.tap_chooses = true
	var cards := []
	for k in kinds:
		cards.append(_snack_card(k))
	reel.set_cards(cards, clampi(_snack_at, 0, kinds.size() - 1))
	reel.chosen.connect(func(i: int):
		_snack_at = i
		_eat_snack(str(kinds[i].item)))
	box.add_child(reel)
	var how := UiParts.small_label(Color("9fc3d6"))
	how.text = tr("Pick a snack to eat it.")
	how.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var pad := get_node_or_null("/root/PadInput")
	how.visible = pad == null or not pad.uses_buttons()   # a controller has A on the card
	box.add_child(how)
	if pad != null and pad.uses_buttons():
		reel.grab_focus.call_deferred()


## A card on the snacks' reel.
func _snack_card(k: Dictionary) -> Control:
	var d := Food.dish(str(k.item))
	var box := HBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 3)
	var pic := TextureRect.new()
	pic.texture = FishCatalog.art(str(k.item), 16) if Food.is_made_snack(str(k.item)) else Gear.icon(str(k.item))
	pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	box.add_child(pic)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_child(UiParts.line(tr(str(d.get("name", k.item))), 7, Color("eef6fa")))
	var gives := UiParts.line(tr("+%d%% energy.") % Battery.share(Food.bars_for(_save, d), _save) + ("  ×%d" % int(k.left) if int(k.left) > 1 else ""), 6, Color("7fe0a0"))
	words.add_child(gives)
	box.add_child(words)
	return box


## A bite of `item`; the card stays, with the energy he has now (#818).
func _eat_snack(item: String) -> void:
	if Food.eat_carried(_save, _bag, item).is_empty():
		return
	Sound.play("coin")
	SaveManager.save_local()
	_refresh()
	_out_of_energy()


## Back to fishing after eating on the out-of-energy card (#802): the trip
## carries on, with no new fee.
func _resume() -> void:
	if int(_save.play.get("energy", 0)) <= 0:
		_out_of_energy()
		return
	_dialog.visible = false
	_standing_by = false
	if _stand_button != null:
		_stand_button.visible = false
	_over = false
	_stage.held = false
	_scene.locked = false
	SaveManager.save_local()
	_refresh()
	_next_fish()


## The town's fish section of the market. The trip stays open: Back from it
## comes back here, and the trip screen shows the card again (#812).
func _to_fishmonger() -> void:
	SaveManager.save_local()
	Market.after_trip = false
	Market.section = "market"
	Market.back_to = "res://scenes/trip.tscn"
	get_tree().change_scene_to_file("res://scenes/market.tscn")


## The town's restaurant over the trip screen; the card comes back after.
func _to_restaurant() -> void:
	var panel := RestaurantPanel.open(self, str(_save.get("location", "")))
	# Back to the card, with the energy the meal gave him (#818): he may eat
	# a snack too before he picks.
	panel.closed.connect(func():
		_bag = Bags.backpack(_save.play)   # a snack taken away is in it now
		_refresh()
		_out_of_energy())


## To bed: home or an inn (issue #126).
func _sleep() -> void:
	Trip.end(_save)
	SaveManager.save_local()
	SleepMenu.go_to_bed(self)


## Back (BackNav, issue #108): does nothing while a fish is on the line, so a
## stray swipe can't end a fight; otherwise it's "< Map".
## Waiting for a bite, A has nothing to press until the float goes under (it
## hooks the fish then), so no button takes the focus by itself (PadInput).
func pad_waits() -> bool:
	return not _over and not _standing_by


## The button strip: only what works now.
func prompts() -> Array:
	if _water_read.is_open():
		if _water_read.state != WaterRead.State.READING:
			return []   # the float is on its way
		return [["move", tr("Move")], ["ui_accept", tr("Cast here")], ["ui_cancel", tr("Skip")]]
	if _float_watch.is_biting():
		return [["ui_accept", tr("Hook it!")]]
	var out := [["move", tr("Move")]]
	if get_viewport().gui_get_focus_owner() != null:
		out.append(["ui_accept", tr("Select")])
	out.append(["ui_cancel", tr("Map")])
	return out


func go_back() -> bool:
	if _fight != null:
		return true
	if _dialog.has_x():   # the out-of-energy card: B is its X (#818)
		_dialog.close_x()
		return true
	if _water_read.is_open():   # B or Esc skips reading the water (#740)
		_water_read.skip()
		return true
	_leave()
	return true


## Leaving early ends the trip: the fee is spent, the energy left stays.
func _leave() -> void:
	if not _save.is_empty() and Trip.active(_save):
		Trip.end(_save)
		SaveManager.save_local()
	get_tree().change_scene_to_file("res://scenes/play_map.tscn")


func _refresh_meter() -> void:
	if _fight == null:
		return
	_stage.meter = _fight.fills.duplicate()
	_stage.meter_current = _fight.section
	_stage.meter_start = FishFight.START if _fight.section == 0 else 0.0
	_stage.time_limit = _fight.time_limit
	_stage.time_left = _fight.time_left if _fight.time_limit > 0.0 else -1.0


## The name of a spot that has its own (End Lake, issue #349), else "".
func _spot_name() -> String:
	for f in Travel.fishing(str(_trip.get("place", ""))):
		if str(f.get("spot", "")) == str(_trip.get("spot", "")) and str(f.get("name", "")) != "":
			return tr(str(f.name))
	return ""


## Landscape (#552): FightLayout's three columns, then the chips and the Fish
## sense row in the scene's column and the big Time Keeper on the right.
func _fit_landscape() -> void:
	if _stage == null:
		return
	_left_w = FightLayout.fit(self, _stage, _scene, _stage_top, _sky)
	_fit_rows()
	_place_tracker()
	_update_watch()


## The column the chips and the Fish sense row have at the left: the scene's, off
## the box, on a landscape screen; on a phone, what the quests at the top right
## leave (the whole width when nothing's there).
func _chips_column() -> float:
	if _left_w > 0.0:
		return _left_w
	return size.x if _stack.size.y <= 0.0 else _stack.position.x + 1.0


## The chips and the Fish sense row stay in their column (_chips_column()).
## The chips take its width (#672; Deovandski: "Chips should keep
## using more horizontal space when there is instead of wrapping"). The Fish
## sense row keeps the column's end while a full row of chips still fits beside
## it; otherwise it moves under the chips, or, wider than a phone's column,
## under the quests.
func _fit_rows() -> void:
	var rtl := is_layout_rtl()
	var column := _chips_column()
	var off := size.x - column
	var room := column - 6.0
	var has_chips := _chips_box != null and is_instance_valid(_chips_box)
	var has_sense := _sense_row != null and is_instance_valid(_sense_row)
	var sense_w := _sense_row.get_combined_minimum_size().x + 4.0 if has_sense else 0.0
	var beside := not has_sense or room - sense_w >= CHIPS_ROW
	if has_chips:
		# Never past the column (a narrow one wraps sooner instead of covering the box).
		var w := maxf(minf(CHIPS_MIN, room), room - sense_w if beside else room)
		var left := 3.0 + (off if rtl else 0.0)
		# Landscape: over the sky above the fight box too, when every row
		# then fits on one line there, above the meter.
		if _left_w > 0.0 and _stage != null:
			var stage := _stage.get_rect()
			var wide := (size.x - 3.0 - stage.position.x - 3.0) if rtl else (stage.end.x - 3.0 - 3.0)
			var line := _one_line(_chips_box)
			if line.x > w and line.x <= wide and _chips_box.offset_top + line.y <= stage.position.y + _stage.meter_top() - 2.0:
				w = line.x
				if rtl:
					left = size.x - 3.0 - w
				beside = not has_sense or room - sense_w >= line.x
		_chips_box.offset_left = left
		_chips_box.custom_minimum_size.x = w
		_chips_box.offset_right = left + w
	if has_sense:
		if not _sense_row.has_meta("left"):
			_sense_row.set_meta("left", _sense_row.offset_left)
			_sense_row.set_meta("tall", _sense_row.offset_bottom - _sense_row.offset_top)
		var top := _stage_top + 3.0
		var shift := 0.0 if rtl else off
		if _left_w <= 0.0 and sense_w > column and _stack.size.y > 0.0:
			top = _stack.end.y + 2.0
			shift = 0.0
		elif has_chips and not beside:
			top = _chips_box.offset_top + _chips_box.size.y + 2.0
		_sense_row.offset_top = top
		_sense_row.offset_bottom = top + float(_sense_row.get_meta("tall"))
		_sense_row.offset_left = float(_sense_row.get_meta("left")) - shift
		_sense_row.offset_right = -3.0 - shift


## The quests he tracks (#826; Deovandski: "it will appear on the main world
## map and fishing combat screens"), at the top right right below the header on
## every screen size (TopRight), under the performance counter while it's on.
## They only show: leaving for the Journal would end the trip.
func _refresh_tracker() -> void:
	if _tracker == null:
		_tracker = QuestTracker.new()
		_tracker.compact = true
		add_child(_tracker)
		_tracker.resized.connect(_place_tracker)
	_tracker.refresh(_save)
	_place_tracker.call_deferred()


## Where the performance counter goes (FpsGraph).
func counter_spot(box: Vector2) -> Vector2:
	return TopRight.at(self, _stage_top, box)


func _place_tracker() -> void:
	if _tracker == null or _placing_tracker:   # its own refresh below resizes it
		return
	_placing_tracker = true
	_counter = TopRight.counter_size(self)
	var want := _names_width()
	if _tracker.visible and want != _tracker.name_width:
		_tracker.name_width = want
		_tracker.refresh(_save)
	if want > 0.0:
		_check_tracker_height.call_deferred()
	_stack = TopRight.place(self, _stage_top, [_tracker])
	_placing_tracker = false
	_fit_rows()
	_update_watch()


## Once the names have their width and have wrapped (#859): so tall that they
## reach the Time Keeper or Sinoi's battery (the smallest phones with the
## counter on), the card goes back to the icons for these quests, this screen
## size and this language.
func _check_tracker_height() -> void:
	await get_tree().process_frame   # the names have their width now, and have wrapped
	if _tracker == null or not is_instance_valid(_tracker) or not _tracker.visible or _tracker.name_width <= 0.0:
		return
	_stack = TopRight.place(self, _stage_top, [_tracker])
	if _in_the_way(_tracker.get_global_rect()):
		_names_tall = _names_key()
		_place_tracker()


## What the names' fit depends on: the quests, the screen, the counter, the language.
func _names_key() -> String:
	return "%d|%s|%s|%s" % [Quests.tracked(_save).size(), size.round(), _counter, TranslationServer.get_locale()]


## How wide the quests' card is with their names: the map's card's width, on a
## landscape screen within the right column. 0 where they don't fit: icons only.
func _names_width() -> float:
	if _names_tall == _names_key():
		return 0.0
	if _left_w <= 0.0:
		return QuestTracker.WIDTH
	var width := minf(QuestTracker.WIDTH_LARGE, size.x - _stage.position.x - _stage.size.x - TopRight.MARGIN * 2.0)
	return width if width >= QuestTracker.NAMES_MIN else 0.0


## Would `r` (screen coordinates) cover what the scene has to show: the Time
## Keeper, Sinoi's battery or his status?
func _in_the_way(r: Rect2) -> bool:
	if _side_box != null and _side_box.visible and r.intersects(_side_box.get_global_rect()):
		return true
	if _status_card != null and is_instance_valid(_status_card) and _status_card.is_visible_in_tree() and r.intersects(_status_card.get_global_rect()):
		return true
	if _scene != null and _scene.battery_rect.size.x > 0.0 and r.intersects(Rect2(_scene.get_global_rect().position + _scene.battery_rect.position, _scene.battery_rect.size)):
		return true
	return _hits_watch(r)


## Whether `r` (screen coordinates) would cover the scene's Time Keeper or
## its name (the big one in landscape sits right of the box, out of the way).
func _hits_watch(r: Rect2) -> bool:
	if _watch_box == null or not is_instance_valid(_watch_box) or not _watch_box.visible:
		return false
	return r.grow(1.0).intersects(_watch_box.get_global_rect())


## Word of a legend here (#828): how many times as often this fish's legends bite.
func _legend_boost(fish: Dictionary) -> float:
	return Quests.legend_boost(_save, str(_trip.get("place", "")), str(fish.get("id", "")), int(_save.play.get("day", 1)))


## The width and height `box` takes with each of its rows on one line.
static func _one_line(box: Control) -> Vector2:
	var gap := float(box.get_theme_constant("separation"))
	var out := Vector2.ZERO
	var rows := 0
	for row in box.get_children():
		var c := row as Control
		if c == null or not c.visible:
			continue
		var size := c.get_combined_minimum_size()
		if c is HFlowContainer:
			size = Vector2.ZERO
			var h_gap := float(c.get_theme_constant("h_separation"))
			var n := 0
			for k in c.get_children():
				var kc := k as Control
				if kc == null or not kc.visible:
					continue
				var m := kc.get_combined_minimum_size()
				size.x += m.x + (h_gap if n > 0 else 0.0)
				size.y = maxf(size.y, m.y)
				n += 1
		out.x = maxf(out.x, size.x)
		out.y += size.y + (gap if rows > 0 else 0.0)
		rows += 1
	return out


## Moves the scene, the fight box and what sits on them down (or back up)
## to just under the top bar.
func _fit_top(top: Control) -> void:
	var want := maxf(STAGE_TOP, ceilf(top.position.y + top.size.y + 3.0))
	var shift := want - _stage_top
	if is_zero_approx(shift):
		return
	_stage_top = want
	_scene.scene_top = want
	_scene.queue_redraw()
	_stage.offset_top = want
	_sky.offset_top = want
	for c in _below_top:
		if is_instance_valid(c):
			c.offset_top += shift
			c.offset_bottom += shift
	# Landscape sizes hang on the top (issue #552).
	_fit_landscape()
