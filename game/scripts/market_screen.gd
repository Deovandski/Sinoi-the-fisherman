extends Control
## The market at Sinoi's place (issue #60), as one counter (issue #245, like
## Dredge's fishmonger and shipwright): folder tabs pick a stall, the stall's
## counter is on top and Sinoi's backpack below, or side by side on a wide
## screen, the fishmonger over his counter (white paper chapter 16). Tap a piece (or drag it) to
## move it across: fish go up to be sold, gear comes down to be bought. The
## Deal button settles everything at once; leaving changes nothing. A bigger
## backpack and trinkets are picked from cards. After a trip, Sleep ends the
## day; opened from the map, Back returns there. The rules live in
## MarketCounter (scripts/map/market_counter.gd).
##
## Holding anything explains it (issue #247), and the ? box next to "Your
## backpack" explains whatever is dragged into it: a fish's stats and price,
## or gear compared with what Sinoi carries (Explainers in ui/explainers.gd).
##
## The stalls, the counter, his backpack (one tab at a time, with its tab
## bar: issue #307) and the Deal button are one folder in the middle of the
## screen, under the title and the hearts, the same as the fishing pack
## (Deovandski, 2026-12-05: "Go with B … Like center on screen?").

const CARD_TABS := ["steen", "bags", "eguas", "trinkets"]
const TABS := ["fish", "rods", "reels", "tackle", "camps", "steen", "bags", "eguas", "trinkets"]
const SMALLEST_CELL := 12      # under this the space between the rows goes first
const HELP_YELLOW := Color("ffd166")   # the ? box (issue #374)
const HELP_GROW := 1.35                # how much it grows with something over it     # the Forway line, when it shows (issue #373)

var _save: Dictionary
var _place := ""
var _counter: MarketCounter
var _tab := "fish"
var _only: Array = []         # the stalls this section shows (the Market's menu); [] for all
var _tabs: Array = []         # the stalls shown, in order
var _folder: FolderTabs       # their tabs; the sheet is its body
var _sides: BoxContainer      # the stall and his backpack: one over the other, or side by side
var _keeper: Control          # who's behind the counter, on a wide screen
var _laid := Vector2.ZERO
var _purse: Money
var _head: HFlowContainer     # the stall's name and its chips
var _stall_view: BackpackView
var _cards_scroll: ScrollContainer
var _cards: VBoxContainer
var _mine_view: BackpackView
var _info: HBoxContainer
var _all: Button
var _deal: Button
var _shown := {}              # the piece the chips are about (a gear stall)
var _help: Button             # the ? box
var _column: VBoxContainer
var _fitting := false
var _stall_side: VBoxContainer   # the stall's name, chips and counter
var _my_side: VBoxContainer      # his backpack, the line about a piece and the deal
var _trash: TrashBox          # drag a fish here to throw it away (issue #374)
var _hearts_box: HBoxContainer  # Sinoi's hearts with this town's merchants (issue #282)
var _debt: DebtBar              # Forway's cut and the loan paid so far (issue #373)


