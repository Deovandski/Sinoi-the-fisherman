extends Control
## Journal screen: every fish in the game, in fish.json order, each with its
## picture beside its name (issue #445; a dark silhouette until it's caught,
## as in the fish pop-up). A caught fish shows its best quality as stars and
## four tiles (Deovandski chose "C, tiles", #445): how many, the biggest, the
## average payoff (in balls) and the day it was first caught; hold one for
## the sentence. Then its waters as chips (WaterChips, issue #923: where he's
## caught it first, in gold; the first 3 and "+N"), and a short lore teaser
## (see CLAUDE.md, "Nudge the lore"; its "Read more" button went in #458).
## Fish not caught yet show "???", and their waters only once Fish sense knows them.
## The Merchants page (issue #282) is the overview of Sinoi's hearts with
## every town's merchants, on a map and in hints (issue #462).
## The Quests page (issues #723, #826; Deovandski: "Have it be part of the
## switch like Fish/Merchants. It appears by default") comes first: QuestsList.
## Opened from the home screen it isn't there (issue #878; Deovandski: "Let's
## not carry-over quests from one save to another. Just merchants and fish
## journals. Make it so [in] the main menu the quests do not appear"): quests
## belong to one game, the fish and the merchants carry over.

var _list: ListPair          # the page's rows, and on a wide screen the picked one beside them
var _quests: QuestsList      # the Quests page on a wide screen: it has two sides of its own
var _from_debug := false   # opened from Debug: the Merchants page shows its numbers too
var _summary: Label
const QUESTS := 0
const FISH := 1
const MERCHANTS := 2
var _page := QUESTS   # the Quests page opens first (#826)
var _pages: Array = [QUESTS, FISH, MERCHANTS]   # the switch's pages, in order (no Quests from the home screen, #878)
var _cards := {}   # fish id -> its card, for opening at one (issue #290)
var _debug_quests := {}   # Dev Mode's copy with every quest (#826)


var _cover: ColorRect
var _trim: ReferenceRect


## The cover's colours, again when the Wardrobe changes them.
func restyle() -> void:
	var skin := Styles.skin("journal")
	_cover.color = Color(str(skin.get("cover", "0d1b2a")))
	_trim.border_color = Color(str(skin.get("trim", "3a4466")))


func _ready() -> void:
	theme = UiTheme.build()
	_from_debug = JournalBack.scene == "res://scenes/debug.tscn"
	# The tailor's journal cover (#632): its colour behind the pages, and a
	# trim round the edge.
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var trim := ReferenceRect.new()
	trim.border_width = 1.0
	trim.editor_only = false
	trim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	trim.set_anchors_preset(Control.PRESET_FULL_RECT)
	trim.offset_left = 1
	trim.offset_top = 1
	trim.offset_right = -1
	trim.offset_bottom = -1
	add_child(trim)
	_cover = bg
	_trim = trim
	add_to_group(Styles.WEARS)
	restyle()

	var top := HBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 2
	top.offset_right = -2
	top.offset_top = 2
	top.offset_bottom = 15
	top.add_theme_constant_override("separation", 6)
	add_child(top)
	top.add_child(UiParts.back_button(tr("< Back"), _back))
	var title := UiParts.line(tr("Journal"), 10, Color("f3e3b3"))
	top.add_child(title)

	if not shows_quests(JournalBack.scene):
		_pages = [FISH, MERCHANTS]
		_page = FISH
	# A fish asked for (the fish pop-up's Journal button) opens the Fish page.
	if JournalBack.fish != "":
		_page = FISH
	var choices := {
		QUESTS: {"text": tr("Quests"), "icon": HudIcons.icon("quest")},
		FISH: {"text": tr("Fish"), "icon": HudIcons.icon("hook")},
		MERCHANTS: {"text": tr("Merchants"), "icon": HudIcons.icon("heart")},
	}
	var pages := SegmentSwitch.new(_pages.map(func(p): return choices[p]), _pages.find(_page))
	pages.shoulders = true   # L1 and R1 switch the pages (issue #537)
	pages.set_anchors_preset(Control.PRESET_TOP_WIDE)
	pages.offset_left = 4
	pages.offset_right = -4
	pages.offset_top = 17
	pages.offset_bottom = 32
	TapSize.under_bar(pages)
	pages.changed.connect(func(i: int):
		if _page == QUESTS:
			_quests_seen()
		_page = _pages[i]
		_list.at = ""
		_fill()
		_list.start())
	add_child(pages)

	_summary = UiParts.small_label(Color("9fc3d6"))
	_summary.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_summary.offset_left = 4
	_summary.offset_top = 34
	_summary.offset_bottom = 44
	TapSize.under_bar(_summary, 2)
	add_child(_summary)

	_list = ListPair.new()
	_place(_list)
	_list.turned.connect(_fill)
	_fill()
	if JournalBack.fish != "":
		_open_at.call_deferred(JournalBack.fish)
		JournalBack.fish = ""


