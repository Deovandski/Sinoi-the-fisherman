extends Control
## Play's world map (issue #58). From Home it opens on the whole world and
## zooms in to where Sinoi is; after a trip it opens at the road's framing,
## drifts to its usual spot and the pop-up zooms up softly; from anywhere else
## it opens in place (MapOpening, issues #297, #299).
## The place picked shows in one strip (TownStrip, white paper chapter 9,
## "Choosing a town"): its picture, the way there, its price and the button
## that goes; the small picture opens a big one with the rest (TownCard). A
## controller holds A to set out.
## His own town opens as a picture he walks through (CityView, white paper
## chapter 9): by itself when he arrives or leaves a shop, and from the strip
## when he comes from Home. Its docks open the fishing in a panel
## (_open_fishing()). A town without a view keeps its buttons in a pop-up
## (_popup), docked on the right of a wide screen.

signal fishing_chosen(place: String, fishing: Dictionary)

## The footer's least height (the season, day and weather buttons).
const FOOTER_MIN := 17.0
const ZOOM_TIME := 1.4
const ARRIVE_TIME := 0.6   # the drift to the usual spot after a trip (issues #297, #299)
const POP_TIME := 0.3      # the pop-up's soft zoom up after a trip (issue #299)
const FADE_TIME := 0.3     # the dark cover lifting after a trip (issue #301)
const POPUP_W := 136.0
## No room kept for a scroll bar (issue #401: it left a gap down the
## pop-up's right side): the pop-up scrolls by dragging, with the bar hidden,
## so its width never changes (issue #291).
const SCROLLBAR_W := 0.0
const INNER_W := POPUP_W - 8.0 - SCROLLBAR_W # the column's width
const SIDE_SLACK := 8.0                      # how far the pop-up must not fit before it changes side
## A wide screen (issue #532; Deovandski, 2026-12-11: "on bigger screens I
## think we should standardize to the city screen on the right side as a
## panel"): the pop-up docks on the right, full height, once the map keeps at
## least MAP_MIN beside it.
const MAP_MIN := 220.0
## The controller's tabs on this screen: "world" hops between places with the
## d-pad and the strip follows, "sinoi" is on his battery and warning cards
## (#836: "make sinoi warnings a group of its own where the user can select
## with LB/RB and press A to view a popup"), and "place" is the town itself
## (or the pop-up of one without a view). R1 goes world, place, Sinoi and
## round, L1 the other way; with the strip there's no place tab, the map is
## one selection. The right stick pans the map (#560).
var uses_shoulders := true
var _tab := "place"
## The panel's button he pressed last in his town ({"place", "what"}), so
## coming back from its screen starts on it.
static var _left_by := {}
var _city: CityView        # the town he's in, over the map (chapter 9), while _in_city
var _in_city := false
var _over := 0             # shops and wheels open over it (_over_town)
var _tracker_waits := false   # a town's card or pop-up has the tracker's room
var _fishing: OverlayPanel # the docks' panel over the town: Where, Zone, When, Go fishing
var _own_box: VBoxContainer   # the pop-up's own parts, while the docks' panel has their place
var _own_foot: VBoxContainer
## A held this long sets out: one press by mistake would cost him days.
const HOLD_GO := 0.55
var _strip: TownStrip      # the place picked: its picture, the way there, the button
var _card: TownCard        # its picture, big, while _card_open
var _card_open := false
var _hold := 0.0           # how long A has been held to set out
var _follow_in := 0        # frames until the map moves to the picked place
var _aimed := Vector2.ZERO   # the map's size when it last set off for a place
var _bar_h := 18.0         # where the top bar ends
var _zoom: TownZoom        # the way into the town and out of it
var _was_in := false       # the town showed last frame: it changes, and the zoom starts
var _seen := {}            # the map as it was last drawn (TownZoom.seen())
var _zoom_before := -1.0   # the map's zoom before he looked at another place
var _x: Button             # the pop-up's X
var _home: Button          # top left: "< Home", or his town's name while he looks elsewhere (#1067)

var _date: Button
## The footer's buttons on the right, kept the same width (issue #490).
var _same_size: Array = []
var _bottom: HFlowContainer
var _footer: ColorRect
var _scroll: ScrollContainer
var _map: MapView
var _status: HeaderMiddle
var _town_tag: PanelContainer   # the town he's in, over its picture on an upright screen
var _pack_button: Button
var _pack: PackOverlay
var _bag: Backpack
var _danger: DangerBar
var _forway: ForwayCard
var _mail: NoticeChips.Chip   # letters waiting for him at an embassy (#1148)
var _dock_side := 0.0   # how wide the docked panel is on a wide screen (#532), 0 when it isn't
var _sinoi_box: SinoiStatus   # Sinoi's status at the top left (issues #476, #640)
var _tracker: QuestTracker    # the quests he tracks, at the top right (#826, TopRight)
var _stack := Rect2()         # what the top right stack covers
var _battery: Battery         # Sinoi's battery card, in the header by the way back (#804)
var _itanema: ItanemaHandheld # Itanema at home, bottom left (#839)
var _device: Battery          # the device's own battery, top right (#804)
var _journal_dot: Control   # on the Journal button while a quest has news (#723)
var _popup: PanelContainer
var _box: VBoxContainer
var _foot: VBoxContainer   # what he came for (Go fishing, Travel), under the scroll: always in reach
var _selected := ""
var _side := ""   # the pop-up opened "above" or "below" its place, and stays there (issue #291)
var _way := Travel.DEFAULT_WAY   # how he travels (Travel.WAYS; issues #279, #282)
var _trip_shown := {}            # the trip in the open pop-up
var _kind := 0
var _zone_row: Control
var _water_note: Label   # what the picked water does to him (End Lake, Endlessboil)
var _go: Button
var _zoom_t := 0.0
var _zooming := true
var _zoom_time := ZOOM_TIME
var _anchor_from := Vector2(-1, -1)   # after a trip: where the place starts (issue #297)
var _opened := false   # the opening's chosen (first frame): no zooming before
## How far the docked panel has slid in, 0 to 1 (#606; Deovandski: "On larger
## screen when going to the world there is an empty nothing on the right
## side"): it slides in from the right with the zoom, so the map has the
## whole width while it's zoomed out and the panel's room fills as it lands.
var _dock_in := 1.0
var _fade: ScreenFade   # after a trip, the dark cover (issue #301)
var _from_zoom := 0.25


func _ready() -> void:
	theme = UiTheme.build()
	# A trip between towns that wasn't finished (the game closed on the road,
	# issue #253) picks up where it stopped.
	if not (SaveManager.data.play.get("journey", {}) as Dictionary).is_empty():
		get_tree().change_scene_to_file.call_deferred(JourneyScreen.SCENE)
		return
	# On the map he's on no trip: one that stopped some other way (the sharks
	# came, or the game was closed while he fished) ends here, for its card.
	DayLedger.end_trip(SaveManager.data)
	# Five days without sleep (crafting, resting until dusk): he collapses (#814).
	if Awake.collapses(SaveManager.data):
		get_tree().change_scene_to_file.call_deferred(CollapseScreen.SCENE)
		return
	# A loan shark's answer has flown back (issue #399): the Winga mail first.
	# Letters wait for him at an embassy: here he picks them up (issue #1148).
	var was_threatened := Loans.threatened(SaveManager.data)
	if LettersToSinoi.pick_up(SaveManager.data):
		SaveManager.save_local()
	if not was_threatened and Loans.threatened(SaveManager.data):   # the sharks' threat was among them (#1176)
		get_tree().change_scene_to_file.call_deferred("res://scenes/itanema.tscn")
		return
	var answers := Loans.replies_due(SaveManager.data)
	if not answers.is_empty() and not Loans.threatened(SaveManager.data):
		WingaMailScreen.start.call_deferred(self, "reply", str(answers[0]))
		return
	# Made it to 1025 A.G. (issue #321): the good ending, once; then the game goes on.
	if GoodEnding.due(SaveManager.data):
		GoodEnding.mark(SaveManager.data)
		SaveManager.save_local()
		get_tree().change_scene_to_file.call_deferred(GoodEnding.SCENE)
		return
	# Its first frame is drawn before it knows where to look (issue #301): it
	# showed the map's top left corner for a frame. After a trip a dark cover
	# hides it and lifts once the map is in place; otherwise the map stays
	# hidden for that frame.
	if MapOpening.peek() == MapOpening.ARRIVE:
		_fade = ScreenFade.cover(self)
	var bg := ColorRect.new()
	bg.color = Color("0d1b2a")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	_map = MapView.new()
	_map.visible = false   # until the opening places it (issue #301)
	_map.set_anchors_preset(Control.PRESET_FULL_RECT)
	_map.offset_top = 18
	_map.align = 0.0   # the map right under the top bar, no gap (issue #186)
	_map.fills = true
	_map.picked.connect(_on_picked)
	_map.town_zoomed.connect(_on_town_zoomed)
	_map.fish_picked.connect(_on_map_fish)
	fishing_chosen.connect(_on_fishing_chosen)
	add_child(_map)
	# The town he's in, laid over the map (_fit_city()).
	_city = CityView.new()
	_city.visible = false
	_city.entered.connect(_enter_pin)
	_city.moved.connect(_name_home)
	# Whatever took him there, not one frame of the other screen first.
	_city.visibility_changed.connect(func():
		(func():
			if _city.visible != _was_in:
				_fly_town(0.0)).call_deferred())
	add_child(_city)
	_zoom = TownZoom.new()
	add_child(_zoom)

	# A row that wraps onto a second line when a language runs long (#346);
	# the map starts under it either way.
	var top := UiParts.flow_row(4)
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 2
	top.offset_right = -2
	top.offset_top = 2
	top.offset_bottom = 15
	add_child(top)
	_home = UiParts.back_button(tr("< Home"), _on_home)
	top.add_child(_home)
	# Sinoi's battery in its yellow frame (#804), by the way back (Deovandski,
	# 2026-12-25: "move sinois battery meter … to the right of the home button
	# Because there's a empty spot right there"). His status sits under the
	# header when it shows.
	_battery = Battery.new()
	_battery.card = true
	_battery.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	Explain.attach(_battery, func() -> Dictionary: return Explainers.energy(SaveManager.data))
	NoticeChips.watch_taps(_battery, _open_sinoi.bind("energy"))
	_battery.set_meta("pad_focus", true)   # A on it opens his panel (#836)
	top.add_child(_battery)
	# His balls in the middle of the screen, the device's battery after them.
	_status = HeaderMiddle.new()
	_status.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(_status)
	# Settings, right of the energy (Deovandski, 2026-12-12: "add the settings
	# button on the world map as well to the right of the energy meter
	# top-right"). Dev Mode stays on the home screen's Settings only.
	var gear := SettingsGear.new()
	gear.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(gear)
	_pack = PackOverlay.new()
	add_child(_pack)
	_pack.changed.connect(_store_bag)
	_pack.closed.connect(_refresh_pack_count)

	# The quests he tracks (#826), at the top right right below the header.
	_tracker = QuestTracker.new()
	_tracker.opens_journal = true
	add_child(_tracker)
	_popup = PanelContainer.new()
	_popup.custom_minimum_size = Vector2(POPUP_W, 0)
	_popup.visible = false
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.1, 0.16, 0.94)
	style.border_color = Color("ffd166")
	style.set_border_width_all(1)
	style.set_content_margin_all(4)
	_popup.add_theme_stylebox_override("panel", style)
	add_child(_popup)
	_strip = TownStrip.new()
	_strip.visible = false
	_strip.turned.connect(_turn_way)
	_strip.pictured.connect(func(): _open_card(not _card_open))
	_strip.resized.connect(func():
		if _opened:
			_fit_map()
			_layout_footer())
	add_child(_strip)
	# A pop-up taller than the space above the footer scrolls (issue #188).
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var inside := VBoxContainer.new()
	inside.add_theme_constant_override("separation", 2)
	_popup.add_child(inside)
	inside.add_child(_scroll)
	_foot = VBoxContainer.new()
	_foot.add_theme_constant_override("separation", 0)
	inside.add_child(_foot)
	_own_foot = _foot
	_box = VBoxContainer.new()
	_own_box = _box
	_box.add_theme_constant_override("separation", 2)
	# Always the pop-up's full inside width: the chip rows (#284) are narrow,
	# so the column used to shrink to its widest row and the divider, the X
	# and the buttons stopped short (issue #286).
	# Exactly that width, scroll bar or not (no EXPAND): when the bar came
	# and went, the column changed width, the travel reel's cards rewrapped
	# and changed height, which brought the bar back, and so on forever in
	# one frame: the game froze (Deo, Tastyleaf to Endlessfog).
	_box.custom_minimum_size.x = INNER_W
	_box.set_meta("column_width", INNER_W)   # a long button wraps instead of widening the panel (FitButton)
	_box.size_flags_horizontal = Control.SIZE_FILL
	_scroll.add_child(_box)

	# The season and the day in one button on the left (issue #490; the season
	# was a badge top left, #154, then the season and the day were two buttons
	# in the middle, #186), and the backpack, Sinoi's level and the journal on
	# the right, all three the same size. The day button opens the calendar.
	# A footer of their own (issue #188): the map stops above it and the
	# place pop-up never covers it. It takes the space the map leaves.
	_footer = ColorRect.new()
	_footer.color = Color("0d1b2a")
	_footer.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_footer)
	# A row that wraps onto a second line when a language runs long (#346).
	_bottom = UiParts.flow_row(4)
	_bottom.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_bottom.offset_left = 4
	_bottom.offset_right = -4
	_bottom.minimum_size_changed.connect(func(): _layout_footer.call_deferred())
	_bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bottom)
	_date = UiParts.small_button("", func(): get_tree().change_scene_to_file("res://scenes/calendar.tscn"))
	_date.tooltip_text = tr("Calendar")
	_bottom.add_child(_date)
	# The space between the day on the left and the three on the right.
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bottom.add_child(gap)
	# The weather button went (issue #401): the place pop-up says what the
	# weather does there. The backpack (with how many fish are in it), Sinoi's
	# level and skills (gold when a skill point waits, issue #82) and the
	# journal moved down here from the top bar (issue #401).
	_pack_button = UiParts.small_button("", _open_pack)
	_pack_button.icon = HudIcons.backpack()
	_pack_button.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_bottom.add_child(_pack_button)
	# Hold anything to have it explained (issue #247).
	Explain.attach(_pack_button, func() -> Dictionary: return Explainers.backpack())
	var p := Skills.progress(SaveManager.data)
	var waiting := int(p.points) > 0
	var sinoi := UiParts.small_button(str(int(p.level)), func(): get_tree().change_scene_to_file("res://scenes/sinoi.tscn"))
	sinoi.icon = HudIcons.level(waiting)
	sinoi.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	sinoi.tooltip_text = tr("Level %d: a skill point to spend") % int(p.level) if waiting else tr("Level %d") % int(p.level)
	_bottom.add_child(sinoi)
	Explain.attach(sinoi, func() -> Dictionary: return Explainers.level(SaveManager.data))
	var journal := UiParts.small_button("", func():
		JournalBack.scene = "res://scenes/play_map.tscn"
		get_tree().change_scene_to_file("res://scenes/journal.tscn"))
	journal.icon = HudIcons.journal()
	journal.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	journal.tooltip_text = tr("Journal")
	_bottom.add_child(journal)
	# A gold dot while a quest has news (#723: a stranger's contract fell due).
	_journal_dot = UiParts.news_dot()
	journal.add_child(_journal_dot)
	Explain.attach(journal, func() -> Dictionary: return Explainers.journal())
	_same_size = [_pack_button, sinoi, journal]
	for b in [_date, _pack_button, sinoi, journal]:
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	Explain.attach(_date, func() -> Dictionary: return Explainers.today(SaveManager.data))
	_refresh_pack_count()

	_danger = DangerBar.new()
	add_child(_danger)
	# Forway's card, under the sharks' (issue #476).
	_forway = ForwayCard.new()
	add_child(_forway)
	# Letters waiting at an embassy while he's somewhere with none (issue #1148).
	_mail = NoticeChips.Chip.new(HudIcons.icon("mail"), "", "0", "gold")
	_mail.as_card(1, Vector2(DangerBar.W, 20))
	var letters := func() -> Dictionary: return {"title": tr("Winga mail"), "text": LettersToSinoi.text(SaveManager.data), "icon": HudIcons.icon("mail")}
	Explain.attach(_mail, letters)
	NoticeChips.watch_taps(_mail, func(): ExplainDialog.show_for(_mail, letters.call()))
	_mail.set_meta("pad_focus", true)
	add_child(_mail)
	# Sinoi's status, top left (issues #476, #640): it flashes while it shows.
	_sinoi_box = SinoiStatus.new()
	_sinoi_box.column = true   # cards one under another (#808)
	_sinoi_box.on_open = _open_sinoi   # a tap or A on a card opens his panel (#836)
	_sinoi_box.position = Vector2(2, 19)
	add_child(_sinoi_box)
	# Itanema at home, as a little handheld pet at the bottom left (issue
	# #839): her mood on its screen, its look the fight box's. A tap opens her panel.
	_itanema = ItanemaHandheld.new()
	_itanema.show_for(SaveManager.data)
	Explain.attach(_itanema, func() -> Dictionary: return {"title": tr("Itanema"), "text": ItanemaCare.about(SaveManager.data)})
	NoticeChips.watch_taps(_itanema, func():
		var panel := ItanemaPanel.open(self, str(SaveManager.data.get("location", "")))
		panel.closed.connect(_refresh_status))
	_itanema.set_meta("pad_focus", true)
	_itanema.visible = ItanemaCare.on_screen(SaveManager.data)   # hidden at home in Sanbi unless she's sad (#849)
	add_child(_itanema)
	# The big picture covers his cards while it's open.
	_card = TownCard.new()
	_card.visible = false
	_card.way_picked.connect(_pick_way)
	_card.refit.connect(_fit_map)
	add_child(_card)
	var pad := get_node_or_null("/root/PadInput")
	if pad != null:   # the strip shows the buttons in use
		pad.kind_changed.connect(func(_kind: String): _again.call_deferred())
		pad.glyphs_changed.connect(func(): _again.call_deferred())
	# The device's battery in the top bar is asked again now and then: the
	# browser answers late, and the phone drains (#804).
	var poll := Timer.new()
	poll.wait_time = 2.0
	poll.timeout.connect(func():
		poll.wait_time = 30.0
		if _device != null and is_instance_valid(_device):
			_device.show_device(DeviceBattery.read()))
	add_child(poll)
	poll.start()
	# The map and the cards start under the top bar, however tall its
	# buttons come out (issue #220).
	top.resized.connect(func():
		_bar_h = maxf(18.0, top.position.y + top.size.y + 1.0)
		_lay_strip()
		_place_cards())

	Sound.music_for("world")
	_map.here = str(SaveManager.data.get("location", Travel.start()))
	_selected = _map.here
	_refresh_status()
	await get_tree().process_frame
	var how := MapOpening.take()
	if str(how.mode) == MapOpening.WORLD:
		_left_by = {}
	match str(how.mode):
		MapOpening.WORLD:
			_from_zoom = _map.min_zoom()
			_zoom_time = ZOOM_TIME
			if AccessSettings.calm:
				# Reduce flashing and motion (#610): no zoom in, the map
				# opens where it settles.
				_from_zoom = 1.0
				_zooming = false
		MapOpening.ARRIVE:
			# Where the road screen left the place, at its zoom: the cut
			# doesn't move; it drifts to its usual spot while the pop-up
			# zooms up softly (issues #297, #299).
			_from_zoom = float(how.zoom)
			_zoom_time = ARRIVE_TIME
			_anchor_from = Vector2(how.at) - _map.global_position
		_:
			_from_zoom = 1.0
			_zooming = false
	if str(how.mode) != MapOpening.WORLD and CityViews.has(_map.here):
		# Straight into the town: after a trip, and back from any of its shops.
		_in_city = true
		_zooming = false
	_map.zoom = 1.0 if _in_city else _from_zoom
	_center(0.0)
	_opened = true
	_was_in = _in_city   # it opens in the town: no zoom
	_map.visible = true
	if not _zooming:
		_build_popup()
		_lift_cover.call_deferred()
		if _in_city and BoatChart.take_back():
			_open_fishing(_ocean())   # back from the boat chart (issue #432)
	elif (docked() or strip_on()) and str(how.mode) == MapOpening.WORLD:
		# The strip fades in with the zoom, and a docked panel slides in (#606).
		_dock_in = 0.0
		_build_popup()
		_place_popup()
	elif str(how.mode) == MapOpening.ARRIVE:
		_build_popup()
		_place_popup()
		_lift_fade.call_deferred()
	var sleep := SleepMenu.reopen   # a trip's end, or back from the tavern
	SleepMenu.reopen = ""
	var shops := MarketMenu.reopen   # back from a shop that shares its button
	MarketMenu.reopen = {}
	if HalfCruros.deliver(SaveManager.data):   # the guild's parcel, told in _news()
		SaveManager.save_local()
	# Forway's word on his loan: a notice, the guards, or the contract
	# fulfilled (issue #327). It comes before anything else on the map.
	if ForwayDebt.notice(SaveManager.data) != "":
		_forway_notice()
		return
	# The sharks organized (issue #680): told once, before anything else.
	if Loans.united_notice(SaveManager.data):
		_united_notice()
		return
	# Away from Sanbi for the first time: Itanema's handheld comes out, and a
	# pop-up points at it (issue #849).
	if ItanemaCare.needs_intro(SaveManager.data):
		_itanema_intro.call_deferred()
		return
	# Back from fishing or the road: the end of trip card. And the day in
	# review (#937) after a night with no bedtime scene (he collapsed). The
	# rest of the news comes as they close.
	var cards := DayReviewCard.show_due.bind(self, SaveManager.data, _news)
	if sleep != "":   # straight to bed: the night's own cards tell the trip (DayLedger.take_due)
		(func():
			open_sleep(sleep)
			(TopPanel.find(get_tree()) as SleepMenu).closed.connect(func(): cards.call_deferred())).call_deferred()
	elif not shops.is_empty() and city_on() and _city._index(str(shops.pin)) >= 0 and not DayLedger.due():
		(func():
			_open_shops(_city.pins[_city._index(str(shops.pin))], str(shops.shop))
			(TopPanel.find(get_tree()) as MarketMenu).closed.connect(func(): cards.call_deferred())).call_deferred()
	else:
		cards.call()