func _ready() -> void:
	theme = UiTheme.build()
	_save = SaveManager.data
	_place = str(_save.get("location", Travel.start()))
	_counter = MarketCounter.new(_save, _place)
	# Opened from the Market's menu (Deovandski, 2026-12-13): only that
	# section's stalls. After a trip, every stall.
	_only = [] if Market.after_trip else Market.stalls_of(Market.section)
	if not _only.is_empty():
		_tab = str(_only[0])
	Sound.music_for("world")

	var bg := ColorRect.new()
	bg.color = Color("2a1d22")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var column := VBoxContainer.new()
	_column = column
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	column.offset_left = 3
	column.offset_right = -3
	column.offset_top = 2
	column.offset_bottom = -10
	column.add_theme_constant_override("separation", 3)
	add_child(column)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 4)
	top.custom_minimum_size = Vector2(0, 13)
	column.add_child(top)
	if not Market.after_trip:
		top.add_child(UiParts.back_button(tr("< Map") if _only.is_empty() else tr("< Back"), _to_map))
	var title := UiParts.line(MarketMenu.section_title(Market.section if not _only.is_empty() else "", _place), 10, Color("f3e3b3"))
	top.add_child(title)
	_purse = Money.new(0, 8, Color("ffd166"))
	top.add_child(_purse)

	# His hearts with this town's merchants (issue #282): hold for how they
	# fill and what they're for.
	_hearts_box = HBoxContainer.new()
	_hearts_box.add_theme_constant_override("separation", 3)
	_hearts_box.mouse_filter = Control.MOUSE_FILTER_STOP
	column.add_child(_hearts_box)
	_show_hearts()
	Explain.attach(_hearts_box, func() -> Dictionary:
		return Explainers.hearts(tr(str(Travel.place(_place).get("name", _place))), Merchants.hearts(_save, _place), Merchants.town_chance(_save, _place)))

	# While he owes Forway (issue #373): Forway's cut of every sale, how much
	# of the loan is paid, and in green what the counter would pay off.
	_debt = DebtBar.new()
	_debt.title = tr("Forway takes %d%% of every sale until the loan is paid") % roundi(Loans.garnish_share(_save) * 100.0)
	_debt.visible = false
	column.add_child(_debt)
	Explain.attach(_debt, func() -> Dictionary: return Explainers.forway_cut(Loans.garnish_share(_save)))

	# Space above the sheet, and as much below it: the sheet sits in the
	# middle of what's left (issue #307).
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(gap)
	# The stalls as folder tabs (issue #820's, as in every shop), and in the
	# open one the stall's side and his.
	_folder = FolderTabs.new()
	_folder.loops = true
	column.add_child(_folder)
	var gap_below := Control.new()
	gap_below.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gap_below.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(gap_below)
	_tabs = TABS.filter(func(id): return (id != "trinkets" or not Roundies.owned(_save).is_empty()) and (_only.is_empty() or _only.has(id)))
	_folder.set_tabs(_tabs.map(func(id): return {"icon": _tab_icon(id), "text": _tab_name(id), "color": Color("ffd166")}), maxi(_tabs.find(_tab), 0))
	for i in _tabs.size():
		var id := str(_tabs[i])
		var b := _folder.tab_button(i)
		b.tooltip_text = _tab_name(id)
		b.set_meta("no_pad_focus", true)   # a controller turns them with L1 and R1
		Explain.attach(b, func() -> Dictionary: return Explainers.stall(id))
	_folder.changed.connect(func(i: int):
		_pick_tab(str(_tabs[i]))
		if _folder.by_shoulder:
			_focus(pad_first()))
	_sides = BoxContainer.new()
	_folder.body.add_child(_sides)
	_stall_side = VBoxContainer.new()
	_my_side = VBoxContainer.new()
	for side in [_stall_side, _my_side]:
		side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_sides.add_child(side)
	_keeper = SheetArt.new(Styles.fishmonger_sheet(_place), "call", 1.0)
	_keeper.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_keeper.visible = false
	_stall_side.add_child(_keeper)

	_head = HFlowContainer.new()
	_head.add_theme_constant_override("h_separation", 3)
	_head.add_theme_constant_override("v_separation", 2)
	_stall_side.add_child(_head)

	_stall_view = _view()
	_stall_side.add_child(_stall_view)
	_cards_scroll = ScrollContainer.new()
	_cards_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_cards_scroll.visible = false
	_stall_side.add_child(_cards_scroll)
	_cards = VBoxContainer.new()
	_cards.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cards.add_theme_constant_override("separation", 2)
	_cards_scroll.add_child(_cards)

	var mid := HBoxContainer.new()
	mid.add_theme_constant_override("separation", 3)
	_my_side.add_child(mid)
	var yours := UiParts.small_label(Color("9fc3d6"))
	yours.text = tr("Your backpack")
	yours.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	yours.size_flags_vertical = Control.SIZE_SHRINK_END
	mid.add_child(yours)
	# The ? box (issue #247): drag something into it to learn about it.
	_help = Button.new()
	_help.text = "?"
	_help.focus_mode = Control.FOCUS_NONE
	_help.set_meta("no_pad_focus", true)   # nothing to drag there with a controller: Y explains
	_help.custom_minimum_size = Vector2(18, 16)
	_help.add_theme_font_size_override("font_size", 9)
	_help.tooltip_text = tr("Put something here to learn about it")
	_help.pressed.connect(func(): ExplainDialog.show_for(self, Explainers.help_box()))
	# Yellow, and it grows while something is dragged over it (issue #374).
	_help.add_theme_color_override("font_color", HELP_YELLOW)
	_help.add_theme_color_override("font_hover_color", HELP_YELLOW)
	_help.add_theme_color_override("font_pressed_color", HELP_YELLOW)
	mid.add_child(_help)
	_mine_view = _view()
	_my_side.add_child(_mine_view)
	# His backpack's tabs (issue #307): their colours live in the save.
	if typeof(_save.play.get("tab_colors")) != TYPE_ARRAY:
		_save.play["tab_colors"] = []
	_mine_view.tab_colors = _save.play.tab_colors
	_mine_view.painted.connect(func(): SaveManager.save_local())

	_info = HBoxContainer.new()
	_info.alignment = BoxContainer.ALIGNMENT_CENTER
	_info.custom_minimum_size = Vector2(0, 11)
	_my_side.add_child(_info)

	# A row that wraps (#610: with Larger text the deal didn't fit beside All fish).
	var row := UiParts.flow_row()
	row.custom_minimum_size = Vector2(0, 22)
	_my_side.add_child(row)
	_all = Button.new()
	_all.text = tr("All fish")
	_all.add_theme_font_size_override("font_size", 8)
	_all.pressed.connect(_on_all_fish)
	row.add_child(_all)
	Explain.attach(_all, func() -> Dictionary: return Explainers.all_fish())
	_deal = Money.button(tr("Sell: %s"), [0], _on_deal)
	_deal.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_deal)
	Explain.attach(_deal, func() -> Dictionary: return Explainers.deal())
	if Market.after_trip:
		var sleep := Button.new()
		sleep.text = tr("Sleep")
		sleep.add_theme_font_size_override("font_size", 8)
		sleep.pressed.connect(_on_sleep)
		row.add_child(sleep)

	_stall_view.tapped.connect(func(p): _down(p))
	_stall_view.dropped_away.connect(func(p, at):
		_dropped(_stall_view, p, at, func(): _down(p, _drop_cell_mine(p, at), int(p.rot))))
	_stall_view.dragging.connect(func(p, at):
		_mine_view.show_ghost(str(p.item), int(p.rot), at)
		_hover(_stall_view, p, at))
	_stall_view.held.connect(_explain)
	_stall_view.touched.connect(_about)
	_stall_view.changed.connect(_refresh)
	_mine_view.tapped.connect(func(p): _up(p))
	_mine_view.dropped_away.connect(func(p, at):
		_dropped(_mine_view, p, at, func(): _up(p, _stall_view.landing_for(str(p.item), int(p.rot), at), int(p.rot))))
	_mine_view.dragging.connect(func(p, at):
		_stall_view.show_ghost(str(p.item), int(p.rot), at)
		_hover(_mine_view, p, at))
	_mine_view.held.connect(_explain)
	_mine_view.touched.connect(_about)
	_mine_view.changed.connect(_refresh)
	_stall_view.dimmed = func(p: Dictionary) -> bool: return p.get("left", false)
	# The trash can (issue #374): a red square two spots under the ? box,
	# beside his backpack. It follows the ? box (_process).
	_trash = TrashBox.new()
	_trash.tooltip_text = tr("Put a fish here to throw it away")
	_trash.set_meta("no_pad_focus", true)
	add_child(_trash)
	Explain.attach(_trash, func() -> Dictionary: return Explainers.trash())
	# A row that wraps or a line that shows changes what's left for the grids.
	resized.connect(_lay_out)
	column.minimum_size_changed.connect(_fit_cells, CONNECT_DEFERRED)
	_lay_out()
	_pick_tab(_tab)