## Under the summary, down to the foot of the screen.
func _place(c: Control) -> void:
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.offset_top = 46
	c.offset_left = 4
	c.offset_right = -4
	c.offset_bottom = -4
	TapSize.under_bar(c, 2)
	add_child(c)


## Whether the Journal opened from `scene` has the Quests page: not from the
## home screen, where no game is being played (#878).
static func shows_quests(scene: String) -> bool:
	return scene != "res://scenes/main.tscn"


## Leaving the Quests page: what it showed is seen, so the gold dots go.
func _quests_seen() -> void:
	if _from_debug:
		return   # Dev Mode looks at a copy
	Quests.seen(SaveManager.data)
	SaveManager.save_local()


## Scrolls to a fish's card and rings it in gold (the fish pop-up's Journal
## button, issue #290).
func _open_at(id: String) -> void:
	if _list.wide():
		_list.pick(id)
		var row := _list.row_at()
		if row != null:
			await get_tree().process_frame
			_list.show_row(row)
		return
	var card: Control = _cards.get(id)
	if card == null:
		return
	await get_tree().process_frame
	_list.scroll_to(card)
	var style := (card.get_theme_stylebox("panel") as StyleBoxFlat).duplicate() as StyleBoxFlat
	style.border_color = Color("ffd166")
	card.add_theme_stylebox_override("panel", style)


func _fill() -> void:
	_list.clear()
	_list.visible = true
	if _quests != null:
		_quests.queue_free()
		_quests = null
	_cards.clear()
	_fill_page()
	_list.done()


func _fill_page() -> void:
	if _page == MERCHANTS:
		_fill_merchants()
		return
	if _page == QUESTS:
		_summary.text = ""   # the page says how many it tracks, and keeps it up to date
		if _from_debug:
			# Dev Mode (#826): every quest there can be, with ids, on a copy.
			if _debug_quests.is_empty():
				_debug_quests = Quests.every_quest(SaveManager.default_data())
		var quests := QuestsList.new(_debug_quests if _from_debug else SaveManager.data, _from_debug)
		if _list.wide():
			_list.visible = false
			_quests = quests
			_place(_quests)
		else:
			_list.add({}, func() -> Control: return quests)
		return
	var journal: Dictionary = SaveManager.data.get("journal", {})
	var names: Array = FishCatalog.rewards().get("quality_names", ["Normal"])
	# Every fishing place on the world map: the fish still to find (issues #664, #832).
	_list.add({"id": "map", "text": tr("Map"), "icon": HudIcons.icon("pin")}, func() -> Control:
		return _with_words(FishPlacesMap.new(SaveManager.data), tr("Fish still to find, at every place. A fish that lives in two places counts at both.")))
	# The True Sanbi King, once met (issue #690): a page of its own, never a catch.
	if TrueKing.met(SaveManager.data):
		_list.add({"id": "king", "text": tr("True Sanbi King"), "tint": Color("ffd166")}, _king_card)
	# Ribbons from the fishing competitions (#725), once he has one.
	if not Competitions.ribbons(SaveManager.data).is_empty():
		_list.add({"id": "ribbons", "text": tr("Ribbons"), "icon": HudIcons.icon("pennant")}, _ribbons_card)
	var species := 0
	var total := 0
	for fish in FishCatalog.entries():
		var e: Dictionary = journal.get(fish.id, {})
		var caught := int(e.get("caught", 0))
		if caught > 0:
			species += 1
			total += caught
		_list.add({"id": str(fish.id), "text": tr(str(fish.name)) if caught > 0 else "???", "dim": caught == 0,
			"icon": FishCatalog.art(str(fish.id), 16), "dark": caught == 0, "note": "×%d" % caught if caught > 0 else ""}, func() -> Control:
				_cards[str(fish.id)] = _card(fish, e, names)
				return _cards[str(fish.id)])
	_summary.text = tr("%d of %d fish found - %d caught in all") % [species, FishCatalog.entries().size(), total]