## What's new as the map opens, one thing at a time: the Half-Cruro guild's
## parcel handed over, a competition's result,
## a heads-up, a merchant's offer.
func _news() -> void:
	# The Half-Cruro guild's parcel, where it goes.
	var parcel := HalfCruros.news(SaveManager.data)
	if not parcel.is_empty():
		SaveManager.save_local()
		OverlayPanel.open(GuildParcelPanel.new(parcel), self)
		return
	# A fishing competition he took part in is over: where he placed (#725).
	var result := Competitions.due_result(SaveManager.data)
	if not result.is_empty():
		Competitions.settle(SaveManager.data, result)
		SaveManager.save_local()
		OverlayPanel.open(CompetitionPanel.result(result), self)
		return
	# A heads-up about the White Roundie festival, 20 and 10 days before (issue #164).
	var due := Roundies.due_notice(SaveManager.data)
	if not due.is_empty():
		Roundies.mark_seen(SaveManager.data, str(due.key))
		SaveManager.save_local()
		OverlayPanel.open(FestivalNotice.new(due), self)
		return
	# A heads-up about a fishing competition, 20 days before (#725).
	var comp := Competitions.due_notice(SaveManager.data)
	if not comp.is_empty():
		Roundies.mark_seen(SaveManager.data, str(comp.key))
		SaveManager.save_local()
		OverlayPanel.open(CompetitionPanel.notice(comp), self)
		return
	# Overheard at the tavern: merchants with room on their wagon (issue #282).
	var offer := Merchants.roll_town(SaveManager.data)
	SaveManager.save_local()
	if not offer.is_empty():
		_show_offer(offer)


## "Take care of Itanema on the go!", pointing at her handheld, the first
## time Sinoi is away from Sanbi (issue #849); told once.
func _itanema_intro() -> void:
	if _itanema == null or not ItanemaCare.needs_intro(SaveManager.data):
		return
	_itanema.visible = true
	_place_cards()
	ItanemaCare.intro_seen(SaveManager.data)
	SaveManager.save_local()
	PointerTip.open(self, _itanema, tr("Take care of Itanema on the go!"))


## The loan sharks talked to each other (issue #680; Deovandski: "the debt
## will be universal so to speak, and every loan shark will be going against
## Sinoi"): one debt now, and every shark collects it.
func _united_notice() -> void:
	var save: Dictionary = SaveManager.data
	var region := Loans.united_region(save)
	var lines: Array = [
		tr("A Winga drops a scrap of paper with four marks on it, one for each loan shark."),
		tr("They've talked. Every shark debt is one now, every shark collects it, and none of them deals or lends any more."),
	]
	lines.append(Money.text(tr("Owed to them all: %s."), [Loans.shark_owed(save, region)], 8, Color("e43b44")))
	var dialog := CatchDialog.new()
	add_child(dialog)
	var pic: Texture2D = HudIcons.icon("shark")
	var sheet := Sheet.open(Loans.shark_sprite(region))
	if sheet != null and sheet.texture != null and not sheet.frames.is_empty():
		var a := AtlasTexture.new()
		a.atlas = sheet.texture
		a.region = sheet.frames[0]
		pic = a
	dialog.open(pic, tr("The sharks have organized"), lines, [tr("OK")])
	Sound.play("bite")
	dialog.chosen.connect(func(_i: int):
		Loans.clear_united_notice(save)
		SaveManager.save_local()
		dialog.queue_free()
		_refresh_status(), CONNECT_ONE_SHOT)


## Forway's notice, the guards calling in the debt, or "Contract fulfilled"
## (issue #327), with the Forway guard; OK clears it.
func _forway_notice() -> void:
	var save: Dictionary = SaveManager.data
	var kind := ForwayDebt.notice(save)
	var lines: Array = []
	var title := ""
	match kind:
		"warning":
			title = tr("A Forway notice")
			lines.append(tr("A Forway official hands Sinoi a blue envelope with Forway's black seal: you're behind on your loan.") if bool(Loans.loans(save).get("forway_by_hand", false)) else tr("A Winga brings a blue envelope with Forway's black seal: you're behind on your loan."))
			lines.append(Money.text(tr("Forway's notice: pay something within %d days, and before you owe %s, or Forway calls the debt in.") % [maxi(ForwayDebt.days_left(save), 0), "%s"], [ForwayDebt.limit(save)], 8, Color("f77622")))
		"default":
			title = tr("Forway calls in the debt")
			lines.append(tr("Forway guards found Sinoi. His badge is flagged, and the guilds have been told."))
			var t := ForwayDebt.seized(save)
			if int(t.get("purse", 0)) > 0:
				lines.append(Money.text(tr("Took %s from his purse."), [int(t.purse)], 8, Color("c9dbe4")))
			if int(t.get("stored", 0)) > 0:
				lines.append(Money.text(tr("Took %s he stored with Forway."), [int(t.stored)], 8, Color("c9dbe4")))
			if int(t.get("gear", 0)) > 0:
				lines.append(tr_n("Seized %d of his belongings.", "Seized %d of his belongings.", int(t.gear)) % int(t.gear))
			if str(t.get("egua", "")) != "":
				lines.append(tr("Took his Egua."))
			if str(t.get("bag", "")) != "":
				lines.append(tr("Took his %s.") % tr(str(t.bag)))
			if int(t.get("trinkets", 0)) > 0:
				lines.append(tr_n("Seized %d trinket.", "Seized %d trinkets.", int(t.trinkets)) % int(t.trinkets))
			if bool(t.get("hearts", false)):
				lines.append(tr("The merchants have heard: his hearts are gone."))
			var owed := Loans.forway_owed(save)
			if owed > 0:
				lines.append(Money.text(tr("Still owed: %s. No more interest, but Forway takes %d%% of every sale.") % ["%s", roundi(Loans.garnish_share(save) * 100.0)], [owed], 8, Color("ffd166")))
			else:
				lines.append(tr("What they took covered it. His badge is clear, but Forway won't lend to him again."))
		_:
			title = tr("Contract fulfilled")
			lines.append(tr("The last pearl is paid. His badge is clear and the embassies serve him again, but Forway won't lend to him again."))
	var dialog := CatchDialog.new()
	add_child(dialog)
	dialog.open(_guard_picture(), title, lines, [tr("OK")])
	Sound.play("bite" if kind != "paid" else "fanfare")
	dialog.chosen.connect(func(_i: int):
		ForwayDebt.clear_notice(save)
		SaveManager.save_local()
		dialog.queue_free()
		_refresh_status(), CONNECT_ONE_SHOT)


## The Forway guard's first frame, for the notice.
static func _guard_picture() -> Texture2D:
	var guard := Sheet.open("res://assets/placeholder/characters/forway_guard")
	if guard == null or guard.texture == null or guard.frames.is_empty():
		return HudIcons.icon("embassy")
	var a := AtlasTexture.new()
	a.atlas = guard.texture
	a.region = guard.frames[0]
	return a


## The merchants' offer, heard at the tavern: take it (the reel opens on
## their wagon) or not now (it stays on the reel for today).
func _show_offer(offer: Dictionary) -> void:
	var card := RoadEventCard.new()
	add_child(card)
	Sound.play("bite")
	var to := str(offer.to)
	var hearts := Merchants.hearts(SaveManager.data, str(offer.at))
	var text := tr("At the tavern, Sinoi overhears merchants heading to %s. They have room on their wagon, and they'd take him along for free.") % tr(str(Travel.place(to).get("name", to)))
	if hearts > 0:
		text += " " + tr_n("(%d heart with the merchants here.)", "(%d hearts with the merchants here.)", hearts) % hearts
	card.show_event({"title": tr("Overheard at the tavern"), "text": text}, [{"text": tr("Ride along"), "ride": true}, {"text": tr("Not now")}])
	card.chosen.connect(func(choice: Dictionary):
		card.queue_free()
		if choice.get("ride", false):
			_way = "merchant"
			_on_picked(to), CONNECT_ONE_SHOT)