## The stall over his backpack, or beside it on a wide screen, where the
## fishmonger has room to stand over his counter.
func _lay_out() -> void:
	if size != _laid:
		_laid = size
		var wide := ScreenFit.landscape(size)
		_sides.vertical = not wide
		_keeper.visible = wide
		_sides.add_theme_constant_override("separation", 6 if wide else 3)
		for side in [_stall_side, _my_side]:
			side.alignment = BoxContainer.ALIGNMENT_END if wide else BoxContainer.ALIGNMENT_BEGIN
	_fit_cells()


func _view() -> BackpackView:
	var v := BackpackView.new()
	v.trades = true
	v.explains = true
	v.show_hand = false
	v.hover = func(p: Dictionary) -> Dictionary: return Explainers.piece(_save, _place, p)
	v.wanted = func(p: Dictionary) -> bool: return _tab != "fish" or _counter.is_his_fish(p)
	return v


# --- A controller or the keyboard -------------------------------------------------------------

## Where a controller starts: his fish to sell or the stall's goods, or the
## first card; on the Deal once there's nothing left to pick.
func pad_first() -> Control:
	if _cards_scroll.visible:
		for c in _cards.get_children():
			if c is Button and not c.disabled:
				return c
	elif _tab != "fish":
		return _stall_view
	elif _counter.mine.placed().any(func(p): return _counter.is_his_fish(p)):
		return _mine_view
	return _deal if not _deal.disabled else null


## X (or F) on the fish stall: every fish onto the counter, and the focus on
## the Deal, so two presses sell the lot.
func pad_shortcut() -> Array:
	if _tab != "fish" or not _counter.mine.placed().any(func(p): return _counter.is_his_fish(p)):
		return []
	return [tr("All fish"), func() -> void:
		_on_all_fish()
		if not _deal.disabled:
			_focus(_deal)]


## What the buttons do besides the backpack's own (its strip shows these too).
func pack_prompts() -> Array:
	var out := []
	if PadTabs.on(self):
		out.append(["tabs", tr("Stalls")])
	var short := pad_shortcut()
	if not short.is_empty():
		out.append(["ui_fish", short[0]])
	return out


func _focus(c: Control) -> void:
	var pad := get_node_or_null("/root/PadInput")
	if pad != null:
		pad.go_to(c)


## After a controller sent a piece across: on to the next one, else the Deal.
func _pad_next() -> void:
	for v in [_mine_view, _stall_view]:
		if v.has_focus() and not v.pad_next() and not _deal.disabled:
			_focus(_deal)


# --- The ? box (issue #247) -------------------------------------------------------------------

## The middle of a piece dragged in `view`, drawn at `top_left`.
func _middle(view: BackpackView, piece: Dictionary, top_left: Vector2) -> Vector2:
	var box := Vector2(Backpack.box(view.bag.cells_of(piece)) * view.cell_px())
	return top_left + box / 2.0


## True if a piece dragged in `view`, drawn at `top_left`, has its middle over the ? box.
func _over_help(view: BackpackView, piece: Dictionary, top_left: Vector2) -> bool:
	return _help.get_global_rect().grow(4.0).has_point(_middle(view, piece, top_left))


## True if a dragged piece has its middle over the trash can.
func _over_trash(view: BackpackView, piece: Dictionary, top_left: Vector2) -> bool:
	return _trash.takes_point(_middle(view, piece, top_left))


## The ? box grows while something is over it (issue #374).
func _light_help(on: bool) -> void:
	_help.pivot_offset = _help.size / 2.0
	_help.scale = Vector2(HELP_GROW, HELP_GROW) if on else Vector2.ONE


## Lights the ? box and the trash can for a piece being dragged.
func _hover(view: BackpackView, piece: Dictionary, top_left: Vector2) -> void:
	_light_help(_over_help(view, piece, top_left))
	if not _over_trash(view, piece, top_left):
		_trash.hovering = TrashBox.SHUT
	else:
		_trash.hovering = TrashBox.OPEN if _counter.is_his_fish(piece) else TrashBox.NO


## A piece let go: into the ? box, the trash can, or back to `otherwise`.
func _dropped(view: BackpackView, piece: Dictionary, top_left: Vector2, otherwise: Callable) -> void:
	_trash.hovering = TrashBox.SHUT
	if _over_help(view, piece, top_left):
		_explain(piece)
	elif _over_trash(view, piece, top_left):
		_throw_away(piece)
	else:
		otherwise.call()