## Every town's merchants: the map of them (MerchantsMap), then each town's
## hearts, with hints (HintChip) for how far to the next and how often a free
## ride comes up, in words, not numbers (issue #462).
func _fill_merchants() -> void:
	var save: Dictionary = SaveManager.data
	var total := 0
	var places := Merchants.places()
	for id in places:
		total += Merchants.hearts(save, id)
	_summary.text = tr("%d hearts with merchants in %d towns") % [total, places.size()]
	# The merchants on the world map, nothing to press (issue #462, look A).
	# Hints, not numbers (issue #462); Debug › Journal keeps the numbers.
	_list.add({"id": "map", "text": tr("Map"), "icon": HudIcons.icon("pin")}, func() -> Control:
		return _with_words(MerchantsMap.new(save), tr("Selling fish in a town makes friends with its merchants. More hearts, more free rides offered at the tavern.")))
	var here := str(save.get("location", "")) if save.get("play", {}).get("journey", {}).is_empty() else ""
	for id in places:
		_list.add({"id": "town_" + str(id), "text": tr(str(Travel.place(id).get("name", id))), "note": "%d/%d" % [Merchants.hearts(save, id), Merchants.max_hearts()]}, _town_card.bind(str(id), here))
	# His standing on the road (issue #969): Forway, the Blue Wozens, the Cruros.
	_list.heading(tr("Standing on the road"))
	for who in Factions.shown(save):   # the three, then the factions he has met (#983)
		_list.add({"id": "faction_" + str(who), "text": Factions.name_of(who), "note": "%d/%d" % [Factions.hearts(save, who), Factions.max_hearts(who)]}, _faction_card.bind(str(who)))


## A map, and what it says under it.
func _with_words(map: Control, words: String) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 3)
	col.add_child(map)
	col.add_child(_line(words, Color("c0cbdc"), true))
	return col


## A town's merchants: their hearts, and the hints.
func _town_card(id: String, here: String) -> Control:
	var save: Dictionary = SaveManager.data
	var card := PanelContainer.new()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 1)
	card.add_child(box)
	var town := tr(str(Travel.place(id).get("name", id)))
	box.add_child(_line(town, Color("ffd166")))
	var hearts := Merchants.hearts(save, id)
	box.add_child(HeartRow.new(hearts, Merchants.max_hearts()))
	var chips := UiParts.flow_row(2)
	if id == here:
		chips.add_child(HintChip.new(HudIcons.icon("pin"), tr("Here"), Color("7fe0a0"), town, tr("Sinoi is in this town.")))
	var next := _next_words(Merchants.next_hint(save, id))
	chips.add_child(HintChip.new(HudIcons.icon("heart"), next[0], Color("ff8fa3"), town, next[1]))
	var ride := _ride_words(Merchants.ride_hint(save, id))
	chips.add_child(HintChip.new(HudIcons.icon("wagon"), ride[0], Color("9fc3d6"), town, ride[1]))
	box.add_child(chips)
	if _from_debug:
		box.add_child(_line(_numbers(save, id), Color("8b9bb4"), true))
	return card


## How a faction of the road thinks of him.
func _faction_card(who: String) -> Control:
	var save: Dictionary = SaveManager.data
	var card := PanelContainer.new()
	card.add_to_group("journal_standing")
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 1)
	card.add_child(box)
	box.add_child(_line(Factions.name_of(who), Color("ffd166")))
	box.add_child(HeartRow.new(Factions.hearts(save, who), Factions.max_hearts(who)))
	box.add_child(_line(Factions.about(who), Color("c0cbdc"), true))
	return card