func _process(delta: float) -> void:
	_zoom.lift()
	_stick_hop(delta)
	_hold_go(delta)
	_lay_strip()
	_layout_footer()
	_keep_in_sight()
	_apply_dock()
	_fit_city()
	_name_home()
	_note_button()
	if _zooming and not _opened:
		pass
	elif _zooming:
		_zoom_t += delta
		var t := clampf(_zoom_t / _zoom_time, 0.0, 1.0)
		_map.zoom = lerpf(_from_zoom, 1.0, t * t * (3.0 - 2.0 * t))
		if _dock_in < 1.0:
			_dock_in = t * t * (3.0 - 2.0 * t)
			_apply_dock()
		_center(t * t * (3.0 - 2.0 * t))
		if _popup.visible:
			_place_popup()   # after a trip it's open already, and follows the place
		if t >= 1.0:
			finish_zoom()
	elif _popup.visible:
		_place_popup()
	_fly_town(delta)


## Into the town he's in, or out of it, whatever took him: the map zooms in on
## it and its picture comes into view, or the other way round (TownZoom).
func _fly_town(delta: float) -> void:
	if not _opened:
		return
	var starts := _city.visible != _was_in
	if starts:
		_was_in = _city.visible
		_zoom.start(_map, _city, _was_in, _seen)
	if _zoom.flying and not CityViews.has(_map.here):
		_zoom.stop()   # a town with no picture has its panel instead
	if not _zooming and (starts or _dock_in != _zoom.strip()):
		_dock_in = _zoom.strip()   # the strip goes and comes with the map
		_lay_strip()
		_layout_footer()
	if not _was_in:
		_seen = TownZoom.seen(_map)
	_zoom.fly(delta)


## The footer's height: the space the map leaves at its own size, at
## least FOOTER_MIN (issue #188).
func footer_height() -> float:
	var row := _bottom.get_combined_minimum_size().y + 4.0 if _bottom != null else 0.0
	return maxf(maxf(FOOTER_MIN, row), size.y - _bar_h - _map.map_size().y)


## The backpack, the level and the journal, as wide and tall as the biggest
## of them (issue #490: the journal, with only its icon, was smaller).
func _same_width() -> void:
	var w := 0.0
	var h := 0.0
	for b in _same_size:
		w = maxf(w, FitButton.natural_width(b, (b as Button).text))
		h = maxf(h, (b as Control).get_combined_minimum_size().y)
	# After each button's own deferred fit (FitButton sets its least width
	# that way), so this one is the last word; FitButton keeps a wider ask.
	for b in _same_size:
		(b as Control).set_deferred("custom_minimum_size", Vector2(w, h))


## The map stops at the footer, and the day and the buttons sit in it.
func _layout_footer() -> void:
	var h := footer_height()
	_map.offset_bottom = -h - _strip_h()
	_footer.offset_top = -h
	_footer.offset_bottom = 0
	# Its buttons in the middle of it, on one line or two (issue #346).
	var row := _bottom.get_combined_minimum_size().y
	_bottom.offset_top = -h + floorf((h - row) / 2.0)
	_bottom.offset_bottom = 0
	_place_cards()   # Itanema's handheld sits on the footer (#839)


## Puts Sinoi's place in the middle of the map, or, while an arrival eases
## out, on its way there from where the road screen left it (0 to 1).
func _center(k: float) -> void:
	if _anchor_from.x < 0.0:
		_map.center_on(_map.here)
		return
	# From exactly where the road screen had the map (even past the edge the
	# map normally stops at, so the cut doesn't jump) to the usual view.
	_map.center_on(_map.here)
	var to := _map.offset
	var from := _anchor_from - _map.map_pos(_map.here) * _map.zoom
	_map.offset = from.lerp(to, k).round()
	_map.queue_redraw()


## The dark cover after a trip, straight into the town: it lifts once the town
## has drawn a frame.
func _lift_cover() -> void:
	await get_tree().process_frame
	if _fade != null:
		_fade.lift(FADE_TIME)
		_fade = null


## After a trip: once the map has drawn a frame in place, the dark cover
## lifts as the map drifts and the pop-up zooms up (issues #299, #301).
func _lift_fade() -> void:
	await get_tree().process_frame
	_zoom_t = 0.0   # the drift starts as the cover lifts
	if _fade != null:
		_fade.lift(FADE_TIME)
		_fade = null
	_pop_in()


## The pop-up's soft zoom up after a trip (issue #299): it grows from a
## little smaller and fades in, from its middle.
func _pop_in() -> void:
	_popup.modulate.a = 0.0
	_popup.scale = Vector2(0.9, 0.9)
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(_popup, "modulate:a", 1.0, POP_TIME)
	tween.tween_property(_popup, "scale", Vector2.ONE, POP_TIME)


## Ends the zoom-in (a tap does this early) and shows the pop-up.
func finish_zoom() -> void:
	if not _zooming:
		return
	_zooming = false
	_map.zoom = 1.0
	_map.base_zoom = _map.zoom
	_dock_in = 1.0
	_apply_dock()
	_map.center_on(_map.here)
	if not _popup.visible:   # after a trip it opened with the map (issue #299)
		_build_popup()
	else:
		_refocus()


func _gui_input(event: InputEvent) -> void:
	if _zooming and event is InputEventMouseButton and event.pressed:
		finish_zoom()


func _on_picked(id: String) -> void:
	if _zooming:
		finish_zoom()
		return
	var tapped := id if id != "" else _map.here
	if id == _map.here and CityViews.has(id):
		enter_city()   # his own town on the map: into it
		return
	if id == "" and _card_open:
		_map.selected = "" if _selected == _map.here else _selected
		_open_card(false)   # a tap beside the big picture closes it
		return
	# The place already picked: its big picture, and closed again.
	if strip_on() and id == _selected:
		_open_card(not _card_open)
		return
	# Tapping the place whose pop-up is open closes it (issue #123).
	if _popup.visible and tapped == _selected and id != "":
		close_popup()
		return
	_look_at(tapped)
	_build_popup()
	_follow()


## The place shown: marked on the map, with the way there.
func _look_at(id: String) -> void:
	if _selected == _map.here and id != _map.here:
		_zoom_before = _map.base_zoom
	_selected = id
	_side = ""
	_map.selected = "" if _selected == _map.here else _selected
	_map.trip = Travel.find(_map.here, _selected, false, _today()) if _selected != _map.here else {}


static func _today() -> int:
	return int(SaveManager.data.get("play", {}).get("day", 1))


func _build_popup() -> void:
	if _fishing != null and is_instance_valid(_fishing) and not _fishing.is_queued_for_deletion():
		_fill_fishing()
		if _city.visible:
			_city.refresh(SaveManager.data)
		return
	if city_on():
		_show_city()
		return
	_city.visible = false
	_refresh_map_fish()
	_zone_row = null
	_go = null
	if strip_on():
		_popup.visible = false
		_fill_strip()
		_refocus()
		return
	_close_card()
	# Out at once: the old rows left for a frame
	# made the pop-up pick its side with twice the content.
	for child in _box.get_children():
		_box.remove_child(child)
		child.queue_free()
	for child in _foot.get_children():
		_foot.remove_child(child)
		child.queue_free()
	var place := Travel.place(_selected)
	# The place's name, with an X at the top right that closes the pop-up
	# (issue #123).
	var head := HBoxContainer.new()
	var title := UiParts.line(tr(str(place.get("name", _selected))), 9, Color("ffd166"))
	head.add_child(title)
	var x := Button.new()
	x.text = "X"
	x.tooltip_text = tr("Close")
	x.add_theme_font_size_override("font_size", 7)
	x.custom_minimum_size = Vector2(12, 11)
	x.focus_mode = Control.FOCUS_NONE
	x.pressed.connect(close_popup)
	x.add_to_group("close_button")   # the Back glyph in place of the X for controllers (issue #537)
	_x = x
	head.add_child(x)
	_box.add_child(head)
	# A fishing spot (issue #708): all he can do there is fish and sleep.
	if str(place.get("kind", "")) == "fishing_spot":
		_box.add_child(_small(tr("Fishing spot: all Sinoi can do here is fish and sleep.")))
	# With water to fish, the fishing's chips (the weather, the season, the
	# senses) go under "Go fishing nearby", so the rows up here are the town's
	# own: its market, its events (Deovandski, 2026-12-13).
	if Travel.fishing(_selected).is_empty():
		_build_fishing_chips()
		_build_place_row()
		_build_senses()
	else:
		_build_place_row()
	_build_places()
	_build_fishing()
	_popup.visible = true
	_popup.reset_size()
	_place_popup.call_deferred()
	_refocus()


## The fish chips moved to the map, under each place's name (Deovandski,
## 2026-12-13, #785: "just the fish chips, not the weather/season info as
## that appears when the user clicks the chip of the fish"). What's left in
## the card is a weather that changes the fights (a storm's harder ones): its
## icon and the hook (issues #145, #284).
func _build_fishing_chips() -> void:
	var save: Dictionary = SaveManager.data
	var kind := Weather.at(int(save.play.get("day", 1)), _selected)
	var fight := int(Weather.changes(kind).get("fight", 0))
	if fight == 0:
		return
	var row := FishChips.new(Weather.icon(kind), {"more": [], "fewer": [], "none": [], "fight": fight}, save, tr("%s today") % Weather.label(kind), Weather.describe(kind), true)
	row.place = _selected
	_box.add_child(row)


## Today's fish under every place's name on the map (#785).
func _refresh_map_fish() -> void:
	_map.fish_rows = MapFish.all(SaveManager.data)


## A fish chip on the map: its pop-up, priced at that place's market, with
## why it's biting more (the weather, the season).
func _on_map_fish(place: String, fish: String) -> void:
	var reasons := []
	for f in MapFish.at(SaveManager.data, place):
		if str(f.id) == fish:
			reasons = f.reasons
	FishPopup.show_for(self, fish, {"save": SaveManager.data, "place": place, "mark": 1, "reasons": reasons, "journal": true})




## A rebuilt panel loses its focus: on the place tab, give it back (#532).
func _refocus() -> void:
	_take_focus.call_deferred()


func _take_focus() -> void:
	if _zooming or not _on_buttons() or TopPanel.covers(self):
		return   # a panel over it keeps the focus (a deal in a wheel builds the pop-up again)
	if _tab == "place":
		set_tab("place")
	elif strip_on() and _tab == "world":
		get_viewport().gui_release_focus()


## Where, Zone, When and Go fishing: under the town's buttons in the pop-up, or
## in the docks' panel over the town (_open_fishing()).
func _build_fishing() -> void:
	var fishing := _fishing_here()
	if fishing.is_empty():
		return   # the place row's hook chip says so (issue #305)
	# Back from the boat chart (issue #432): Ocean again, as he left it.
	if BoatChart.take_back():
		for i in fishing.size():
			if str(fishing[i].kind) == "ocean":
				_kind = i
	_kind = clampi(_kind, 0, fishing.size() - 1)
	# A clear line between the places and the fishing (issue #186); the
	# energy is in the top bar now.
	if _fishing == null:
		_box.add_child(_divider(tr("Go fishing nearby")))
	_build_levels()
	# The fishing's chips, here under its heading (Deovandski, 2026-12-13).
	_build_fishing_chips()
	_build_senses()
	# A sliding switch (issue #241; Deovandski picked option A, 2026-12-04):
	# Where (the kind of water), so it's plain that one is picked. A place
	# with one kind of water says so instead. When is the Time Keeper (#467).
	_box.add_child(_switch_label(tr("Where")))
	if fishing.size() == 1:
		var only := HBoxContainer.new()
		only.alignment = BoxContainer.ALIGNMENT_CENTER
		only.add_theme_constant_override("separation", 3)
		var pic := TextureRect.new()
		pic.texture = HudIcons.icon(str(fishing[0].kind))
		pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		only.add_child(pic)
		var word := _small(tr("%s only") % Travel.fishing_name(fishing[0]))
		word.custom_minimum_size = Vector2.ZERO
		word.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		only.add_child(word)
		_box.add_child(only)
	else:
		var kinds := []
		for f in fishing:
			kinds.append({"text": Travel.fishing_name(f), "icon": HudIcons.icon(str(f.kind))})
		var where := SegmentSwitch.new(kinds, _kind)
		where.changed.connect(_on_where)
		_box.add_child(where)
		Explain.attach(where, func() -> Dictionary: return Explainers.where())
	# The ocean zone (issue #432): its name opens the boat chart.
	_zone_row = _build_zone_row(fishing)
	if _zone_row != null:
		_box.add_child(_zone_row)
		_zone_row.visible = str(fishing[_kind].kind) == "ocean"
	_water_note = _small("")
	_box.add_child(_water_note)
	_show_water_note(fishing[_kind])
	_build_when()
	_go = Money.button(tr("Go fishing: %s"), [Trip.fee_for(_selected, _with_zone(fishing[_kind]))], func(): fishing_chosen.emit(_selected, _with_zone(fishing[_kind])), 9)
	_foot.add_child(_go)
	Explain.attach(_go, func() -> Dictionary: return Explainers.go_fishing())
	if FirstCatch.flash(SaveManager.data) and _selected == _map.here:
		Glow.on([_go])   # a new game's nudge to go fish (#724)


## What a water does to him: End Lake's stink and Endlessboil's heat tire him.
func _show_water_note(fishing: Dictionary) -> void:
	_water_note.text = tr(str(fishing.get("energy_about", "")))
	_water_note.visible = _water_note.text != ""


## Where he fishes here: at a place split in two levels (Waterfall, #848)
## only the level he's on.
func _fishing_here() -> Array:
	return Levels.fishing_here(SaveManager.data, _selected)


## Waterfall's two halves (issue #848; Deovandski: "make a ticket as the
## player to pay a tool to ride the waterfall ride uptown"): which docks he's
## on, the elevator (its fare, his fish as goods) and the Cliff Walk (free,
## energy and time).
func _build_levels() -> void:
	if not Levels.has_levels(_selected):
		return
	var save: Dictionary = SaveManager.data
	var here := Levels.current(save, _selected)
	var up := here == "lower"
	_box.add_child(_small(tr("You're on the %s.") % Levels.name_of(_selected, here)))
	var row := UiParts.flow_row(2)
	var fare := Levels.fare(save, _selected)
	var ride := Money.button(tr("Elevator up: %s") if up else tr("Elevator down: %s"), [fare], _ride, 7)
	ride.disabled = int(save.get("pearls", 0)) < fare
	row.add_child(ride)
	Explain.attach(ride, func() -> Dictionary: return Explainers.elevator())
	var walk := UiParts.small_button(tr("Climb the Cliff Walk") if up else tr("Walk down the Cliff Walk"), _walk)
	var cost := Levels.walk_cost(save, _selected)
	walk.disabled = float(save.play.get("energy", 0)) - 1.0 + TimeKeeper.bar_left(save) < float(cost.get("bars", 0.0))
	row.add_child(walk)
	Explain.attach(walk, func() -> Dictionary: return Explainers.cliff_walk(cost))
	_box.add_child(row)


func _ride() -> void:
	_level_done(Levels.ride(SaveManager.data, _selected), "coins")


func _walk() -> void:
	_level_done(Levels.walk(SaveManager.data, _selected), "tick")