## Throws one of his fish away (issue #374), or says why not.
func _throw_away(piece: Dictionary) -> void:
	_light_help(false)
	_stall_view.show_ghost("", 0, Vector2.ZERO)
	_mine_view.show_ghost("", 0, Vector2.ZERO)
	var name := _counter.throw_away(piece)
	if name == "":
		_say(tr("Only fish can be thrown away"), Color("e43b44"))
		_stall_view.queue_redraw()
		_mine_view.queue_redraw()
		return
	Sound.play("throw_back")
	SaveManager.save_local()
	_refresh()
	_say(tr("Threw away %s") % name, Color("c0cbdc"))


## The trash can sits under the ? box, two of his backpack's cells down.
func _process(_delta: float) -> void:
	if _trash == null or _help == null:
		return
	var cell := float(_mine_view.cell_px()) if _mine_view.cell_px() > 0 else TrashBox.SIDE
	var at := Vector2(_help.global_position.x + (_help.size.x - TrashBox.SIDE) / 2.0, _help.global_position.y + _help.size.y + cell)
	_trash.global_position = at.round()


## Explains a piece: a fish's stats and price here, or gear compared with his.
func _explain(piece: Dictionary) -> void:
	_light_help(false)
	_stall_view.show_ghost("", 0, Vector2.ZERO)
	_mine_view.show_ghost("", 0, Vector2.ZERO)
	var info := Explainers.piece(_save, _place, piece)
	# A fish: its pop-up from here too (issue #940), without the Journal
	# button (leaving would drop what's on the counter).
	var data: Dictionary = piece.get("data", {})
	var fish := FishTap.species(str(data.get("fish", piece.get("item", ""))))
	if fish != "":
		info["more"] = [tr("More about this fish"), func() -> void: FishTap.open(self, fish, _place, false)]
	ExplainDialog.show_for(self, info)


## Fits both grids on the screen: the biggest cell (16 px at most) that leaves
## room for everything else, measured (a wide window is short, and Larger text,
## a debt or the rows that wrap take more), so the deal button never runs off
## the bottom. When the cells would get too small, the rows move closer first.
func _fit_cells() -> void:
	if _fitting or _column == null or _mine_view.bag == null:
		return
	_fitting = true
	# One tab of his backpack shows at a time (issue #307), under its tab bar.
	var mine_rows := _counter.mine.rows_per_page()
	var tab_bar := float(BackpackView.TAB_H) if _counter.mine.page_rows > 0 and _counter.mine.pages() > 1 else 0.0
	var cols := maxi(_counter.mine.size.x, MarketCounter.ROWS)
	var wide := not _sides.vertical
	var c := mini(BackpackView.CELL, floori(((size.x - 24.0) / 2.0 if wide else size.x - 12.0) / cols))
	for gap in [3, 1]:
		for box in [_column, _stall_side, _my_side]:
			box.add_theme_constant_override("separation", gap)
		if not wide:
			_sides.add_theme_constant_override("separation", gap)
		var stall_h := 0.0
		for v in [_stall_view, _cards_scroll]:
			if v.visible:
				stall_h += v.get_combined_minimum_size().y
		var mine_h := _mine_view.get_combined_minimum_size().y
		# What everything but the grids takes; side by side, each side has its own.
		var rest := _column.get_combined_minimum_size().y - _sides.get_combined_minimum_size().y
		var stall_rest := _stall_side.get_combined_minimum_size().y - stall_h
		var mine_rest := _my_side.get_combined_minimum_size().y - mine_h + tab_bar
		var room := size.y + _column.offset_bottom - _column.offset_top - rest - 8.0
		var fits := floori((room - stall_rest - mine_rest - gap) / (MarketCounter.ROWS + mine_rows))
		if wide:
			fits = floori(minf((room - stall_rest) / MarketCounter.ROWS, (room - mine_rest) / mine_rows))
		if gap == 1 or fits >= mini(c, SMALLEST_CELL):
			c = clampi(fits, 6, c)
			break
	for v in [_stall_view, _mine_view]:
		v.max_cell = c
		v.queue_redraw()
	_stall_view.custom_minimum_size = Vector2(0, MarketCounter.ROWS * c + 4)
	_mine_view.custom_minimum_size = Vector2(0, mine_rows * c + 4 + tab_bar)
	_cards_scroll.custom_minimum_size = Vector2(0, MarketCounter.ROWS * c + 4)
	_fitting = false


func _tab_name(id: String) -> String:
	match id:
		"fish":
			return tr("Fish")
		"rods":
			return tr("Rods")
		"reels":
			return tr("Reels")
		"tackle":
			return tr("Tackle")
		"camps":
			return tr("Camps")
		"bags":
			return tr("Backpacks")
		"eguas":
			return tr("Eguas")
		"steen":
			return tr("Steen")
	return tr("Trinkets")


## "9 x 8", kept in reading order in right-to-left languages.
## "3 tabs" (issue #307: a backpack is its tabs, each 7 x 4).
static func _tabs_text(n: int) -> String:
	return TranslationServer.translate_plural("%d tab", "%d tabs", n) % n