## The next heart's hint (issue #462): the chip's words, then what a hold
## says. Keys from Merchants.next_hint().
func _next_words(key: String) -> Array[String]:
	match key:
		"halfway":
			return [tr("Halfway"), tr("About halfway to the next heart. Keep selling fish here.")]
		"almost":
			return [tr("Almost"), tr("Almost at the next heart. A few more sales here.")]
		"any_sale":
			return [tr("Any sale now"), tr("Any sale here now fills the next heart.")]
		"full":
			return [tr("All hearts"), tr("Every heart is filled with these merchants.")]
	return [tr("Just begun"), tr("The next heart has only just begun. Sell fish here to fill it.")]


## How often a free ride comes up (issue #462). Keys from Merchants.ride_hint().
func _ride_words(key: String) -> Array[String]:
	match key:
		"sometimes":
			return [tr("Rides: sometimes"), tr("Merchants here sometimes offer a free ride.")]
		"often":
			return [tr("Rides: often"), tr("Merchants here often offer a free ride.")]
		"very_often":
			return [tr("Rides: very often"), tr("Merchants here offer a free ride very often.")]
	return [tr("Rides: rare"), tr("Merchants here rarely offer a free ride. More hearts make it likelier.")]


## The exact numbers, for tuning: only when the Journal was opened from Debug.
func _numbers(save: Dictionary, id: String) -> String:
	var next := tr("Every heart filled.")
	if Merchants.hearts(save, id) < Merchants.max_hearts():
		next = tr("%d of %d pearls to the next heart.") % [Merchants.points(save, id) % Merchants.points_per_heart(), Merchants.points_per_heart()]
	return next + " " + tr("Free ride offered: %d%% a day.") % roundi(Merchants.town_chance(save, id) * 100.0)


## The True Sanbi King's page (issue #690): Met, not caught.
## The ribbons he won at fishing competitions (#725): the newest first.
func _ribbons_card() -> Control:
	var panel := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color("1b1630")
	box.border_color = Color("ffd166")
	box.set_border_width_all(1)
	box.set_content_margin_all(4)
	panel.add_theme_stylebox_override("panel", box)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 2)
	panel.add_child(column)
	column.add_child(UiParts.line(tr("Ribbons"), 9, Color("ffd166")))
	var all: Array = Competitions.ribbons(SaveManager.data).duplicate()
	all.reverse()
	for r in all:
		var c := Competitions.entry(str(r.id))
		var place: String = [tr("1st place"), tr("2nd place"), tr("3rd place")][clampi(int(r.rank) - 1, 0, 2)]
		column.add_child(_line(tr("%s: %s, %d %s") % [place, tr(str(c.get("name", r.id))), int(r.year), tr("A.G.")], Color("ffd166") if int(r.rank) == 1 else Color("c0cbdc"), true))
	return panel


func _king_card() -> Control:
	var panel := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color("1b1630")
	box.border_color = Color("ffd166")
	box.set_border_width_all(1)
	box.set_content_margin_all(4)
	panel.add_theme_stylebox_override("panel", box)
	panel.set_meta("true_king", true)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 2)
	panel.add_child(column)
	var pic := TextureRect.new()
	pic.texture = TrueKingScene.frame(2)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.custom_minimum_size = Vector2(0, 75)
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	column.add_child(pic)
	column.add_child(UiParts.line(tr("True Sanbi King"), 9, Color("ffd166")))
	var day := int((SaveManager.data.get("true_king", {}) as Dictionary).get("met_day", 0))
	column.add_child(_line(tr("Met, not caught: %s.") % VrakiDate.text(day), Color("c0cbdc"), true))
	column.add_child(_line(tr("The legend of legends. Its deal with Sanbi's fishermen still holds, as long as the fish keep their side of it."), Color("9fc3d6"), true))
	column.add_child(_line(tr("The True King's blessing: every Sanbi Sinoi lands is a quality better. Never a Dock Sanbi."), Color("63c74d"), true))
	return panel