func _level_done(r: Dictionary, sound: String) -> void:
	if not bool(r.get("ok", false)):
		return
	SaveManager.save_local()
	Sound.play(sound)
	_kind = 0
	if str(r.get("outcome", "")) != "":
		get_tree().change_scene_to_file(Trip.scene_after_sleep(str(r.outcome)))
		return
	_build_popup()
	_place_popup.call_deferred()


## When (issue #467; Deovandski picked the clock over the Day/Night switch,
## 2026-12-10): one row (issue #482, his option A): the Time Keeper's watch,
## the half timehunk it is, and on the right the free way to move it on: by
## day wait until dusk, by night wait until dawn (a new day he's awake for).
## Resting until dusk (paid, his energy back) and sleeping are the place's
## Sleep.
func _build_when() -> void:
	var save: Dictionary = SaveManager.data
	_box.add_child(_switch_label(tr("When")))
	# The clock and the button share a line while both fit; a long caption
	# (German, Malay) moves the button under the clock, so the half timehunk's
	# name never shrinks to make room.
	var line := UiParts.flow_row(2)
	var clock := HBoxContainer.new()
	clock.add_theme_constant_override("separation", 2)
	clock.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var watch := TimeKeeperWatch.new(7)
	watch.minute = TimeKeeper.minute(save)
	clock.add_child(watch)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 0)
	var name_text := tr(TimeKeeper.now_name(save))
	var part_text := tr("Nighttime") if TimeKeeper.is_night(save) else tr("Daytime")
	words.add_child(UiParts.line(name_text, 8, Color("ffd166")))
	words.add_child(UiParts.line(part_text, 7, Color("d7e6ec")))
	# As wide as the half timehunk's name, so the row breaks instead of
	# shrinking it (Daytime / Nighttime may shrink a size, as a Line does).
	words.custom_minimum_size.x = ceilf(get_theme_default_font().get_string_size(name_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x)
	clock.add_child(words)
	line.add_child(clock)
	Explain.attach(words, func() -> Dictionary: return Explainers.when())
	var night := TimeKeeper.is_night(save)
	var wait := UiParts.small_button(tr("Wait until dawn") if night else tr("Wait until dusk"), func(): _wait("dawn" if night else "dusk"))
	wait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	wait.size_flags_horizontal = Control.SIZE_SHRINK_END | Control.SIZE_EXPAND
	line.add_child(wait)
	_box.add_child(line)


## Free: the clock goes on to dusk or dawn. A dawn is a new day (the loans
## grow, and the sharks may come); the map opens again on it.
func _wait(when: String) -> void:
	var r := TimeKeeper.wait_until(SaveManager.data, when)
	SaveManager.save_local()
	Sound.play("tick")
	if str(r.outcome) != "":
		get_tree().change_scene_to_file(Trip.scene_after_sleep(str(r.outcome)))
	elif when == "dawn":
		get_tree().change_scene_to_file("res://scenes/play_map.tscn")
	else:
		_build_popup()
		_place_popup.call_deferred()


## Where switched: the zone row shows for Ocean, and the fee follows.
func _on_where(i: int) -> void:
	_kind = i
	var fishing := _fishing_here()
	if i >= fishing.size():
		return
	_show_water_note(fishing[i])
	if _zone_row != null:
		_zone_row.visible = str(fishing[i].kind) == "ocean"
	if _go != null:
		Money.relabel(_go, tr("Go fishing: %s"), [Trip.fee_for(_selected, _with_zone(fishing[i]))])


## A fishing spot with the ocean zone he picked last (issue #432).
func _with_zone(spot: Dictionary) -> Dictionary:
	if str(spot.get("kind", "")) != "ocean":
		return spot
	var f := spot.duplicate()
	var zone := Waters.picked_zone(SaveManager.data, _selected)
	if zone != "":
		f["water"] = zone
	return f


## The Zone row (issue #432; Deovandski picked the boat chart): the zone
## he'll fish, a button that opens the chart, and the days at sea when it's
## farther out. None where the ocean has one zone.
func _build_zone_row(fishing: Array) -> Control:
	if Waters.zones(_selected).size() < 2:
		return null
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", 1)
	row.add_child(_switch_label(tr("Zone")))
	var zone := Waters.picked_zone(SaveManager.data, _selected)
	var button := UiParts.button(tr("%s ›") % tr(Waters.name_of(zone)), func(): BoatChart.open(self, _selected))
	row.add_child(button)
	Explain.attach(button, func() -> Dictionary: return {"title": tr("Zone"), "text": tr("The sea zone he sails to. It opens the boat chart: each zone fishes as its own water.")})
	var days := Waters.zone_steps(_selected, zone) * Waters.step_days()
	if days > 0:
		var line := UiParts.paragraph(tr_n("%d night on deck to get there, before he fishes.", "%d nights on deck to get there, before he fishes.", days) % days, 7, Color("feae34"))
		line.custom_minimum_size = Vector2(INNER_W, 0)
		row.add_child(line)
	return row


## The place's row (issue #305): what's special there, as chips. A Hash
## market (gold ▲), the White Roundie festival (on, or days to go), a White
## Roundie on the shore (tap: its screen), and at another place the waters
## it has (or a hook with ✕ for none; at his own place, only for none).
func _build_place_row() -> void:
	var row := NoticeChips.new(HudIcons.icon("pin"))
	var place := Travel.place(_selected)
	# Winga mail waits for him at this town's embassy (issue #1148).
	if LettersToSinoi.waiting(SaveManager.data) > 0 and _selected == LettersToSinoi.office(SaveManager.data):
		row.chip(HudIcons.icon("mail"), {"mark": "dot", "tone": "gold"}, {"title": tr("Winga mail"), "text": LettersToSinoi.text(SaveManager.data)})
	if Market.wants_hash(_selected):
		row.chip(FishCatalog.art("hash_sanbi", 12), {"mark": "up", "tone": "gold"},
			{"title": tr("Market"), "text": tr("Its market buys Hash fish, and pays extra.")})
	# Shiny fish (issue #360): bitten in Fost Run, or bought here for the looks
	# (Cruro's barterer dislikes them).
	var shiny := 0.0
	for f in Travel.fishing(_selected):
		shiny = maxf(shiny, Waters.shiny_chance(_selected, str(f.kind)))
	var cruro := Barter.at(_selected)
	if shiny > 0.0 or Market.likes_shiny(_selected) or cruro:
		var lines := []
		if shiny > 0.0:
			lines.append(tr("In Fost Run, about 1 fish in %d is a shiny one.") % roundi(1.0 / shiny))
		if Market.likes_shiny(_selected):
			lines.append(tr("Its market pays %d%% more for shiny fish, for the looks.") % roundi((Market.looks_factor(_selected) - 1.0) * 100.0))
		if cruro:
			lines.append(tr("Its Cruro dislikes shiny fish and would rather have Hash ones."))
		var mark := "up" if Market.likes_shiny(_selected) else ("down" if cruro else "")
		row.chip(FishCatalog.art("sabala" + FishCatalog.SHINY_SUFFIX, 12), {"mark": mark, "tone": "orange" if cruro else "gold"},
			{"title": tr("Shiny fish"), "text": " ".join(lines)})
	# A desert town pays more for every fish (issue #963).
	if Market.desert_factor(_selected) > 1.0:
		var extra := roundi((Market.desert_factor(_selected) - 1.0) * 100.0)
		row.chip(FishCatalog.art("sanbi", 12), {"mark": "up", "tone": "gold"},
			{"title": tr("Fish are rare here"), "text": tr("In the desert, fish are rare: its market pays %d%% more for every fish.") % extra})
	# The White Roundie festival (issue #164).
	if _selected == Roundies.festival_place():
		var today := int(SaveManager.data.play.get("day", 1))
		var left := Roundies.next_festival(today) - today
		if Roundies.festival_on(today):
			row.chip(HudIcons.icon("pennant"), {"mark": "dot", "tone": "gold"},
				{"title": tr("White Roundie festival"), "text": tr("The White Roundie festival is on!")})
		elif left <= 20:
			row.chip(HudIcons.icon("pennant"), {"text": "%dd" % left, "tone": "gold"},
				{"title": tr("White Roundie festival"), "text": tr_n("The White Roundie festival starts in %d day.", "The White Roundie festival starts in %d days.", left) % left})
	# Fishing competitions here (#725): on today, or within 20 days.
	for comp in Competitions.at_place(SaveManager.data, _selected):
		var c := Competitions.entry(str(comp.id))
		var days_left := int(comp.start) - int(SaveManager.data.play.get("day", 1))
		var about := Competitions.when_text(c, int(comp.start)) + " " + Competitions.type_text(str(c.type))
		if bool(comp.on):
			row.chip(HudIcons.icon("pennant"), {"mark": "dot", "tone": "gold"},
				{"title": tr(str(c.name)), "text": tr("On today!") + " " + about})
		elif days_left <= int(Competitions.data().get("notice_days", 20)):
			row.chip(HudIcons.icon("pennant"), {"text": "%dd" % days_left, "tone": "gold"},
				{"title": tr(str(c.name)), "text": about})
	# A White Roundie on the shore, in winter (issue #161): a tap visits it.
	if _selected == _map.here and Roundies.here(SaveManager.data, _selected):
		row.chip(HudIcons.icon("roundie"), {"tone": "gold"},
			{"title": tr("A White Roundie is on the shore!"), "text": tr("Pay it a visit.")},
			func(): get_tree().change_scene_to_file("res://scenes/roundie.tscn"))
	# The waters (at another place; his own has the Where switch).
	var fishing := Travel.fishing(_selected)
	if fishing.is_empty():
		var why := tr("Nothing to fish here yet.") if _selected == _map.here else tr("Nothing to fish there yet.")
		if str(place.get("water", "")) != "":
			why += " " + tr("Water: %s") % tr(str(place.get("water", "")))
		row.chip(HudIcons.icon("hook"), {"mark": "none"}, {"title": tr(str(place.get("name", _selected))), "text": why})
	elif _selected != _map.here:
		var kinds := []
		for f in fishing:
			kinds.append(Travel.fishing_name(f))
		for f in fishing:
			row.chip(HudIcons.icon(str(f.kind)), {}, {"title": Travel.fishing_name(f), "text": tr("Fishing: %s") % ", ".join(kinds)})
	_add_row(row)


## Sinoi at the top left of the map (issues #476, #640): the reusable
## SinoiStatus, kept clear of the stack at the top right.
func _refresh_sinoi_status() -> void:
	var room := get_viewport_rect().size.x - 6.0 - _stack.size.x - _dock_side
	_sinoi_box.refresh(SaveManager.data, room)


## The senses' rows (issue #305): the weather ahead after the eye (#147),
## then the fish Sinoi has a sense for by day and at night (#82), with
## whether the school is mostly young or adult (#45), and at night how often
## Hash fish bite here (#254). A fish opens its pop-up (#290).
func _build_senses() -> void:
	var save: Dictionary = SaveManager.data
	var ahead := Skills.forecast(save, _selected)
	if not ahead.is_empty():
		var row := NoticeChips.new(HudIcons.icon("eye"))
		for f in ahead:
			var label := "%s: %s" % [VrakiDate.short(int(f.day)), Weather.label(str(f.kind))]
			row.chip(Weather.icon(str(f.kind)), {}, {"title": label, "text": Weather.describe(str(f.kind))})
		_add_row(row)
	var sense := Skills.sense_at(save, _selected)
	var school := Skills.senses_school(save) and not Travel.fishing(_selected).is_empty()
	var today := int(save.get("play", {}).get("day", 1))
	for t in ["day", "night"]:
		if sense[t].is_empty() and not school:
			continue
		var row := NoticeChips.new(HudIcons.icon(t))
		for fish in sense[t]:
			var id := str(fish.id)
			row.chip(FishCatalog.art(id, 12), {}, {"title": tr(str(fish.name)), "text": tr("Fish sense: %s") % Skills.describe(fish)},
				func(): FishPopup.show_for(self, id, {"save": save, "place": _selected, "mark": 1, "reasons": []}))
		var band := Skills.hash_sense(save, _selected) if t == "night" else -1
		if band >= 0:
			var look := {"mark": "none" if band == 0 else ("up" if band <= 2 else ("dot" if band == 3 else "down")),
				"tone": {1: "red", 2: "orange"}.get(band, "")}
			row.chip(HudIcons.icon("hash"), look, {"title": tr("Hash fish"), "text": Skills.hash_text(band)})
		if school:
			var age := UiParts.small_label(Color("ffe08a"))
			age.text = Skills.school_text(FishCatalog.school(_selected, today, t == "night"))
			row.add_child(age)
		_add_row(row, true)


## The day he arrives and how many days that is, more on foot (issue #1066;
## Deovandski: "show what day it's going to be … when Sinoi Arrives").
func _arrives(trip: Dictionary) -> String:
	var days := _road_nights(trip, _way)
	return tr_n("Arrives %s (%d day)", "Arrives %s (%d days)", days) % [VrakiDate.short(int(SaveManager.data.play.get("day", 1)) + days), days]


## What he knows of the road: Danger sense (#253), the desert or no road at
## all (RoadEvents.warnings), and a booked escort, as chips; null for none.
func _road_row(trip: Dictionary) -> NoticeChips:
	var row := NoticeChips.new()
	var danger := Skills.senses_danger(SaveManager.data)
	if danger.count:
		var ahead := RoadEvents.encounters(int(SaveManager.data.play.get("day", 1)), trip, Travel.encounter_cut(SaveManager.data, _way), Crafting.has_lamp(SaveManager.data), Travel.fewer_bandits(_way), RoadEvents.met(SaveManager.data))
		var line := tr("Danger sense: the road looks quiet.") if ahead.is_empty() else tr_n("Danger sense: %d encounter on the way.", "Danger sense: %d encounters on the way.", ahead.size()) % ahead.size()
		if danger.names and not ahead.is_empty():
			var names := []
			for r in ahead:
				var met := tr(str(RoadEvents.event(str(r.id)).get("title", "")))
				# The ones his guards or a booked Forway escort meet say so (#968, #1140).
				names.append(tr("%s (escorted)") % met if RoadGuards.meets(SaveManager.data, _way, RoadEvents.event(str(r.id)), true) else met)
			line += " " + ", ".join(names) + "."
		var look := {"mark": "check"} if ahead.is_empty() else {"text": str(ahead.size()), "tone": "red"}
		row.chip(HudIcons.icon("danger"), look, {"title": tr("Danger sense"), "text": line})
	for w in RoadEvents.warnings(trip):
		row.chip(HudIcons.icon(str(w.icon)), ({"text": str(w.count), "tone": "orange"} if int(w.count) > 0 else {"mark": "check", "tone": "orange"}), {"title": str(w.title), "text": str(w.text)})
	if ForwayEscort.booked(SaveManager.data):   # issue #968
		row.chip(HudIcons.icon("pennant"), {"mark": "check"}, {"title": tr("A Forway escort"), "text": tr("A Forway guard goes with you on this trip, in the price. The Blue Wozens, the Aldemeri bandits and smugglers nearly always let you pass.")})
	if row.has_chips():
		return row
	row.free()
	return null


## The nights a trip takes: one a circle, and more on foot.
static func _road_nights(trip: Dictionary, way: String) -> int:
	var circles := int(trip.circles)
	var every := Travel.extra_night_every(way)
	return RoadEvents.nights_for(circles) + (circles / every if every > 0 else 0)


## Adds a notice row if it has chips (or, with `always`, a label).
func _add_row(row: NoticeChips, always := false) -> void:
	if row.has_chips() or (always and row.get_child_count() > 1):
		row.custom_minimum_size.x = float(_box.get_meta("column_width", INNER_W))
		_box.add_child(row)
	else:
		row.free()


## The places at Sinoi's spot as a row of icons (issue #186: the player
## learns the symbols; each screen says its name): the market (with a notice
## when it buys Hash fish), the inn or his home, the Forway embassy and the
## loan shark. Pressing one opens its screen.
func _build_places() -> void:
	# The town's services on one row (Market, Trader, Embassy, Loans, Tailor), and
	# where he stops on another (Sleep, Craft); Deovandski, issue #351.
	for group in ["town", "stop"]:
		var tiles: Array[Button] = []
		for s in TownServices.at(SaveManager.data, _selected):
			if str(s.group) != group:
				continue
			var tile := _place_button(str(s.id), str(s.name), str(s.caption), open_service.bind(str(s.id)), s.get("icon"))
			if str(s.shut) != "":
				tile.disabled = true
				tile.tooltip_text = str(s.shut)
			if str(s.shut) != "" or bool(s.done):
				tile.modulate = Color(1, 1, 1, 0.45)   # done today: it still opens, to say so
			tiles.append(tile)
			if str(s.id) == "market":
				TownShops.add_hash_badge(tile, _selected, SaveManager.data)   # while he carries a Hash fish (#880)
				# The first step "Sell a fish" (#880): the way to the Fishmonger glows,
				# unless Go fishing glows on this card (#885).
				if FirstCatch.market_glows(SaveManager.data, _selected):
					Glow.on.call_deferred([tile])   # once the row is on the screen
			elif str(s.id) == "home" and IntroQuests.glows(SaveManager.data, "home", _selected):
				Glow.on.call_deferred([tile])   # the intro line: Zico's gift to give (#887)
		# Four or more: rows of up to four, so the tiles keep room for their words (#576, #763).
		var rows := 1 if tiles.size() <= 3 else maxi(ceili(tiles.size() / 4.0), 2)
		var each := maxi(ceili(tiles.size() / float(rows)), 1)
		for part in range(rows).map(func(r): return tiles.slice(r * each, (r + 1) * each)):
			if part.is_empty():
				continue
			var row := UiParts.flow_row()   # long words (Portuguese on a wide screen) take another line
			for t in part:
				row.add_child(t)
			_box.add_child(row)


## Opens one of the town's services (TownServices' ids), from its tile or its
## pin.
func open_service(id: String) -> void:
	match id:
		"market", "fishmonger", "fishing_store", "camping", "steen", "eguas":
			_open_market(TownShops.section(id))   # the square has every stall, a shop its own
		"toys":
			_over_town(ItanemaPanel.open(self, _selected))
		"gels":
			_over_town(GelShopPanel.open(self, _selected))
		"goods":
			_over_town(GoodsShopPanel.open(self, _selected))
		"home":
			_open_home()
		"guild":
			get_tree().change_scene_to_file("res://scenes/guild.tscn")
		"eat":
			_open_restaurant()
		"craft":
			_open_craft()
		"science":
			_open_science()
		"inn":
			SleepMenu.go_to_bed(self)
		"shark":
			_over_town(SharkMenu.open(self, _selected))
		"styles":
			_over_town(TailorMenu.open(self, _selected))
		"embassy":
			_go_to_embassy()
		_:
			var scenes := {"barter": "barter", "festival": "festival", "lighthouse": "lighthouse", "fish_balls": "fish_balls", "prayer": "prayer", "roundie": "roundie"}
			if scenes.has(id):
				get_tree().change_scene_to_file("res://scenes/%s.tscn" % scenes[id])


## Into the embassy, onto a desk's pin when it's given (EmbassyDesk's names).
## Closed on Forrday, and in a town without a picture of it, the guard at the
## door has the word instead.
func _go_to_embassy(desk := "") -> void:
	if CityViews.has(_map.here) and not VrakiDate.is_rest_day(int(SaveManager.data.play.get("day", 1))) and not CityViews.way_to(_map.here, "embassy").is_empty():
		if not city_on():
			enter_city()
		_city.go_into("embassy", desk)
		return
	_open_desk(desk)


## A desk of the embassy over the town (EmbassyDesk). Closing it shows his
## purse, his backpack and what still waits at the desks.
func _open_desk(desk := "") -> void:
	EmbassyDesk.open(self, desk).closed.connect(func():
		_refresh_status()
		_refresh_pack_count()
		_build_popup())


## Where a service's pin is on the screen, for the wheel that opens around it
## (WheelMenu); INF when his town isn't showing.
func _pin_of(id: String) -> Callable:
	return func() -> Vector2: return _city.pin_spot(id) if city_on() else Vector2.INF


## A shop (ShopCounter and the like) or a wheel (WheelMenu) is open over the
## town: its card steps aside, and every deal shows on the map behind it, his
## energy, purse, warnings and backpack. A shop may lie over a wheel (MarketMenu).
func _over_town(shop: Control) -> void:
	_over += 1
	_city.hush(true)
	shop.tree_exiting.connect(func():
		_over -= 1
		_city.hush(_over > 0))
	for deal in ["changed", "closed"].filter(func(s): return shop.has_signal(s)):
		shop.connect(deal, func():
			_refresh_status()
			_refresh_pack_count()
			_build_popup()
			_place_popup.call_deferred())


## Home in Sanbi (issue #729): Itanema playing with her doll, the toys to
## give her, and bed.
func _open_home() -> void:
	_over_town(HomePanel.open(self, _pin_of("home")))


## The market's counter, on one shop's stalls (TownShops.SECTIONS), or on all
## of them with "".
func _open_market(section := "") -> void:
	Market.after_trip = false
	Market.section = section
	get_tree().change_scene_to_file("res://scenes/market.tscn")


## The wheel of the shops that share `pin` (TownMarkets), on `shop`.
func _open_shops(pin: Dictionary, shop := "") -> void:
	_over_town(MarketMenu.open(self, _map.here, pin, _pin_of("shops"), open_service, shop))


## Where he sleeps (SleepMenu.go_to_bed), `start` the slice it starts on.
func open_sleep(start := "") -> void:
	_over_town(SleepMenu.open(self, "", _pin_of("inn" if not Inn.at_home(SaveManager.data) else "home"), start))


## The intro quest line's card due now (issue #887; IntroCard): Zico's gift
## once the first three quests are done, and "What to do next?" at the end
## (issue #840). A card due after a step done at Home shows there instead.
func _intro_card() -> void:
	IntroCard.show_due(self)


## Sinoi's panel (#836): his battery and warning cards, opened at `id` (a
## tap on a card, or A on one in the Sinoi tab). Its buttons are what he can
## do about each here (_sinoi_actions).
func _open_sinoi(id: String) -> void:
	var panel := OverlayPanel.open(SinoiPanel.new(SaveManager.data, id, _sinoi_actions), self)
	# Back on the map, the card he opened it from takes focus again.
	panel.tree_exited.connect(func():
		if is_inside_tree() and _tab == "sinoi":
			for c in [_battery] + _sinoi_box.cards():
				if str(c.get_meta("status_id", "energy")) == id and c.is_visible_in_tree():
					c.grab_focus()
	)


## What Sinoi can do here about a card (#836): sleep for his battery and for
## staying up, eat where there's a restaurant, the market for his Steen, the
## embassy for what he stored with Forway. Nothing for the inn's buff.
func _sinoi_actions(id: String) -> Array:
	var here := str(SaveManager.data.get("location", ""))
	var sleep := [tr("Sleep"), func(): SleepMenu.go_to_bed(self)]
	match id:
		"energy":
			var out := [sleep]
			if Food.has_restaurant(here):
				out.append([tr("Eat"), _open_restaurant])
			return out
		"awake":
			return [sleep]
		"steen":
			return [[TownShops.called("steen"), _open_market.bind(TownShops.section("steen"))]] if Market.has_market(here) else []
		"bank":
			return [[tr("Embassy"), _go_to_embassy.bind(EmbassyDesk.STORE)]] if Loans.has_embassy(here) else []
		"itanema":
			return [[tr("Toy store"), func(): _over_town(ItanemaPanel.open(self, here))]] if ItanemaCare.has_store(here) else []
	return []


func _open_restaurant() -> void:
	_over_town(RestaurantPanel.open(self, _selected))


## The craft bench over the map (issue #351).
func _open_craft() -> void:
	var where := tr("At home in %s.") % tr(_selected) if Inn.at_home(SaveManager.data) else tr("In %s.") % tr(_selected)
	var bench := CraftPanel.open(self, where, "town", _pin_of("craft"))
	bench.closed.connect(func():
		if bench.outcome == "threat" or bench.outcome == "lost":
			get_tree().change_scene_to_file(Trip.scene_after_sleep(bench.outcome)))
	_over_town(bench)


## A place's button: its icon with a word under it ("Trader", "Sleep";
## Deovandski, 2026-12-05, issue #282). The tile is UiParts.icon_tile, the
## same as the road's night choices (issue #316).
## Forway's scientist over the map (issue #721).
func _open_science() -> void:
	var lab := ScientistPanel.open(self)
	lab.closed.connect(func():
		_refresh_status()
		_refresh_pack_count()
		_build_popup()
		_place_popup.call_deferred())


func _place_button(icon_name: String, name: String, caption: String, action: Callable, icon: Texture2D = null) -> Button:
	var b := UiParts.icon_tile(icon if icon != null else HudIcons.icon(icon_name), caption, name, action)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL   # each row shares its width out evenly
	b.set_meta("place", icon_name)
	Explain.attach(b, func() -> Dictionary: return TownShops.about(icon_name) if TownShops.at(_selected).has(icon_name) else Explainers.place(icon_name))
	return b


## A gold line with a heading in it, between parts of the pop-up.
func _divider(text: String) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 1)
	var line := ColorRect.new()
	line.color = Color("ffd166")
	line.custom_minimum_size = Vector2(0, 1)
	box.add_child(_gap(3))
	box.add_child(line)
	var label := UiParts.small_label(Color("ffd166"))
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(label)
	return box