static func _tab_icon(id: String) -> Texture2D:
	match id:
		"fish":
			return FishCatalog.art("sanbi", 16)
		"rods":
			return Gear.icon("rod_light_pearl")
		"reels":
			return Gear.icon("reel_pearl")
		"tackle":
			return Gear.icon("tackle_gilded_hook")
		"camps":
			return Gear.icon("camp_patched_tent")
		"bags":
			return HudIcons.icon("backpack")
		"eguas":
			return Egua.icon("child")
		"steen":
			return HudIcons.icon("steen")
	return HudIcons.icon("trinket")


func _pick_tab(id: String) -> void:
	_tab = id
	_folder.select(_tabs.find(id), false)
	_shown = {}
	var cards := id in CARD_TABS
	_stall_view.visible = not cards
	_cards_scroll.visible = cards
	_all.visible = id == "fish"
	if not cards:
		_stall_view.bag = _counter.stalls[id]
		var first: Array = (_counter.stalls[id] as Backpack).placed().filter(func(p): return not p.get("left", false))
		if id != "fish" and not first.is_empty():
			_shown = first[0]
	_mine_view.bag = _counter.mine
	_fit_cells()
	_build_cards()
	_say("")
	_refresh()


# --- Moving pieces ---------------------------------------------------------------------------

func _up(piece: Dictionary, cell := Vector2i(-1, -1), rot := -1) -> void:
	_stall_view.show_ghost("", 0, Vector2.ZERO)
	var why := _counter.move_up(piece, _tab, cell, rot)
	_moved(why, piece)


func _down(piece: Dictionary, cell := Vector2i(-1, -1), rot := -1) -> void:
	_mine_view.show_ghost("", 0, Vector2.ZERO)
	var mine := _counter.mine
	# A tap: into the tab he's looking at first (its top-left cell means "this
	# tab" to MarketCounter.carry; issues #307, #309).
	if cell.x < 0 and mine.page_rows > 0:
		cell = Vector2i(0, _mine_view.page * mine.rows_per_page())
	var before := mine.pieces.size()
	var why := _counter.move_down(piece, _tab, cell, rot)
	# Show the tab it landed in.
	if why == "" and mine.pieces.size() > before and mine.page_rows > 0:
		var arrived: Dictionary = mine.pieces[mine.pieces.size() - 1]
		if mine.in_grid(arrived):
			_mine_view.page = mine.page_of(arrived.cell)
	_moved(why, piece)


## Where a piece dragged from the stall, drawn at `top_left` (global), goes
## in his backpack: the cell it's over, or, let go over one of his tabs, that
## tab (its top-left cell; issue #309), or (-1, -1).
func _drop_cell_mine(piece: Dictionary, top_left: Vector2) -> Vector2i:
	var mine := _counter.mine
	if mine.page_rows > 0 and _mine_view.shows_tabs():
		var box := Vector2(Backpack.box(mine.cells_of(piece)) * _mine_view.cell_px())
		var local := _mine_view.get_global_transform().affine_inverse() * (top_left + box / 2.0)
		var t := _mine_view.tab_at(local)
		if t >= 0:
			return Vector2i(0, t * mine.rows_per_page())
	return _mine_view.landing_for(str(piece.item), int(piece.rot), top_left)


func _moved(why: String, piece: Dictionary) -> void:
	if why == "":
		Sound.play("ui_tap")
		_about(piece)
	else:
		_say(why, Color("e43b44"))
	_stall_view.bag = _counter.stalls.get(_tab, _counter.stalls.fish)
	_mine_view.bag = _counter.mine
	_refresh()
	if why == "":
		_pad_next()


func _on_all_fish() -> void:
	var before := _counter.fish_count()
	_counter.all_fish_up()
	if _counter.fish_count() == before and not _counter.mine.fish().is_empty():
		_say(tr("The crate is full: sell these first"), Color("e43b44"))
	else:
		Sound.play("ui_tap")
	_stall_view.queue_redraw()
	_mine_view.queue_redraw()
	_refresh()


# --- What's shown ------------------------------------------------------------------------------

## The line under the backpack: what the touched piece is and what it's worth.
func _about(piece: Dictionary) -> void:
	var item := str(piece.item)
	if Gear.is_gear(item):
		var e := Gear.entry(item)
		if piece.get("left", false):
			_say(tr("Left behind: %s") % tr(str(e.name)))
		elif piece.get("for_sale", false):
			_say_money("%s: %s" % [tr(str(e.name)), "%s"], MarketCounter.gear_price(item))
		else:
			_say(tr("Yours: %s") % tr(str(e.name)))
		if MarketCounter.tab_of(item) == _tab:
			_shown = piece
			_refresh()
		return
	var data: Dictionary = piece.get("data", {})
	var names: Array = FishCatalog.rewards().get("quality_names", ["Normal"])
	var quality: String = names[clampi(int(data.get("quality", 0)), 0, names.size() - 1)]
	var what := "%s, %s, %.0f cm" % [FishCatalog.piece_name(piece), tr(quality), float(data.get("size_cm", 0))]
	if Junk.is_junk(str(data.get("fish", item))):   # junk and treasure have no quality or size (issue #349)
		what = FishCatalog.piece_name(piece)
		if Junk.factor(_place, str(data.get("fish", item))) > 1.0:
			what += " · " + tr("they pay more here")
	elif Market.shiny_factor(data, _place) > 1.0:   # a shiny fish where they like its looks (issue #360)
		what += " · " + tr("+%d%% here for its looks") % roundi((Market.looks_factor(_place) - 1.0) * 100.0)
	if not Junk.is_junk(str(data.get("fish", item))) and Market.desert_factor(_place) > 1.0:   # issue #963
		what += " · " + tr("+%d%% in the desert") % roundi((Market.desert_factor(_place) - 1.0) * 100.0)
	var price := _counter.fish_price(piece)
	if price <= 0:
		_say(what + " · " + tr("not wanted"))
	else:
		_say_money(what + ": %s", price)