func _card(fish: Dictionary, e: Dictionary, names: Array) -> Control:
	var panel := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color("16324a")
	box.border_color = Color("3d6680")
	box.set_border_width_all(1)
	box.set_content_margin_all(4)
	panel.add_theme_stylebox_override("panel", box)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 1)
	panel.add_child(column)
	var caught := int(e.get("caught", 0))
	# Fish sense (issue #82): where and when it bites, once Sinoi has a sense for it.
	var sense := ""
	if Skills.sensed(SaveManager.data).has(str(fish.id)):
		sense = tr("Fish sense: %s") % Skills.describe(fish)
	# Its picture beside its name (issue #445), dark until it's caught.
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 4)
	column.add_child(head)
	var pic := TextureRect.new()
	pic.texture = FishCatalog.art(str(fish.id), 32)
	pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	pic.custom_minimum_size = Vector2(32, 32)
	if caught == 0:
		pic.modulate = Color(0.16, 0.18, 0.3)
	head.add_child(pic)
	var name := UiParts.line("", 9, Color("ffd166"))   # a Line: shrinks, then wraps (issue #346)
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	head.add_child(name)
	if caught == 0:
		name.text = "???"
		name.add_theme_color_override("font_color", Color("6fa3c0"))
		column.add_child(_line(tr("Not caught yet."), Color("6fa3c0")))
		# Its waters only once it's known (issue #923, Deovandski: "Nothing until known"): Fish sense knows it.
		if sense != "":
			column.add_child(WaterChips.make(fish, []))
			column.add_child(_line(sense, Color("63c74d"), true))
		return panel
	name.text = tr(str(fish.name))
	name.add_theme_color_override("font_color", Color("ffd166"))
	var quality := func(key: String) -> String: return tr(str(names[clampi(int(e.get(key, 0)), 0, names.size() - 1)]))
	var fish_name := tr(str(fish.name))
	var best_line := tr("Caught: %d   Best: %s") % [caught, quality.call("best_quality")]
	# The best quality as stars (Normal 0 to Prime 3), beside the name.
	var stars := _stars(int(e.get("best_quality", 0)), names.size() - 1)
	head.add_child(stars)
	Explain.attach(stars, fish_name, best_line, HudIcons.icon("quality"))
	# Take a pic (issue #727): Sinoi posing with his biggest one.
	var camera := Button.new()
	camera.icon = HudIcons.icon("camera")
	camera.flat = true
	camera.custom_minimum_size = Vector2(16, 16)
	camera.expand_icon = false
	camera.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	camera.tooltip_text = tr("Take a pic")
	camera.add_to_group("journal_camera")
	var fish_id := str(fish.id)
	camera.pressed.connect(func(): PhotoScreen.open(get_tree(), fish_id))
	head.add_child(camera)
	Explain.attach(camera, tr("Take a pic"), tr("Sinoi poses with his biggest %s, where he caught it. Save the picture or share it.") % fish_name, HudIcons.icon("camera"))
	# The tiles (issue #445, option C): an icon over its number; hold for the sentence.
	var avg := roundi(Journal.average_pearls(e))
	# The Journal's own first day (it outlives a game over, #726), else the catch log's.
	var day := int(e.get("first_day", CatchLog.first_day(SaveManager.data, str(fish.id))))
	var first := VrakiDate.short(day) if day > 0 else str(e.get("first_caught_at", "")).left(10)
	var first_long := VrakiDate.text(day) if day > 0 else first
	var tiles := HBoxContainer.new()
	tiles.add_theme_constant_override("separation", 2)
	column.add_child(tiles)
	tiles.add_child(_tile(HudIcons.icon("hook"), str(caught), {"title": fish_name, "text": best_line, "icon": HudIcons.icon("hook")}))
	tiles.add_child(_tile(HudIcons.icon("ruler"), tr("%d cm") % roundi(float(e.get("biggest_cm", 0.0))),
		{"title": fish_name, "text": tr("Biggest: %.1f cm (%s)") % [float(e.get("biggest_cm", 0.0)), quality.call("biggest_quality")], "icon": HudIcons.icon("ruler")}))
	tiles.add_child(_tile(Money.icon("pearl", 9), str(avg), {"title": fish_name, "money": [tr("Average payoff: %s"), [avg]], "icon": Money.icon("pearl", 9)}))
	tiles.add_child(_tile(HudIcons.icon("calendar"), first, {"title": fish_name, "text": tr("First caught: %s") % first_long, "icon": HudIcons.icon("calendar")}))
	# Shiny ones from Fost Run (issue #360).
	var shiny := int(e.get("shiny", 0))
	if shiny > 0:
		column.add_child(_line(tr_n("%d shiny one caught in Fost Run.", "%d shiny ones caught in Fost Run.", shiny) % shiny, Color("fff1a8")))
	# Its waters as chips (issue #923): where he's caught it first, in gold.
	column.add_child(WaterChips.make(fish, e.get("waters", [])))
	# Its records at each place (issue #954).
	var places: Dictionary = e.get("places", {})
	if not places.is_empty():
		var records := UiParts.small_button(tr("Records by place"), func(): ExplainDialog.show_for(self, Journal.records_info(fish, e)))
		records.icon = HudIcons.icon("ruler")
		records.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		records.add_to_group("journal_records")
		column.add_child(records)
	# Its pictures in the Photo album (issue #952).
	var shots := PhotoAlbum.count_of(SaveManager.data, str(fish.get("id", "")))
	if shots > 0:
		var album := UiParts.small_button(tr("Photo album (%d)") % shots, func(): AlbumScreen.open(get_tree(), str(fish.get("id", ""))))
		album.icon = HudIcons.icon("camera")
		album.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		album.add_to_group("journal_album")
		column.add_child(album)
	# Another name people use for it (the Dock Sanbi's "Rock Sanbi", issue #268).
	if str(fish.get("aka", "")) != "":
		column.add_child(_line(tr("Also called: %s") % tr(str(fish.aka))))
	if sense != "":
		column.add_child(_line(sense, Color("63c74d"), true))
	var lore := str(fish.get("lore", ""))
	if lore != "":
		# Just the teaser: its "Read more on husbandoutworld.com" button went (#458).
		column.add_child(_line(tr(lore), Color("c9dbe4"), true))
	return panel