func _gap(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	return c


# --- The place picked: the strip and its big picture ---------------------------------

## True while the picked place shows in the strip: any but a town he's in that
## has no view (its pop-up of buttons).
func strip_on() -> bool:
	return not city_on() and (_selected != _map.here or CityViews.has(_map.here))


## The strip for the picked place, and the big picture while it's open.
func _fill_strip() -> void:
	if _tab == "place":
		_tab = "world"
	_stop_hold()
	var save: Dictionary = SaveManager.data
	var own := _selected == _map.here
	var trip := {} if own else Travel.find(_map.here, _selected, false, _today())
	var ways := Travel.ways_for(save, trip) if not trip.is_empty() else []
	if not ways.is_empty() and not ways.has(_way):
		_way = "merchant" if ways.has("merchant") else str(ways[0])
	if not ways.is_empty():
		trip = Travel.trip_for(_map.here, _selected, _way, _today())   # each way has its road (#1130)
		_map.trip = trip
	_trip_shown = trip
	var why := ""
	if Travel.off_limits(_selected) and not own:   # a place he won't go to (issue #200)
		why = Travel.off_limits_text(_selected)
	elif not own and trip.is_empty():
		why = tr("No way there from here.")
	var notices := _into(VBoxContainer.new(), func():
		_build_fishing_chips()
		_build_place_row())
	var at := ways.find(_way)
	_strip.show_town({
		"save": save, "place": _selected, "name": tr(str(Travel.place(_selected).get("name", Travel.edge_land(_selected).get("name", _selected)))),
		"line": tr("Sinoi is here.") if own else (_arrives(trip) if not trip.is_empty() else ""),
		"day": int(save.play.get("day", 1)), "special": _gold(notices), "chips": notices.get_children() if own else [],
		"road": _road_row(trip) if not trip.is_empty() else null, "why": why, "way": _way, "trip": trip,
		"first": at <= 0, "last": at >= ways.size() - 1,
		"about": func() -> Dictionary: return {"title": Travel.way_name(_way, _trip_shown), "text": _way_words()},
		"go": _own_button() if own else (_travel_button(trip) if not trip.is_empty() else null),
	}, size)
	notices.free()
	if _card_open:
		_fill_card(ways, why)
	_strip.live = _tab == "world"
	_strip.lit(_tab == "world")


## Builds rows with the pop-up's own helpers (they add to _box) into `box`.
func _into(box: VBoxContainer, build: Callable) -> VBoxContainer:
	var was := _box
	_box = box
	build.call()
	_box = was
	return box


## Is something in these rows worth the trip (a gold chip: its market buys
## Hash fish, a festival, a competition)?
static func _gold(rows: Control) -> bool:
	for row in rows.get_children():
		for c in row.get_children():
			if c is NoticeChips.Chip and (c as NoticeChips.Chip).tone == "gold":
				return true
	return false


func _own_button() -> Button:
	var go := UiParts.button(tr("Go into %s") % tr(str(Travel.place(_selected).get("name", _selected))), enter_city, 9)
	go.set_meta("no_pad_focus", true)
	if FirstCatch.flash(SaveManager.data) or FirstCatch.market_glows(SaveManager.data, _selected) or IntroQuests.glows(SaveManager.data, "home", _selected):
		Glow.on.call_deferred([go])
	return go


func _travel_button(trip: Dictionary) -> Button:
	var cost := Travel.price_for(SaveManager.data, trip, _way)
	var go: Button
	if Travel.locked(SaveManager.data, _way):   # a way that isn't open to him yet: it doesn't say how
		go = UiParts.button(tr("Locked"), func(): pass, 8)
		go.disabled = true
	elif not Travel.can_climb(SaveManager.data, trip, _way):
		# On foot past Waterfall's cliff: the Cliff Walk takes energy he hasn't got.
		go = UiParts.button(tr("Too tired for the Cliff Walk"), func(): pass, 8)
		go.disabled = true
	elif int(SaveManager.data.get("pearls", 0)) < cost:
		# Just what it costs: his purse is in the top bar.
		go = Money.button(tr("Need %s"), [cost], func(): pass, 8)
		go.disabled = true
	elif cost > 0:
		go = Money.button(tr("Travel: %s"), [cost], _travel, 9)
	else:
		go = UiParts.button(tr("Travel: free"), _travel, 9)
	go.set_meta("no_pad_focus", true)
	Explain.attach(go, func() -> Dictionary: return Explainers.travel())
	if not go.disabled and IntroQuests.glows(SaveManager.data, "travel", _selected):
		Glow.on.call_deferred([go])   # the intro line: Go to Waterfall (#887)
	return go


## A line or two on the picked way.
func _way_words() -> String:
	var cliff := cliff_note(_way, _trip_shown, SaveManager.data)
	return way_note(_way, _trip_shown, SaveManager.data) + ("" if cliff == "" else " " + cliff)


## The big picture: what's special there under it; beside it every way to
## travel, today in his own town, or why he won't go.
func _fill_card(ways: Array, why: String) -> void:
	var wide := ScreenFit.landscape(size)
	var width := minf(TownCard.PIC_W + TownCard.SIDE_W + 16.0, size.x - 4.0) if wide else size.x
	var day := int(SaveManager.data.play.get("day", 1))
	_card.start(_selected, day, width, wide)
	_card.visible = true
	var own := _selected == _map.here
	if own:
		_card.picture.pressed.connect(enter_city)
	_into(_card.under, func():
		if why == "" or not Travel.off_limits(_selected):
			_build_fishing_chips()
			_build_place_row()
			_build_senses())
	_into(_card.side, func():
		# A fishing spot (issue #708): all he can do there is fish and sleep.
		if str(Travel.place(_selected).get("kind", "")) == "fishing_spot":
			_box.add_child(_small(tr("Fishing spot: all Sinoi can do here is fish and sleep.")))
		if own:
			var kind := Weather.at(day, _selected)
			_box.add_child(UiParts.line(tr("%s today") % Weather.label(kind), 8, Color("ffd166")))
			_box.add_child(_small(Weather.describe(kind)))
		elif why != "":
			# Him freezing, sweating or scared, then why (issue #200).
			if Travel.off_limits(_selected) and CityViews.has(_selected):
				var me := SinoiReaction.for_place(_selected)
				me.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
				_box.add_child(me)
			_box.add_child(_small(why))
			# A land past the map's edge (#1002): which way it lies, its nature.
			if Travel.is_edge(_selected):
				_box.add_child(_small(Travel.edge_text(_selected)))
		else:
			_box.add_child(_route_line(_trip_shown))
			_card.add_ways(SaveManager.data, ways, ways.find(_way), _trip_shown, _row_words)
			_box.add_child(_small(_way_words()))
			for w in RoadEvents.warnings(_trip_shown):
				var warn := _small(str(w.text))
				warn.add_theme_color_override("font_color", Color("feae34"))
				_box.add_child(warn))


## The way there, with the map's marching chevrons between the stops:
## "Cruro ›››› Tastyleaf" (Deovandski, 2026-12-05, issue #282). A longer way
## counts the places between (Deovandski, issue #292: "have Cruro >>>> X
## places >>>> Sweet lake to keep the UX compact"); hold the line for every stop.
func _route_line(trip: Dictionary) -> Control:
	var route := HFlowContainer.new()
	route.add_theme_constant_override("h_separation", 2)
	route.add_theme_constant_override("v_separation", 1)
	route.add_child(_stop_name(_map.here))
	var between: int = trip.legs.size() - 1
	var lane := 26.0 if between == 0 else 15.0   # shorter lanes when there's a count
	if between > 0:
		route.add_child(RouteChevrons.new(lane))
		var count := UiParts.small_label(Color("9fc3d6"))
		count.text = tr_n("%d place", "%d places", between) % between
		route.add_child(count)
	route.add_child(RouteChevrons.new(lane))
	route.add_child(_stop_name(_selected))
	var stops := [tr(str(Travel.place(_map.here).get("name", _map.here)))]
	for leg in trip.legs:
		stops.append(tr(str(Travel.place(str(leg.to)).get("name", leg.to))))
	route.mouse_filter = Control.MOUSE_FILTER_STOP
	Explain.attach(route, tr("The way there"), " › ".join(stops) + "\n" + tr_n("%d circle", "%d circles", int(trip.circles)) % int(trip.circles))
	route.set_meta("no_pad_focus", true)   # nothing to do on it (issue #1066)
	return route


## Opens the picked town's big picture (Y, a press on the small one, or a
## second tap on the town), or closes it.
func _open_card(on: bool) -> void:
	if on == _card_open or (on and not strip_on()):
		return
	Sound.play("ui_tap")
	if not on:
		_close_card()
		_follow()
		return
	_card_open = true
	_build_popup()
	_follow()


func _close_card() -> void:
	_card_open = false
	if _card != null:
		_card.visible = false


## The way before or after (L2 and R2, the strip's arrows).
func _turn_way(step: int) -> void:
	var ways := Travel.ways_for(SaveManager.data, _trip_shown) if not _trip_shown.is_empty() else []
	_pick_way(clampi(ways.find(_way) + step, 0, maxi(ways.size() - 1, 0)))


func _pick_way(i: int) -> void:
	var ways := Travel.ways_for(SaveManager.data, _trip_shown) if not _trip_shown.is_empty() else []
	if i >= ways.size() or str(ways[i]) == _way:
		return
	_way = str(ways[i])
	Sound.play("ui_tap")
	_fill_strip()


## Another input in hand: the strip with or without its buttons' glyphs. A
## finger or a mouse that's just pressing one keeps it until it lets go.
func _again() -> void:
	while is_inside_tree() and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		await get_tree().process_frame
	if is_inside_tree() and strip_on() and _strip.visible and (PadInput.uses_buttons() or _strip.glyphs):
		_fill_strip()


## The strip's place: under the top bar on a wide screen, over the footer on
## an upright one; the map keeps to the rest. Coming from Home it fades in with
## the zoom (_dock_in). The big picture hangs from it.
func _lay_strip() -> void:
	var on := (strip_on() or _zoom.flying) and _strip.get_child_count() > 0 and _opened
	_strip.visible = on
	_card.visible = on and _card_open and not _zooming
	if on:
		if strip_on() and _strip.wide != ScreenFit.landscape(size):
			_fill_strip()   # the window turned
		_strip.modulate.a = _dock_in
		# Only where it is and how wide: it's as tall as what it holds by itself.
		# Just filled, its words don't know their width yet and ask for a line a
		# word; a height read from it then covered the map for a frame.
		var edge := _bar_h - 1.0 if _strip.wide else size.y - footer_height()
		_strip.grow_vertical = Control.GROW_DIRECTION_END if _strip.wide else Control.GROW_DIRECTION_BEGIN
		for to in [[SIDE_LEFT, 0.0], [SIDE_RIGHT, size.x], [SIDE_TOP, edge], [SIDE_BOTTOM, edge]]:
			if _strip.get_offset(to[0]) != to[1]:
				_strip.set_offset(to[0], to[1])
	_fit_map()


## The map's edge at the strip's, and the big picture between them: again
## whenever the strip's height changes, before anything is drawn.
func _fit_map() -> void:
	var top := _bar_h + (roundf(_strip.size.y * _dock_in) if _strip.visible and _strip.wide else 0.0)
	if not is_equal_approx(_map.offset_top, top):
		_map.offset_top = top
	if _card.visible:
		var gap := 0.0 if not _strip.wide else 2.0
		var room := size.y - footer_height() - _map.offset_top - _strip_h() - gap * 2.0
		_card.size = _card.fit(room)
		var x := gap
		if not _strip.wide:
			_card.size.x = size.x
		_card.position = Vector2(x, _map.offset_top + gap if _strip.wide else _strip.position.y - _card.size.y + 1.0).round()


## The room the strip takes at the bottom of an upright screen.
func _strip_h() -> float:
	return roundf(_strip.size.y * _dock_in) if _strip != null and _strip.visible and not _strip.wide else 0.0


## The map goes along with the picked place, once the strip and the picture
## have their size: a controller's or the keyboard's always comes to the middle
## (Deovandski, 2026-12-26: "have the camera follow the current selection of
## the user"). A finger's or a mouse's moves the map only from its edge or from
## under something, so what he's pressing doesn't slide away.
func _follow() -> void:
	_follow_in = 2


func _keep_in_sight() -> void:
	# The strip or the legend took another height while it glides: to the new middle.
	var again := _follow_in == 0 and _map.gliding() and _map.size != _aimed
	if (_follow_in == 0 and not again) or _zoom.flying:
		return
	_follow_in = maxi(_follow_in - 1, 0)
	if _follow_in > 0 or not strip_on() or _zooming or _selected == "":
		return
	var free := Rect2(Vector2.ZERO, _map.size)
	if _card.visible:
		var over := Rect2(_card.position - _map.position, _card.size)
		if _strip.wide:
			free = free.grow_side(SIDE_LEFT, -over.end.x)
		else:
			free.size.y = over.position.y
			if free.size.y < 60.0:
				return   # it covers the map; the place waits where it is
	var margin := Vector2(24, 24).min(free.size / 3.0)
	var at := _map.screen_pos(_selected)
	var hidden := _corner_cards().any(func(r): return r.grow(6.0).has_point(at))
	if not again and not _on_buttons() and not hidden and Rect2(free.position + margin, free.size - margin * 2.0).has_point(at):
		return
	_aimed = _map.size
	_map.glide(_map.aim(_selected, free, _corner_cards()))


## A held on the map (a controller or the keyboard): the way there fills with
## gold, and full, he sets out. Let go sooner, he stays.
func _hold_go(delta: float) -> void:
	if _hold <= 0.0:
		return
	if not Input.is_action_pressed("ui_accept") or not strip_on() or _tab != "world" or TopPanel.covers(self):
		_stop_hold()
		return
	_hold += delta
	var k := clampf(_hold / HOLD_GO, 0.0, 1.0)
	_map.gold = k
	_strip.hold = k
	if k >= 1.0:
		_stop_hold()
		_travel()


func _stop_hold() -> void:
	_hold = 0.0
	if _map != null:
		_map.gold = 0.0
	if _strip != null:
		_strip.hold = 0.0


func _travel() -> void:
	var result := Travel.go(SaveManager.data, _selected, _way)
	if not result.ok:
		return
	_close_card()
	Sound.play("travel")
	# The road takes days and things happen on it (issue #253).
	JourneyScreen.begin(self, result.trip, _way)
	_way = Travel.DEFAULT_WAY


## A way's row in the big picture: what it gives, after its days when the
## ways take different roads (the ocean or Cruro, #1130).
func _row_words(id: String, trip: Dictionary) -> String:
	var perks := way_perks(id, trip)
	var ends := [str(trip.from), str(trip.to)]
	var shared := Travel.trip_for(ends[0], ends[1], "shared", int(trip.get("day", 0)))
	if shared.is_empty() or Travel.same_road(shared, "private"):
		return perks
	var days := _road_nights(trip, id)
	return tr_n("%d day.", "%d days.", days) % days + " " + perks


## What a way gives, in a few words (the reel's cards).
static func way_perks(id: String, trip: Dictionary) -> String:
	var wet := Travel.water(trip)
	match id:
		"walk":
			return TranslationServer.translate("Slower, and more trouble.") if wet == "none" else TranslationServer.translate("Free, slower, and more trouble.")
		"shared":
			if wet == "some":   # part of the way by boat (#994)
				return TranslationServer.translate("A bunk on the water, inns or campfires ashore.")
			return TranslationServer.translate("A bunk every night.") if wet == "all" else TranslationServer.translate("Inns, campfires or his camp.")
		"private":
			return TranslationServer.translate("A bunk every night. Guards.")
		"half_cruro":
			return HalfCruros.boat_words(SaveManager.data)
		"ride":
			return TranslationServer.translate("Faster: less trouble.")
		"ride_escort":
			return TranslationServer.translate("Less trouble. An escort.")
		"merchant":
			return TranslationServer.translate("An escort. Road inns at half price.")
	return ""


## A line on the picked way, under the reel (issues #279, #282).
static func way_note(id: String, trip := {}, save := {}) -> String:
	match id:
		"walk":
			if Travel.water(trip) != "none":
				return TranslationServer.translate("Not enough for the fare, so he works for it: every other circle takes an extra night, and trouble finds him more often.")
			return TranslationServer.translate("On foot: no fare, but every other circle takes an extra night, and trouble finds him more often.")
		"shared":
			if Travel.water(trip) == "some":   # #994
				return TranslationServer.translate("The kingdom's Shared Wagon and Boat: the plain fare, with a bunk on the water.") + " " + _wagon_company()
			if Travel.water(trip) == "all":
				return TranslationServer.translate("The kingdom's Shared Boat: the plain fare, with a bunk every night.")
			return TranslationServer.translate("The kingdom's Shared Wagon: the plain fare, and he sleeps where it stops.") + " " + _wagon_company()
		"private":
			return TranslationServer.translate("Dearer, with a bunk every night, and guards who deal with nearly any trouble.")
		"half_cruro":
			return TranslationServer.translate("The guild's own boat, with a crew the swamp lets by.") + " " + TranslationServer.translate("It ties up at the Old Wharf in Sanbi, the Half-Cruro Guest Hut in Cruro and the guild's house in Tastyleaf.")
		"ride", "ride_escort":
			var cut := TranslationServer.translate("His Egua halves the fare.") if Egua.fare_factor(save) > 0.0 else TranslationServer.translate("His Egua carries him for free.")
			return cut + (" " + TranslationServer.translate("The escort deals with nearly any trouble.") if id == "ride_escort" else "")
		"merchant":
			return TranslationServer.translate("The merchants take him for free, with their escort, and road inns cost half.")
	return ""


## Why bandits bother the Shared Wagon a little less (#1162).
static func _wagon_company() -> String:
	return TranslationServer.translate("Adventurers and guards often ride the wagon too, so bandits bother it a little less.")


## Going up or down Waterfall's cliff on the way (World Lore Q&A › Travel, Q12):
## on foot, the Cliff Walk's time and energy; otherwise the elevator's fare,
## which the price already counts. "" when the way has no cliff.
static func cliff_note(id: String, trip := {}, save := {}) -> String:
	if id == "merchant" or Levels.crossings(save, trip).is_empty():
		return ""
	if id == "walk":
		var c := Travel.cliff_walk(save, trip, id)
		return TranslationServer.translate("At Waterfall he takes the Cliff Walk, free but about %d minutes and %s energy bars.") % [int(c.minutes), String.num(float(c.bars), 1)]
	return TranslationServer.translate("The fare counts Waterfall's elevator: %d pearls.") % Travel.elevator_fares(save, trip, id)


## Sets out (pays the fee) and opens the trip, or says why not.
func _on_fishing_chosen(place: String, fishing: Dictionary) -> void:
	var result := Trip.start(SaveManager.data, place, fishing)
	if result.ok:
		SaveManager.save_local()
		Sound.play("cast")
		get_tree().change_scene_to_file("res://scenes/trip.tscn")
		return
	if str(result.reason) == "night":
		# The sharks came in a night at sea (issue #432): their scene, no trip.
		SaveManager.save_local()
		get_tree().change_scene_to_file(Trip.scene_after_sleep(str(result.outcome)))
		return
	_build_popup()
	if result.reason == "gear":
		_box.add_child(_small(Gear.missing_text(fishing, str(result.get("missing", "")))))
	elif result.reason == "tired":
		_box.add_child(_small(tr("Sinoi is out of energy. Sleep first.")))
		var sleep := Button.new()
		sleep.text = tr("Sleep")
		sleep.pressed.connect(func(): SleepMenu.go_to_bed(self))
		_box.add_child(sleep)
	else:
		_box.add_child(Money.text(tr("A trip costs %s; you have %s."), [Trip.fee_for(place, fishing), int(SaveManager.data.get("pearls", 0))], 7, Color("d7e6ec")))
		if Loans.has_embassy(_selected):
			_box.add_child(_small(tr("Short on pearls? The Forway embassy lends.")))
	_place_popup.call_deferred()


# --- His town as a picture (white paper chapter 9, "The city view") ------------------

## True while the town he's in shows over the map.
func city_on() -> bool:
	return _in_city and _selected == _map.here and CityViews.has(_map.here)


## Into the town he's in: from the strip, its marker on the map, or the place
## tab of a controller. The map zooms in on it (_fly_town()).
func enter_city() -> void:
	if _zooming:
		finish_zoom()
	_close_card()
	_look_at(_map.here)
	_in_city = true
	_tab = "place"
	Sound.play("ui_tap")
	_build_popup()


## Zooming the map in as far as it goes on his town goes into it (#1174).
func _on_town_zoomed() -> void:
	if CityViews.has(_map.here) and not CityViews.off and not city_on() and not _zooming:
		enter_city()


## Out of the town, onto the world map: its own pop-up, or (`world`) a place to
## choose.
func leave_city(world := false) -> void:
	_in_city = false
	_look_at(_map.here)
	_build_popup()
	if world:
		set_tab("world")
	_refresh_status()


func _show_city() -> void:
	_popup.visible = false
	_close_card()
	_city.visible = true
	_lay_strip()
	_fit_city()
	_city.show_town(SaveManager.data, _map.here)
	_refresh_status()
	_refocus()


## The town fills the map's room between the top bar and the footer.
func _fit_city() -> void:
	if not _city.visible:
		return
	if _town_tag != null and _town_tag.visible == ScreenFit.landscape(size):
		_refresh_status()   # the window turned: the town's name changes place
	_city.position = Vector2(0.0, _map.offset_top)
	var room := Vector2(size.x, size.y - _map.offset_top - footer_height())
	if _city.size != room:
		_city.size = room
	# On a short screen the town's card can reach up to the stack at the top
	# right: his quests make room for it then.
	var card := _city.card_rect()
	var reach := _stack.end.y + (_tracker.size.y + TopRight.GAP if _tracker_waits else 0.0)
	var from_x := size.x - TopRight.MARGIN - maxf(_stack.size.x, _tracker.size.x)
	var clash := card.size.y > 0.0 and card.position.y + _city.position.y < reach and card.end.x + _city.position.x > from_x
	if clash and _tracker.visible:
		_tracker.visible = false
		_tracker_waits = true
	elif _tracker_waits and not clash:
		_tracker_waits = false
		_tracker.refresh(SaveManager.data)


## He goes in where the picked pin is (CityView).
func _enter_pin(pin: Dictionary) -> void:
	match str(pin.service):
		"fish":
			_open_fishing(_kind_of(pin))
		"levels":
			_open_fishing(_kind)
		"road":
			# The world map on the first place that road goes to.
			_in_city = false
			select_place(str(pin.leads[0]))
		"inn":
			SleepMenu.first = str(pin.tier)
			open_service("inn")
		"shops":
			_open_shops(pin)
		"embassy":
			if str(pin.part) != "":
				_open_desk(str(pin.part))
			else:
				_go_to_embassy()
		_:
			open_service(str(pin.service))


## The dock's water among the ones he can fish from here (at Waterfall, only
## the level he's on).
func _kind_of(pin: Dictionary) -> int:
	var all := Travel.fishing(_map.here)
	var i := int(pin.get("fish", -1))
	return maxi(_fishing_here().find(all[i]), 0) if i >= 0 and i < all.size() else 0


func _ocean() -> int:
	var fishing := _fishing_here()
	for i in fishing.size():
		if str(fishing[i].kind) == "ocean":
			return i
	return 0


## The docks' panel over the town: today's fish, the water, the time and Go
## fishing, on the water of the dock he picked. Waterfall's elevator is in it.
func _open_fishing(kind: int) -> void:
	_kind = kind
	_fishing = OverlayPanel.open(OverlayPanel.new(), self)
	_fishing.add_to_group("fishing_panel")
	_fill_fishing()
	_fishing.tree_exiting.connect(func():
		_box = _own_box
		_foot = _own_foot
		_fishing = null)


func _fill_fishing() -> void:
	for c in _fishing.box.get_children():
		_fishing.box.remove_child(c)
		c.queue_free()
	_zone_row = null
	_go = null
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 2)
	_box.custom_minimum_size.x = INNER_W
	_box.set_meta("column_width", INNER_W)
	_foot = VBoxContainer.new()
	var head := HBoxContainer.new()
	head.add_child(UiParts.line(tr("Go fishing"), 9, Color("ffd166")))
	var x := UiParts.small_button("X", func(): _fishing.close())
	x.tooltip_text = tr("Close")
	x.add_to_group("close_button")
	head.add_child(x)
	_fishing.box.add_child(head)
	_fishing.box.add_child(_box)
	_fishing.box.add_child(_foot)
	_build_fishing()
	if _go != null:
		_go.set_meta("pad_start", true)
	_foot.visible = _foot.get_child_count() > 0