func _clear_info() -> void:
	for child in _info.get_children():
		_info.remove_child(child)
		child.queue_free()


func _say(text: String, color := Color("c0cbdc")) -> void:
	_clear_info()
	var label := UiParts.small_label(color)
	label.text = text
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_info.add_child(label)


func _say_money(format: String, amount: int, color := Color("eef6fa")) -> void:
	_clear_info()
	_info.add_child(Money.text(format, [amount], 7, color, false))


## The chips over the counter, under the stall's tab: today's prices on the
## fish stall; what the picked piece does on a gear stall.
func _build_head() -> void:
	for child in _head.get_children():
		_head.remove_child(child)
		child.queue_free()
	var on_about := func(line: String): _say(line)
	if _tab == "fish":
		var seen := {}
		for p in _counter.mine.fish() + (_counter.stalls.fish as Backpack).pieces:
			var fish := str(p.get("data", {}).get("fish", p.item))
			if seen.has(fish):
				continue
			seen[fish] = true
			_head.add_child(BuffChips.make(_fish_chip(fish), on_about, _trend_color(fish)))
	elif _tab in MarketCounter.GEAR_TABS and not _shown.is_empty():
		for chip in BuffChips.of(Gear.entry(str(_shown.item))):
			_head.add_child(BuffChips.make(chip, on_about))
	if _tab == "rods" or _tab == "reels":
		_add_repair()


## The Rods and Reels stalls repair his worn rod or reel (issue #950): a
## button with the price, paid at once (it isn't part of the Deal).
func _add_repair() -> void:
	for id in Wear.pieces(Bags.backpack(_save.play)):
		if Gear.kind_of(str(id)) + "s" != _tab:
			continue
		var price := Wear.repair_price(_save, str(id))
		if price <= 0:
			continue
		var name := tr(str(Gear.entry(str(id)).get("name", id)))
		var b := Money.button(tr("Repair (%s): %s") % [Wear.percent(_save, str(id)), "%s"], [price], _repair.bind(str(id)), 7)
		b.disabled = int(_save.get("pearls", 0)) < price
		b.tooltip_text = name
		_head.add_child(b)
		Explain.attach(b, func() -> Dictionary: return Explainers.gear(_save, {"item": str(id)}))


func _repair(id: String) -> void:
	if Wear.repair(_save, id) == "":
		Sound.play("coins")
		_say(tr("%s repaired: as good as new.") % tr(str(Gear.entry(id).get("name", id))))
		SaveManager.save_local()
	_refresh()


## Today's price for `fish` here against this market's usual one.
func _fish_chip(fish: String) -> Dictionary:
	var shown := tr(str(FishCatalog.entry(fish).get("name", fish)))
	var art := FishCatalog.art(fish, 16)
	if Market.is_hash(fish):
		if not Market.wants_hash(_place):
			return {"icon": art, "text": "✕", "about": tr("This market doesn't buy Hash fish")}
		return {"icon": art, "text": _trend(fish), "about": tr("%s: a trophy here, %s against the usual price today.") % [shown, _trend(fish)]}
	return {"icon": art, "text": _trend(fish), "about": tr("%s: %s against this market's usual price today.") % [shown, _trend(fish)]}


func _trend(fish: String) -> String:
	var change := roundi((Market.swing(_counter.day, _place, fish) - 1.0) * 100.0)
	return ("+%d%%" % change) if change >= 0 else ("%d%%" % change)


func _trend_color(fish: String) -> Color:
	if Market.is_hash(fish):
		return Color("b55088") if Market.wants_hash(_place) else Color("5a6988")
	var change := roundi((Market.swing(_counter.day, _place, fish) - 1.0) * 100.0)
	return Color("63c74d") if change > 3 else (Color("e43b44") if change < -3 else Color("ffd166"))


## The cards of the Backpacks and Trinkets stalls.
func _build_cards() -> void:
	for child in _cards.get_children():
		_cards.remove_child(child)
		child.queue_free()
	if _tab == "bags":
		var have := Bags.current(_save.play)
		_cards.add_child(_card(_bag_pic(Bags.tabs_of(have)), "%s, %s" % [tr(str(have.name)), _tabs_text(Bags.tabs_of(have))], -1, tr("Yours"), false, Callable()))
		for b in Bags.better(_save.play):
			var n := Bags.tabs_of(b)
			var id := str(b.id)
			_cards.add_child(_card(_bag_pic(n), "%s, %s" % [tr(str(b.name)), _tabs_text(n)], int(b.get("pearls", 0)), "", _counter.bag_id == id, func():
				var why := _counter.pick_bag(id)
				if why != "":
					_say(why, Color("e43b44"))
				else:
					Sound.play("ui_tap")
					_say(tr(str(b.get("about", ""))))
				_mine_view.bag = _counter.mine
				_fit_cells()
				_build_cards()
				_refresh()))
		if Bags.better(_save.play).is_empty():
			var done := UiParts.small_label(Color("c0cbdc"))
			done.text = tr("The biggest backpack there is.")
			_cards.add_child(done)
	elif _tab == "eguas":
		_build_egua_cards()
	elif _tab == "steen":
		_build_steen_cards()
	elif _tab == "trinkets":
		var mine := Roundies.owned(_save)
		for t in Roundies.keepsakes():
			var have := int(mine.get(str(t.id), 0))
			if have <= 0:
				continue
			var id := str(t.id)
			var picked := int(_counter.trinkets.get(id, 0))
			_cards.add_child(_card(HudIcons.icon("trinket"), tr(str(t.name)), int(t.get("pearls", 0)), "%d / %d" % [picked, have], picked > 0, func():
				_counter.pick_trinket(id)
				Sound.play("ui_tap")
				_build_cards()
				_refresh()))