## `best` of `top` stars, lit (the best quality: Normal 0 to Prime 3).
static func _stars(best: int, top: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	row.mouse_filter = Control.MOUSE_FILTER_STOP
	for i in top:
		var star := TextureRect.new()
		star.texture = HudIcons.icon("quality")
		star.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		star.custom_minimum_size = Vector2(9, 9)
		star.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if i >= best:
			star.modulate = Color(0.25, 0.3, 0.45)
		row.add_child(star)
	return row


## A tile (issue #445): `icon` over `value`, sharing the row with the others;
## holding it explains it (`info`, as ExplainDialog takes it).
func _tile(icon: Texture2D, value: String, info: Dictionary) -> Control:
	var tile := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("0d1b2a")
	style.set_corner_radius_all(2)
	style.set_content_margin_all(2)
	tile.add_theme_stylebox_override("panel", style)
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tile.mouse_filter = Control.MOUSE_FILTER_STOP
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 1)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(v)
	var pic := TextureRect.new()
	pic.texture = icon
	pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	pic.custom_minimum_size = Vector2(9, 9)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(pic)
	var label := UiParts.small_label(Color("eef6fa"))
	label.text = value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(label)
	Explain.attach(tile, func() -> Dictionary: return info)
	return tile


## A Line, or with `wrap` a Paragraph (the lore teaser), issue #346.
func _line(text: String, color := Color("eef6fa"), wrap := false) -> Label:
	if wrap:
		return UiParts.paragraph(text, 7, color)
	var l := UiParts.small_label(color)
	l.text = text
	return l


func _back() -> void:
	if _page == QUESTS:
		_quests_seen()
	var to := JournalBack.scene
	JournalBack.scene = "res://scenes/debug.tscn"
	get_tree().change_scene_to_file(to)