## Closes the place pop-up (its X, tapping the same place again, or back).
func close_popup() -> void:
	if city_on():
		leave_city()
		return
	# Docked, closing goes back to Sinoi's own place (issue #532); so does a
	# controller, whose selection needs somewhere to go.
	if not _zooming and _selected != _map.here and (docked() or _on_buttons()):
		to_town()
		return
	if _selected != _map.here:
		_glide_home()
	_popup.visible = false
	_look_at(_map.here)
	_tab = "world" if _on_buttons() else "place"
	if docked() and not _zooming:
		_build_popup()


## Back to the town he's in, from another place or from travelling: its panel,
## and the map over it at the zoom it had (issues #1058, #1067).
func to_town() -> void:
	_glide_home()
	_look_at(_map.here)
	_in_city = false   # the map on his town; from there, Home (or into the town)
	set_tab(_home_tab())
	_build_popup()


func _glide_home() -> void:
	if _zoom_before > 0.0:
		_map.base_zoom = _zoom_before
	_zoom_before = -1.0
	_aimed = _map.size
	_map.glide(_map.aim(_map.here, Rect2(Vector2.ZERO, _map.size), _corner_cards()))


## True while the controller or the keyboard is in use.
func _on_buttons() -> bool:
	var pad := get_node_or_null("/root/PadInput")
	return pad != null and pad.uses_buttons()