## The Eguas stall (issue #279): his own (tap to sell it back), then the
## kinds this market sells, at the lore's price in Forway and the kingdoms.
func _build_egua_cards() -> void:
	var on_pick := func(id: String, about: String):
		var why := _counter.pick_egua(id)
		if why != "":
			_say(why, Color("e43b44"))
		else:
			Sound.play("ui_tap")
			_say(about)
		_mine_view.bag = _counter.mine
		_fit_cells()
		_build_cards()
		_refresh()
	var have := Egua.kind(_save)
	if have != "":
		var selling := _counter.egua == "sell"
		_cards.add_child(_card(Egua.icon(have), tr(str(Egua.entry(have).name)), Egua.sell_price(_save) if selling else -1, tr("Sell") if selling else tr("Yours"), selling, on_pick.bind("sell", tr("Sold back at half the usual price."))))
	for k in Egua.offers(_save):
		var id := str(k.id)
		var note := tr("Stable") if Egua.is_stable(_place) else ""
		_cards.add_child(_card(Egua.icon(id), tr(str(k.name)), Egua.price_at(_place, _counter.day, id), note, _counter.egua == id, on_pick.bind(id, tr(str(k.get("about", ""))))))
	var line := UiParts.paragraph("", 7, Color("c0cbdc"))
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if have != "":
		line.text = tr("A new Egua takes his old one in part payment.")
	elif Egua.is_stable(_place):
		line.text = tr("A stable: Eguas at the usual price. Keeping one costs a pearl a night.")
	else:
		line.text = tr("Eguas cost more away from the stables of Forway and the kingdoms. Keeping one costs a pearl a night.")
	_cards.add_child(line)


## The Steen stall (issue #435): what he has, then a day's bundle and a
## week's, each tap adding to the counter, and a card to take them back.
func _build_steen_cards() -> void:
	var price := Steen.price(_place)
	var have := Steen.sticks(_save)
	var on_pick := func(n: int):
		_counter.pick_steen(n)
		Sound.play("ui_tap")
		_build_cards()
		_refresh()
	var yours: String = tr_n("%d day of Steen", "%d days of Steen", have) % have
	_cards.add_child(_card(HudIcons.icon("steen"), yours, -1, tr("Yours"), false, Callable()))
	_cards.add_child(_card(HudIcons.icon("steen"), tr("A bundle: 1 day"), price, "", _counter.steen > 0, on_pick.bind(1)))
	_cards.add_child(_card(HudIcons.icon("steen"), tr("7 bundles: a week"), price * 7, "", false, on_pick.bind(7)))
	if _counter.steen > 0:
		var on_counter: String = tr_n("On the counter: %d bundle. Pick this to take them back.", "On the counter: %d bundles. Pick this to take them back.", _counter.steen) % _counter.steen
		_cards.add_child(_card(HudIcons.icon("steen"), on_counter, _counter.steen_cost(), "", true, on_pick.bind(-_counter.steen)))
	var line := UiParts.paragraph("", 7, Color("c0cbdc"))
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if Steen.is_home(_place):
		line.text = tr("Steen grows wild around Sanbi, so it's cheapest here. Sinoi chews a bundle every morning.")
	else:
		line.text = tr("Steen comes from around Sanbi: the farther away, the more the road adds to its price. Sinoi chews a bundle every morning.")
	_cards.add_child(line)


func _card(pic: Texture2D, words: String, price: int, note: String, picked: bool, on_press: Callable) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(0, 20)
	b.focus_mode = Control.FOCUS_NONE
	if picked:
		b.add_theme_color_override("font_color", Color("ffd166"))
		var box := StyleBoxFlat.new()
		box.bg_color = Color("262b44")
		box.border_color = Color("ffd166")
		box.set_border_width_all(1)
		box.set_corner_radius_all(3)
		for state in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(state, box)
	if on_press.is_valid():
		b.pressed.connect(on_press)
	else:
		b.disabled = true
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 3
	row.offset_right = -3
	row.add_theme_constant_override("separation", 4)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)
	var icon := TextureRect.new()
	icon.texture = pic
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	icon.custom_minimum_size = Vector2(28, 16)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	var what := UiParts.small_label(Color("eef6fa"))
	what.text = words
	what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	what.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(what)
	if note != "":
		var n := UiParts.small_label(Color("9fc3d6"))
		n.text = note
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(n)
	if price >= 0:
		var cost := Money.new(price, 7, Color("ffd166"))
		cost.interactive = false
		row.add_child(cost)
	return b


## A backpack's grid, 2 px a cell, for its card.
## A backpack's picture: its tabs side by side, each a little 7 x 4 grid
## of dots under a gold tab (issue #307).
static func _bag_pic(tabs: int) -> Texture2D:
	var t := Bags.tab_size()
	var w := t.x + 2
	var img := Image.create(tabs * (w + 1) - 1, t.y + 4, false, Image.FORMAT_RGBA8)
	for i in tabs:
		var x0 := i * (w + 1)
		img.fill_rect(Rect2i(x0, 0, 4, 1), Color("ffd166"))   # its tab
		img.fill_rect(Rect2i(x0, 1, w, t.y + 3), Color("8b9bb4"))
		img.fill_rect(Rect2i(x0 + 1, 2, t.x, t.y + 1), Color("16324a"))
	return ImageTexture.create_from_image(img)


## The purse, the heading and the Deal button.
func _refresh() -> void:
	_purse.amount = int(_save.get("pearls", 0))
	_show_debt()
	_build_head()
	var fish := _counter.fish_count()
	var selling := fish > 0 or _counter.trinket_total() > 0
	var buying := _counter.cost() > 0
	var net := _counter.net()
	_deal.disabled = not _counter.pending() or not _counter.can_afford()
	if not _counter.pending():
		Money.plain(_deal, tr("Nothing on the counter"))
	elif selling and buying:
		if net >= 0:
			Money.relabel(_deal, tr("Deal: you get %s"), [net])
		else:
			Money.relabel(_deal, tr("Deal: you pay %s"), [-net])
	elif buying:
		Money.relabel(_deal, tr("Buy: %s"), [_counter.cost()])
	elif fish > 0 and _counter.trinket_total() == 0:
		Money.relabel(_deal, tr_n("Sell %d fish: %s", "Sell %d fish: %s", fish) % [fish, "%s"], [_counter.fish_total()])
	else:
		Money.relabel(_deal, tr("Sell: %s"), [_counter.fish_total() + _counter.trinket_total()])
	_deal.queue_redraw()
	_stall_view.queue_redraw()
	_mine_view.queue_redraw()


func _on_deal() -> void:
	var had := Bags.current(_save.play)
	var bought := []
	for p in _counter.mine.pieces:
		if p.get("for_sale", false):
			bought.append(tr(str(Gear.entry(str(p.item)).name)))
	var steen := _counter.steen
	var out := _counter.deal()
	if out.is_empty():
		return
	out["steen"] = steen
	Sound.play("coins" if int(out.earned) >= 20 or int(out.paid) > 0 else "coin")
	SaveManager.save_local()
	_pick_tab(_tab)   # the stalls are restocked
	_shown_after_deal(out, had, bought)


## Forway's line (issue #373): only while he owes Forway; the green part is
## what Forway's share of the counter would pay off if he deals now.
func _show_debt() -> void:
	var owed := Loans.forway_owed(_save)
	var was := _debt.visible
	_debt.visible = owed > 0
	if owed > 0:
		_debt.show_debt(Loans.forway_paid(_save), owed, _counter.forway_share())
	if was != _debt.visible:
		_fit_cells.call_deferred()


## The merchants' hearts row.
func _show_hearts() -> void:
	for c in _hearts_box.get_children():
		c.queue_free()
	var label := UiParts.small_label(Color("c0cbdc"))
	label.text = tr("Merchants")
	_hearts_box.add_child(label)
	_hearts_box.add_child(HeartRow.new(Merchants.hearts(_save, _place), Merchants.max_hearts()))


## What the deal did, on the line under the backpack.
func _shown_after_deal(out: Dictionary, had: Dictionary, bought: Array) -> void:
	_show_hearts()
	if int(out.get("hearts", 0)) > 0:
		Sound.play("fanfare")
		_say(tr("+♥ The merchants here like Sinoi more: %d of %d hearts.") % [Merchants.hearts(_save, _place), Merchants.max_hearts()], Color("ff8fa8"))
		return
	if int(out.forway) > 0:
		_clear_info()
		_info.add_child(Money.text(tr("Sold for %s; Forway took %s."), [int(out.earned), int(out.forway)], 7, Color("ffd166"), false))
	elif int(out.earned) > 0:
		_say_money(tr("Sold for %s."), int(out.earned), Color("ffd166"))
	elif Bags.current(_save.play) != had:
		_say(tr("Sinoi now carries the %s.") % tr(str(Bags.current(_save.play).name)), Color("ffd166"))
	elif not bought.is_empty():
		_say(tr("Sinoi now carries the %s.") % bought[0], Color("ffd166"))
	elif bool(out.get("chewed", false)):
		# He went without, so he chewed one at once (issue #488).
		var left := Steen.sticks(_save)
		_say(tr_n("Sinoi chews a bundle at once and calms down. Steen for %d more day.", "Sinoi chews a bundle at once and calms down. Steen for %d more days.", left) % left, Color("ffd166"))
	elif int(out.get("steen", 0)) > 0:
		var n := Steen.sticks(_save)
		_say(tr_n("Sinoi has Steen for %d day.", "Sinoi has Steen for %d days.", n) % n, Color("ffd166"))


## Home or an inn (issue #126).
func _on_sleep() -> void:
	SaveManager.save_local()
	SleepMenu.go_to_bed(self)


func _to_map() -> void:
	Market.after_trip = false
	# Opened from the trip's Out of energy card: Back goes back to it (#812;
	# Deovandski: "instead of returning to the out of energy screen like the
	# \"eat\" screen").
	if Market.back_to != "":
		var scene := Market.back_to
		Market.back_to = ""
		Market.section = ""
		Market.came_back = true
		get_tree().change_scene_to_file(scene)
		return
	# Back to the Market's menu it was opened from.
	MarketMenu.reopen = Market.section != ""
	Market.section = ""
	get_tree().change_scene_to_file("res://scenes/play_map.tscn")