## The tab a controller is on in his own town, on the map.
func _home_tab() -> String:
	return "world" if strip_on() else "place"


## True while he looks at another place, or (on a controller) is on Sinoi's
## cards: Back is his town then, not the home screen.
func _away() -> bool:
	return _selected != _map.here or (_on_buttons() and _tab != _home_tab())


## The top left button says where Back goes (issue #1067; Deovandski: "instead
## of saying home it should say the city we're in").
func _name_home() -> void:
	# Docked, the panel always shows a place, and on a controller B is Home
	# from his town: no X there.
	if _x != null and is_instance_valid(_x):
		_x.visible = not (_selected == _map.here and (docked() or _on_buttons()))
	var words := "< " + _city.back_name() if city_on() and _city.back_name() != "" else tr("< Map") if city_on() else "< " + tr(str(Travel.place(_map.here).get("name", _map.here))) if _away() else tr("< Home")
	if str(_home.get_meta("prompt_text", _home.text)) == words:
		return
	_home.text = words
	_home.set_meta("prompt_text", words)
	var prompts_node := get_node_or_null("/root/Prompts")
	if prompts_node != null:
		prompts_node._decorate(_home)


func _on_home() -> void:
	if city_on() and _city.back():
		return   # out of the mountain, or the embassy, first
	if city_on():
		leave_city()
	elif _away():
		to_town()
	else:
		get_tree().change_scene_to_file("res://scenes/main.tscn")


## Back (BackNav, issue #108): closes the pop-up first, then goes home. A
## back that comes while the map is being panned, or just after, is the
## phone's edge-swipe back gesture caught by a pan that ran off the screen's
## edge (issue #196): it does nothing, so panning never leaves the map.
func go_back() -> bool:
	if _card_open:
		_open_card(false)
		return true
	if _on_buttons() or city_on():   # what the top left button says
		_on_home()
		return true
	if _map.panning():
		return true
	if strip_on() and _selected != _map.here:
		to_town()
	elif _popup.visible and not docked():
		close_popup()
	else:
		get_tree().change_scene_to_file("res://scenes/main.tscn")
	return true


## Above the place, inside the map; below it if there's no room above.
## The room Go fishing or Travel takes under the pop-up's scrolling part.
func _foot_h() -> float:
	_foot.visible = _foot.get_child_count() > 0
	return _foot.get_combined_minimum_size().y + 2.0 if _foot.visible else 0.0


func _place_popup() -> void:
	if city_on() or _fishing != null:
		return
	if docked():
		_dock_popup()
		return
	var at := _map.position + _map.screen_pos(_selected)
	# Under Sinoi's status at the top left (issue #476), when it shows.
	var status_h := (_sinoi_box.size.y + 2.0) if _sinoi_box.visible else 0.0
	var room := size.y - footer_height() - _map.position.y - status_h - 4.0 - 10.0 - _foot_h()
	_scroll.custom_minimum_size = Vector2(0, minf(_box.get_combined_minimum_size().y, maxf(room, 40.0)))
	var s := _popup.get_combined_minimum_size()
	# Above the place if it fits, else below; once open it stays on its side
	# unless that side truly stops fitting (a few pixels of change used to
	# flip it every frame, issue #291).
	var top := _map.position.y + 2.0 + status_h
	var bottom := size.y - footer_height() - 2.0
	var above := at.y - s.y - 12.0
	var below := at.y + 20.0
	if _side == "":
		_side = "above" if above >= top else "below"
	elif _side == "above" and above < top - SIDE_SLACK and below + s.y <= bottom:
		_side = "below"
	elif _side == "below" and below + s.y > bottom + SIDE_SLACK and above >= top:
		_side = "above"
	var pos := Vector2(at.x - s.x / 2.0, above if _side == "above" else below)
	pos.x = clampf(pos.x, 2.0, size.x - s.x - 2.0)
	# Never over the footer (issue #188).
	pos.y = clampf(pos.y, top, maxf(top, bottom - s.y))
	# Beside the cards at the top right (the sharks', Forway's), not under
	# them (issue #476): slide left while it reaches up to them.
	if _stack.size.y > 0.0 and pos.y < _stack.end.y + 2.0:
		pos.x = clampf(pos.x, 2.0, maxf(2.0, _stack.position.x - s.x - 4.0))
	_popup.position = pos.round()
	_popup.size = s
	_popup.pivot_offset = (s / 2.0).round()   # the soft zoom up grows from the middle


# --- Wide screens: the panel on the right (issue #532) ------------------------------

## The controller legend (issue #537). Docked, L1 and R1 are the tabs: on
## the world tab the d-pad moves between places, on the place tab between
## the panel's buttons.
func prompts() -> Array:
	if _zooming:
		return []
	if city_on() and _tab == "place" and _city.has_focus():
		return _city.prompts()
	var fish := [["ui_fish", tr("Today's fish")]] if _map.fish_rows.has(_fish_place()) else []
	var town := tr(str(Travel.place(_map.here).get("name", _map.here)))
	var back := ["ui_cancel", _city.back_name() if city_on() and _city.back_name() != "" else tr("Map") if city_on() else town if _away() else tr("Home")]
	var sides := ["tabs", tr("Map") + " · " + tr("Sinoi")]   # L1, then R1
	if _tab == "place":
		return [sides, ["move", tr("Move")], ["ui_accept", tr("Select")]] + fish + [back]
	if _tab == "sinoi":
		return [["tabs", tr("Map") if strip_on() else town + " · " + tr("Map")], ["move", tr("Move")], ["ui_accept", tr("Details")], back]
	if strip_on():
		return _strip_prompts(fish, back)
	var out := []
	if docked() or _popup.visible:
		out.append(["tabs", tr("Sinoi") + " · " + tr(str(Travel.place(_selected).get("name", _selected)))])
	out.append_array([["move", tr("Move")], ["ui_accept", tr("Open")]] + fish + [["zoom", tr("Zoom")], back])
	return out


## The strip's: how he travels, holding A to set out (or A into his town), Y
## for the big picture.
func _strip_prompts(fish: Array, back: Array) -> Array:
	var own := _selected == _map.here
	var out := [["move", tr("Move")]]
	if _strip.prev != null and not (_strip.prev.disabled and _strip.next.disabled):
		out.append(["ways", tr("How he travels")])
	if _strip.go != null and not _strip.go.disabled:
		out.append(["ui_accept", tr("Go in") if own else tr("Hold to travel")])
	out.append(["ui_explain", tr("Close the picture") if _card_open else tr("Picture")])
	out.append_array(fish)
	if own:
		out.append_array([["zoom", tr("Zoom")], ["tabs", tr("Sinoi")]])
	return out + [["ui_cancel", tr("Close")] if _card_open else back]


## On the world tab the d-pad moves between places, not between buttons, and
## while the map zooms in there's nothing to press yet: no focus then (PadInput).
func pad_waits() -> bool:
	return _zooming or _tab == "world"


## The place whose fish a controller's X opens: the one picked, or Sinoi's.
func _fish_place() -> String:
	return _selected if _selected != "" else _map.here


## True when the pop-up of a town with no view is a panel beside the map: on a
## wide enough screen.
func docked() -> bool:
	return not city_on() and not strip_on() and size.x >= MAP_MIN + POPUP_W + 6.0


## The map stops at the panel, and the cards at the top right move left of it.
func _apply_dock() -> void:
	var side := (POPUP_W + 4.0) * _dock_in if docked() else 0.0
	if not is_equal_approx(_map.offset_right, -side):
		_map.offset_right = -side
		_map.queue_redraw()
	_dock_side = side
	_place_stack()
	_style_panel()


## The panel: on the right, from under the top bar down to the footer.
func _dock_popup() -> void:
	var top := _map.offset_top + 1.0
	var h := maxf(size.y - footer_height() - top - 2.0, 40.0)
	# The scroll takes what's left after the panel's border and margins.
	_scroll.custom_minimum_size = Vector2(0, h - 10.0 - _foot_h())
	# Off to the right while it slides in with the zoom (#606).
	var away := (1.0 - _dock_in) * (POPUP_W + 4.0)
	_popup.position = Vector2(size.x - POPUP_W - 2.0 + away, top).round()
	_popup.size = Vector2(POPUP_W, h).round()
	_popup.pivot_offset = (_popup.size / 2.0).round()


## The panel's border says which tab a controller is on: bright on the place,
## dim on the world.
func _style_panel() -> void:
	var style := _popup.get_theme_stylebox("panel") as StyleBoxFlat
	if style == null:
		return
	var pad := get_node_or_null("/root/PadInput")
	var dim: bool = docked() and pad != null and pad.uses_buttons() and _tab != "place"
	var want := Color("5a6988") if dim else Color("ffd166")
	if style.border_color != want:
		style.border_color = want


## The controller's tabs (L1/R1) and, on the world tab, hopping between
## places with the d-pad, the left stick or the arrow keys.
func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or _zooming or TopPanel.covers(self):
		return   # a panel or a card over the map has the buttons (issue #1057)
	var pad_event := event is InputEventJoypadButton or event is InputEventJoypadMotion or event is InputEventKey
	if not pad_event or not event.is_pressed() or event.is_echo():
		return
	if _zoom.flying and not event is InputEventJoypadMotion:
		_zoom.stop()   # a button does what it does where he's going
	# In his town, X is what he came for: the docks.
	if event.is_action_pressed("ui_fish") and city_on():
		if _city.dock() >= 0:
			_city.pick(_city.dock(), true)
			_city.enter()
		get_viewport().set_input_as_handled()
		return
	# Today's fish at the picked place, as a group (#789).
	if event.is_action_pressed("ui_fish") and _map.fish_rows.has(_fish_place()):
		OverlayPanel.open(MapFishPanel.new(_fish_place()), self)
		get_viewport().set_input_as_handled()
		return
	# Zoom the map by hand (issue #939).
	if not city_on() and (event.is_action_pressed("zoom_in") or event.is_action_pressed("zoom_out")):
		_map.zoom_by(MapView.STEP if event.is_action_pressed("zoom_in") else 1.0 / MapView.STEP)
		get_viewport().set_input_as_handled()
		return
	var step := PadTabs.step(event)
	if step != 0:
		# The tabs go round: world, place, Sinoi (#836); with the strip the map is
		# one selection, so just the map and Sinoi.
		var order := ["world", "sinoi"] if strip_on() else ["world", "place", "sinoi"]
		var to: String = order[posmod(order.find(_tab) + step, order.size())]
		if to == "place" and _selected == _map.here and CityViews.has(_map.here):
			enter_city()
		else:
			set_tab(to)
		get_viewport().set_input_as_handled()
		return
	if _tab != "world":
		return
	if event.is_action_pressed("ui_explain") and strip_on():
		_open_card(not _card_open)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventJoypadMotion and event.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
		# _stick_hop() reads the stick: each small movement of it is an event (#1061).
		if absf(event.axis_value) > 0.5:
			get_node("/root/PadInput").use("pad")
		if not event.device in _sticks:
			_sticks.append(event.device)
		get_viewport().set_input_as_handled()
		return
	var dir := Vector2.ZERO
	if event.is_action_pressed("ui_left"):
		dir = Vector2.LEFT
	elif event.is_action_pressed("ui_right"):
		dir = Vector2.RIGHT
	elif event.is_action_pressed("ui_up"):
		dir = Vector2.UP
	elif event.is_action_pressed("ui_down"):
		dir = Vector2.DOWN
	if dir != Vector2.ZERO:
		_hop(dir)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_accept"):
		if _selected == _map.here and CityViews.has(_map.here):
			enter_city()
		elif not strip_on():
			set_tab("place")
		elif _strip.go != null and not _strip.go.disabled:
			_hold = 0.0001
		get_viewport().set_input_as_handled()


## To the next place in direction `dir`, any way a stick can point.
func _hop(dir: Vector2) -> void:
	var to := next_place(_selected if _selected != "" else _map.here, dir)
	if to != "":
		select_place(to)


var _steps := StickSteps.new()
var _sticks: Array[int] = []   # the controllers heard from, besides the connected ones


## The left stick hops from place to place, one a push, slowly while held
## (issue #1061).
func _stick_hop(delta: float) -> void:
	if _tab != "world" or _zooming or not is_visible_in_tree() or TopPanel.covers(self):
		_steps.rest()
		return
	var at := Vector2.ZERO
	for device in Input.get_connected_joypads() + _sticks:
		var s := Vector2(Input.get_joy_axis(device, JOY_AXIS_LEFT_X), Input.get_joy_axis(device, JOY_AXIS_LEFT_Y))
		if s.length() > at.length():
			at = s
	var dir := _steps.step(at, delta)
	if dir != Vector2.ZERO:
		_hop(dir)


## "world": the d-pad hops between places (no focus); "place": the panel's
## first button takes focus; "sinoi": his battery card does, and the d-pad
## moves down his warning cards (#836).
func set_tab(tab: String) -> void:
	_tab = "world" if tab == "place" and strip_on() else tab
	tab = _tab
	# His own town on the place tab is the town itself; choosing where to
	# travel is the world map's.
	if tab == "world" and _in_city and _on_buttons() and not _zooming:
		_in_city = false
		_build_popup()
	if tab == "sinoi":
		_close_card()
	_strip.live = tab == "world"
	_strip.lit(tab == "world" or not _on_buttons())
	if not _on_buttons() or _zooming:
		return   # touch and the mouse have no tabs; the zoom's end gives the focus
	var pad := get_node("/root/PadInput")
	for c in [_battery] + _sinoi_box.cards():
		pad._allow_focus(c, tab == "sinoi")
	if tab == "world":
		get_viewport().gui_release_focus()
	else:
		if tab == "place" and not _popup.visible and not city_on():
			_build_popup()
		pad.go_to(pad_first())
	_style_panel()


## Where a controller starts (PadInput): his battery on the Sinoi tab; the
## town he's in; the pop-up of one with no view on the button he left it by,
## else its first.
func pad_first() -> Control:
	if _tab == "sinoi":
		return _battery
	if city_on():
		return _city
	var pad := get_node("/root/PadInput")
	if str(_left_by.get("place", "")) == _selected:
		for c in pad._focusables(_popup):
			if pad._what(c) == str(_left_by.what):
				return c
	return pad._first_focusable(_popup)


## Keeps the panel's button he's on, for when he comes back (_left_by).
func _note_button() -> void:
	if not _on_buttons() or _selected != _map.here:
		return
	var on := get_viewport().gui_get_focus_owner()
	if on != null and _popup.is_ancestor_of(on):
		_left_by = {"place": _selected, "what": get_node("/root/PadInput")._what(on)}


## Shows `id` in the strip, and keeps it in sight on the map.
func select_place(id: String) -> void:
	_look_at(id)
	_build_popup()
	_follow()


## The nearest place from `from` in direction `dir` (a unit vector), on the
## map's screen: the closest one within 60 degrees of it, or "".
func next_place(from: String, dir: Vector2) -> String:
	var at := _map.map_pos(from)
	var best := ""
	var best_score := INF
	for p in Travel.places() + (Travel.edge_lands() if _map.edge_lands else []):   # and the lands past the edge (#1002)
		var id := str(p.id)
		if id == from:
			continue
		var d := _map.map_pos(id) - at
		var dist := d.length()
		if dist <= 0.0:
			continue
		var cos_a := d.normalized().dot(dir)
		if cos_a < 0.5:
			continue
		var score := dist * (2.0 - cos_a)
		if score < best_score:
			best_score = score
			best = id
	return best


func _refresh_status() -> void:
	var play: Dictionary = SaveManager.data.get("play", {})
	_intro_card.call_deferred()
	_map.glow_place = IntroQuests.glow_place(SaveManager.data, "travel")   # the intro line's way to Waterfall (#887)
	# The Vraki date (issue #144) is at the bottom (issue #186); here, the money.
	if _date != null:
		# The season and the day, "Winter - Adrian 46" (issue #490).
		var season := Seasons.now(SaveManager.data)
		_date.text = "%s - %s" % [Seasons.label(season), VrakiDate.short(int(play.get("day", 1)))]
		_date.icon = Seasons.icon(season)
		_same_width.call_deferred()
	# Which town he's in: in the header on a wide screen; an upright one has no
	# room there, so it's over the town's picture.
	var town: Label = null
	var wide := ScreenFit.landscape(size)
	if city_on():
		var kingdom := Travel.kingdom_color(_map.here)
		town = UiParts.line(tr(str(Travel.place(_map.here).get("name", _map.here))), 9, kingdom if kingdom.a > 0.0 else Color("ffd166"))
	_tag_town(town if not wide else null)
	var purse := Money.text("%s", [int(SaveManager.data.get("pearls", 0))], 7, Color("d7e6ec"))
	Explain.attach(purse, func() -> Dictionary: return Explainers.money())
	# The device's own battery (#804; Deovandski: "the top right battery icon
	# will now be the actual battery of the device the user has, so remove the
	# sinoi icon from there"). Hidden where the device doesn't say.
	_device = Battery.new()
	_device.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_device.show_device(DeviceBattery.read())
	_status.show_parts(town if wide else null, purse, _device)
	_battery.show_for(SaveManager.data)
	if _itanema != null:
		_itanema.show_for(SaveManager.data)
		_itanema.visible = ItanemaCare.on_screen(SaveManager.data)
	_danger.refresh(SaveManager.data)
	_forway.refresh(SaveManager.data)
	_mail.text = str(LettersToSinoi.waiting(SaveManager.data))
	_mail.visible = _mail.text != "0"
	_mail.queue_redraw()
	if _journal_dot != null:
		_journal_dot.visible = Quests.news_count(SaveManager.data) > 0
	if _tracker != null:
		_tracker.refresh(SaveManager.data)
	_place_cards()
	_refresh_sinoi_status()



## The town's name in a small dark box over its picture (null for none).
func _tag_town(town: Label) -> void:
	if _town_tag == null:
		_town_tag = PanelContainer.new()
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.05, 0.1, 0.16, 0.85)
		style.content_margin_left = 3
		style.content_margin_right = 3
		_town_tag.add_theme_stylebox_override("panel", style)
		_town_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_town_tag)
		move_child(_town_tag, _tracker.get_index())   # over the town, under the panels
	for c in _town_tag.get_children():
		_town_tag.remove_child(c)
		c.queue_free()
	_town_tag.visible = town != null
	if town != null:
		(town as FitLabel).one_line = true   # a name, in a box that grows with it
		# Its kingdom's colour, lighter so it reads on the dark box.
		town.add_theme_color_override("font_color", town.get_theme_color("font_color").lerp(Color.WHITE, 0.5))
		_town_tag.add_child(town)


## The stack at the top right (the quests, the sharks' card and Forway's), and
## Sinoi's battery and status at the top left, all under the header.
func _place_cards() -> void:
	_place_stack()
	if city_on():
		var over: Array[Rect2] = []
		for card in [_town_tag, _sinoi_box, _itanema]:
			if card != null and card.visible:
				over.append(Rect2(card.position - _city.position, card.size))
		if _stack.size.y > 0.0:
			over.append(Rect2(_stack.position - _city.position, _stack.size))
		_city.keep_clear(over)
	var top := _map.offset_top + 1.0
	if _itanema != null:
		# Itanema's handheld at the map's bottom left (#839).
		var up := 0.0
		if city_on():
			# Above the town's card on an upright screen, beside it on a wide one.
			up = 0.0 if _city.wide() else _city.card_height() + 2.0
			_city.keep_left(_itanema.get_combined_minimum_size().x + 2.0 if _itanema.visible else 0.0)
		_itanema.position = Vector2(2, size.y - footer_height() - _strip_h() - _itanema.get_combined_minimum_size().y - 2.0 - up)
	# Sinoi's warning cards stacked under the top bar (#808), under the town's name.
	_fit_town_tag(top)
	var tag := _town_tag.get_combined_minimum_size() if _town_tag != null and _town_tag.visible else Vector2.ZERO
	if tag.y > 0.0:
		_town_tag.position = Vector2(2, top)
		_town_tag.size = tag
	_sinoi_box.position = Vector2(2, top + (tag.y + 2.0 if tag.y > 0.0 else 0.0))
	_map.clear_zoom(Rect2(_stack.position - _map.position, _stack.size))


## A long name in Larger text gets smaller, never under his quests beside it.
func _fit_town_tag(top: float) -> void:
	if _town_tag == null or not _town_tag.visible or _town_tag.get_child_count() == 0 or _stack.size.y <= 0.0:
		return
	var town := _town_tag.get_child(0) as FitLabel
	var pad := _town_tag.get_theme_stylebox("panel").get_minimum_size()
	if _stack.position.y > top + town.size.y + pad.y:
		return
	var room := _stack.position.x - TopRight.GAP - 2.0 - pad.x
	var font := town.get_theme_font("font")
	var fits := town.full_size
	while fits > FitLabel.MIN_SIZE and FitLabel.widest_line(town.atr(town.text), font, fits) > room:
		fits -= 1
	if fits < town.full_size:
		town.full_size = fits
		town.custom_minimum_size.x = ceilf(FitLabel.widest_line(town.atr(town.text), font, fits))


## Where Sinoi's cards and the top right stack lie over the map, in the map's
## own pixels.
func _corner_cards() -> Array[Rect2]:
	var out: Array[Rect2] = []
	if _sinoi_box != null and _sinoi_box.visible:
		out.append(Rect2(_sinoi_box.position - _map.position, _sinoi_box.size))
	if _stack.size.y > 0.0:
		out.append(Rect2(_stack.position - _map.position, _stack.size))
	return out


## The top right, touching the header (TopRight): the performance counter while
## it's on, the quests he tracks, then the loan cards, the sharks' above Forway's, and his waiting letters.
## Left of the docked panel on a wide screen. The pop-up
## of a town with no view needs the quests' room on an upright one.
func _place_stack() -> void:
	if _tracker == null or _danger == null or _forway == null:
		return
	if _popup.visible and not docked() and _tracker.visible:
		_tracker.visible = false
		_tracker_waits = true
	elif _tracker_waits and not _popup.visible and not city_on():
		_tracker_waits = false
		_tracker.refresh(SaveManager.data)
	_stack = TopRight.place(self, _map.offset_top, [_tracker, [_danger, _forway, _mail]], _dock_side, _stack_bottom())


## How far down the loan cards may go one above the other: to the travel section
## or the footer, or the town's card where that's under them. While his quests
## make room for something, they save height too.
func _stack_bottom() -> float:
	if _tracker_waits:
		return 0.0
	var out := size.y - footer_height() - _strip_h() - 2.0
	if city_on():
		var card := _city.card_rect()
		if card.size.y > 0.0 and card.end.x + _city.position.x > size.x - TopRight.MARGIN - _dock_side - DangerBar.W:
			out = minf(out, card.position.y + _city.position.y - 2.0)
	return out


## Where the performance counter goes: right below the header, the picked
## town's strip included (FpsGraph).
func counter_spot(box: Vector2) -> Vector2:
	return TopRight.at(self, _map.offset_top if _map != null else 18.0, box, _dock_side)


## The backpack (issue #186): the same one trips fill, opened over the map.
func _open_pack() -> void:
	_bag = Bags.backpack(SaveManager.data.play)
	_pack.open(_bag)


func _store_bag() -> void:
	SaveManager.data.play.backpack = _bag.to_dict()
	SaveManager.save_local()
	_refresh_pack_count()


func _refresh_pack_count() -> void:
	var bag := Bags.backpack(SaveManager.data.get("play", {}))
	var count := bag.fish().size()   # gear doesn't count (issue #45)
	_pack_button.text = str(count)
	_pack_button.tooltip_text = tr_n("Backpack: %d fish", "Backpack: %d fish", count) % count
	_same_width.call_deferred()


## A stop's name on the route line (no wrapping).
func _stop_name(id: String) -> Label:
	var label := UiParts.small_label(Color("d7e6ec"))
	label.text = tr(str(Travel.place(id).get("name", id)))
	return label


func _small(text: String) -> Label:
	var label := UiParts.paragraph("", 7, Color("d7e6ec"))
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(float(_box.get_meta("column_width", INNER_W)), 0)
	return label


## A switch's small heading ("Where", "When").
func _switch_label(text: String) -> Label:
	var label := UiParts.small_label(Color("9fc3d6"))
	label.text = text
	return label


