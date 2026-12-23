extends Control
## The Forway embassy at Sinoi's place (issue #84). Every named city and
## kingdom has one (World Lore: embassies bank, lend, post quests).
## A clerk menu (issue #495; Deovandski picked option C of three, 2026-12-10,
## after "there is a lot of text in the embassy"): the guard, one line from
## him, and the four services as tabs on one panel (issue #820; Deovandski:
## "a tabbed system. Loan is selected by default and shows its contents in a
## panel below the buttons"), each tab with a badge when something waits there:
## - Loan: one at a time, 3% a day; while it's owed, 70% of every sale and
##   bounty goes to Forway. Pay it back any time.
## - Store: balls stored with Forway grow a little each day, and bandits
##   can't take them; taking them out takes two days (issue #270).
## - Bounties: today's Hash bounties; hand in a matching Hash fish.
## - Junk: Forway pays for junk brought in (issue #349).

const LOAN := "loan"
const STORE := "store"
const BOUNTIES := "bounties"
const JUNK := "junk"
const ESCORT := "escort"   # a Forway escort for the road (issue #968)

var _save: Dictionary
var _place := ""
var _bag: Backpack
var _box: VBoxContainer   # the home screen, or the open pop-up's box while it fills
var _home: VBoxContainer
var _tabs: FolderTabs
var _tab := LOAN          # the picked tab, kept over a deal's rebuild
var _kinds: Array = []    # the tabs' services, in order
var uses_shoulders := true   # L1 and R1 switch the tabs (FolderTabs)
var _purse: Money
var _guard: Sheet
var _art: Control
var _t := 0.0


func _ready() -> void:
	theme = UiTheme.build()
	_save = get_node("/root/SaveManager").data
	_place = str(_save.get("location", Travel.start()))
	_bag = Bags.backpack(_save.play)
	var bg := ColorRect.new()
	bg.color = Color("1a2130")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var top := HBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 2
	top.offset_right = -2
	top.offset_top = 2
	top.offset_bottom = 15
	top.add_theme_constant_override("separation", 4)
	add_child(top)
	top.add_child(UiParts.back_button(tr("< Map"), func(): get_tree().change_scene_to_file("res://scenes/play_map.tscn")))
	var title := UiParts.line(tr("Forway embassy"), 9, Color("8fd3ff"))
	top.add_child(title)
	_purse = Money.new(0, 8, Color("ffd166"))
	top.add_child(_purse)
	# A Forway guard at a black desk, writing with a blue feather and now and
	# then looking up at Sinoi (issue #118), at twice the size.
	_guard = Sheet.open("res://assets/placeholder/characters/forway_guard")
	_art = Control.new()
	_art.anchor_left = 0.5
	_art.anchor_right = 0.5
	_art.offset_left = -64
	_art.offset_right = 64
	_art.offset_top = 16
	_art.offset_bottom = 112
	TapSize.under_bar(_art)
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.draw.connect(func():
		if _guard != null:
			_art.draw_set_transform(Vector2.ZERO, 0.0, Vector2(2, 2))
			_guard.draw(_art, _guard.frame_at("idle", _t), Vector2.ZERO))
	add_child(_art)

	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.offset_left = 4
	scroll.offset_right = -4
	scroll.offset_top = 112
	scroll.offset_bottom = -4
	TapSize.under_bar(scroll)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	_home = VBoxContainer.new()
	_home.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_home.add_theme_constant_override("separation", 4)
	scroll.add_child(_home)
	# A broken blood contract is told on its quest now (#723), not here.
	if not Bank.take_broken(_save).is_empty():
		get_node("/root/SaveManager").save_local()
	_build()


func _process(delta: float) -> void:
	_t += delta
	_art.queue_redraw()


## The home screen: the guard's line and the four tiles (or, on Forrday,
## the closed sign; with the badge flagged, only the loan).
func _build() -> void:
	for child in _home.get_children():
		_home.remove_child(child)
		child.queue_free()
	_purse.amount = int(_save.get("pearls", 0))
	# Forrday, the rest day: embassies are closed to the public (World Lore;
	# issue #144).
	var today := int(_save.play.get("day", 1))
	if VrakiDate.is_rest_day(today):
		_home.add_child(_label(tr("Closed: it's Forrday, the rest day. The embassy opens again tomorrow: %s") % VrakiDate.text(today + 1), 8, Color("feae34")))
		return
	var flagged := ForwayDebt.in_default(_save)
	var say := tr("Your badge is flagged.") if flagged else tr("What can Forway do for you?")
	var line := _label(say, 8, Color("e43b44") if flagged else Color("d7e6ec"))
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_home.add_child(line)
	# Forway called the debt in (issue #327): this window only takes payments.
	var kinds := [LOAN] if flagged else [LOAN, STORE, BOUNTIES, JUNK, ESCORT]
	_kinds = kinds
	if not kinds.has(_tab):
		_tab = LOAN
	var words := {LOAN: tr("Loan"), STORE: tr("Store"), BOUNTIES: tr("Bounties"), JUNK: tr("Junk"), ESCORT: tr("Escort")}
	var list := []
	for kind in kinds:
		list.append({"icon": HudIcons.icon("pennant" if kind == ESCORT else "embassy_" + kind), "text": str(words[kind]), "color": colour(kind)})
	_tabs = FolderTabs.new()
	_tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tabs.set_tabs(list, kinds.find(_tab))
	_tabs.changed.connect(func(i: int):
		_tab = str(kinds[i])
		_fill_tab())
	_home.add_child(_tabs)
	for i in kinds.size():
		_dress_tab(_tabs.tab_button(i), str(kinds[i]))
	_fill_tab()


## The picked service in the panel under the tabs: its title, then fill().
func _fill_tab() -> void:
	var body := _tabs.body
	for child in body.get_children():
		body.remove_child(child)
		child.queue_free()
	body.add_child(UiParts.line(title(_tab), 9, colour(_tab)))
	var into := VBoxContainer.new()
	into.add_theme_constant_override("separation", 3)
	body.add_child(into)
	fill(_tab, into)


## A service's colour: its tab and the panel's frame while it's picked.
static func colour(kind: String) -> Color:
	return Color("b55088") if kind == BOUNTIES else (Color("63c74d") if kind == JUNK else Color("8fd3ff"))


## A tab's badge when something waits there, and its hold that explains it.
func _dress_tab(tile: Button, kind: String) -> void:
	var badge := _badge_for(kind)
	if not badge.is_empty():
		var tag := Label.new()
		tag.text = str(badge.text)
		tag.add_theme_font_size_override("font_size", 7)
		tag.add_theme_color_override("font_color", Color("181425"))
		tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		tag.custom_minimum_size = Vector2(10, 0)
		var style := StyleBoxFlat.new()
		style.bg_color = badge.color
		style.set_corner_radius_all(5)
		style.content_margin_left = 2
		style.content_margin_right = 2
		tag.add_theme_stylebox_override("normal", style)
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.add_child(tag)
		# In the tile's top corner on the reading end (left in Arabic).
		var place := func() -> void:
			if is_instance_valid(tag) and is_instance_valid(tile):
				tag.size = tag.get_combined_minimum_size()
				var x := 2.0 if tile.is_layout_rtl() else tile.size.x - tag.size.x - 2.0
				tag.position = Vector2(x, 2.0)
		tile.resized.connect(place)
		place.call_deferred()
	Explain.attach(tile, title(kind), about(kind), HudIcons.icon("embassy_" + kind))


## What waits behind a tile: {"text", "color"}, or {} for nothing.
func _badge_for(kind: String) -> Dictionary:
	match kind:
		LOAN:
			var state := ForwayDebt.state(_save)
			if ForwayDebt.in_default(_save) or state == ForwayDebt.WARNED:
				return {"text": "!", "color": Color("e43b44")}
			if Loans.forway_owed(_save) > 0:
				return {"text": "!", "color": Color("ffd166")}
		STORE:
			if Bank.ready_at(_save, _place) > 0 or Bank.repaid(_save) > 0:
				return {"text": "!", "color": Color("63c74d")}
		BOUNTIES:
			var ready := 0
			for bounty in Loans.bounties(_save, _place):
				if not bool(bounty.done) and _has(str(bounty.fish)):
					ready += 1
			if ready > 0:
				return {"text": str(ready), "color": Color("63c74d")}
		JUNK:
			var n := mini(Junk.pieces(_bag).size(), Junk.cleanup_left(_save, _place))
			if n > 0:
				return {"text": str(n), "color": Color("63c74d")}
	return {}


## A tile's name, as its pop-up's title.
static func title(kind: String) -> String:
	match kind:
		LOAN:
			return TranslationServer.translate("Forway loan")
		STORE:
			return TranslationServer.translate("Store balls with Forway")
		BOUNTIES:
			return TranslationServer.translate("Today's Hash bounties")
		ESCORT:
			return TranslationServer.translate("A Forway escort")
	return TranslationServer.translate("Clean up the waters")


## What a tile is for, when held.
static func about(kind: String) -> String:
	match kind:
		LOAN:
			return TranslationServer.translate("Borrow balls from Forway, or pay back what you owe.")
		STORE:
			return TranslationServer.translate("Keep balls safe with Forway, where bandits can't take them.")
		BOUNTIES:
			return TranslationServer.translate("Forway pays for the Hash fish on today's list.")
		ESCORT:
			return TranslationServer.translate("A Forway guard goes with you on your next trip and waves off the bandits.")
	return TranslationServer.translate("Forway pays for junk you bring in from the water.")


## Picks a service's tab (the tests open each one this way).
func _open(kind: String) -> void:
	if _tabs == null or not is_instance_valid(_tabs):
		return
	if _kinds.has(kind):
		_tabs.select(_kinds.find(kind))


## The controller legend: L1 and R1 switch the tabs.
func prompts() -> Array:
	return [["tabs", tr("Services")], ["move", tr("Move")], ["ui_accept", tr("Select")], ["ui_cancel", tr("Map")]]


## After a deal: the purse, the tabs' badges and the picked service.
func _refresh() -> void:
	_build()


## Fills `into` with a service (the pop-up's box): its rule in a line or
## two, where it stands, and its buttons.
func fill(kind: String, into: VBoxContainer) -> void:
	_box = into
	match kind:
		LOAN:
			_loan()
		STORE:
			_banking()
		BOUNTIES:
			_bounties()
		JUNK:
			_junk()
		ESCORT:
			_escort()


## A Forway escort for the next trip (issue #968): booked here, paid with
## the fare when he leaves.
func _escort() -> void:
	_box.add_child(_label(tr("A Forway guard goes with you on your next trip, wherever you go. The Blue Wozens, the Aldemeri bandits and smugglers see the badge and let you pass."), 7, Color("c0cbdc")))
	var cost := Money.text(tr("%s a circle, added to the fare when you leave."), [ForwayEscort.per_circle()], 7, Color("ffd166"), false)
	cost.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_box.add_child(cost)
	if ForwayEscort.with_him(_save):
		_box.add_child(_label(tr("Your escort is with you on this trip."), 8, Color("8fd3ff")))
	elif ForwayEscort.booked(_save):
		_box.add_child(_label(tr("Booked for your next trip."), 8, Color("63c74d")))
		_box.add_child(UiParts.button(tr("Cancel the escort"), func():
			ForwayEscort.book(_save, false)
			get_node("/root/SaveManager").save_local()
			_refresh()))
	else:
		_box.add_child(UiParts.button(tr("Book an escort"), func():
			ForwayEscort.book(_save, true)
			get_node("/root/SaveManager").save_local()
			Sound.play("ui_tap")
			_refresh()))


func _loan() -> void:
	var rate := roundi(Loans.forway_rate(_save) * 100.0)
	var share := roundi(Loans.garnish_share(_save) * 100.0)   # data/loans.json
	var owed := Loans.forway_owed(_save)
	# Forway called the debt in (issue #327): this window only takes payments.
	if ForwayDebt.in_default(_save):
		_box.add_child(_label(tr("Your badge is flagged."), 9, Color("e43b44")))
		var debt := Money.text(tr("You owe Forway %s"), [owed], 8, Color("ffd166"))
		debt.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_box.add_child(debt)
		_box.add_child(_label(tr("Forway called in your debt. The interest has stopped, but until it's paid, %d%% of everything you sell or hand in goes to Forway, and this embassy only takes payments.") % share, 7, Color("c0cbdc")))
		_add_pay_buttons(owed)
		return
	if owed > 0:
		var debt := Money.text(tr("You owe Forway %s"), [owed], 8, Color("ffd166"))
		debt.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_box.add_child(debt)
		_box.add_child(_label(tr("It grows %d%% a day. %d%% of everything you sell or hand in goes to Forway until it's paid.") % [rate, share], 7, Color("c0cbdc")))
		if ForwayDebt.state(_save) == ForwayDebt.WARNED:   # issue #327
			var warn := Money.text(tr("Forway's notice: pay something within %d days, and before you owe %s, or Forway calls the debt in.") % [maxi(ForwayDebt.days_left(_save), 0), "%s"], [ForwayDebt.limit(_save)], 7, Color("f77622"))
			warn.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			_box.add_child(warn)
		_add_pay_buttons(owed)
	else:
		_box.add_child(_label(tr("One loan at a time, %d%% a day, signed in blood like every contract. Until it's paid, %d%% of everything you sell or hand in goes to Forway.") % [rate, share], 7, Color("c0cbdc")))
		# While the sharks threaten Itanema, Forway lends what he's short of
		# paying them (Deovandski, issues #152, #274).
		if Loans.can_borrow_to_pay(_save):
			_box.add_child(_label(tr("The guard has heard about the loan sharks' threat. Forway can lend you what you're short of paying them."), 7, Color("e43b44")))
			_box.add_child(Money.button(tr("Borrow what you're short: %s"), [Loans.threat_short(_save)], _borrow_to_pay))
		if ForwayDebt.refuses_loans(_save):   # paid off after Forway called it in (issue #327)
			_box.add_child(_label(tr("Forway called in your last loan. Your badge is clear, but Forway won't lend to you again."), 7, Color("f77622")))
		else:
			var row := UiParts.flow_row(3, true)
			for amount in Loans.forway_amounts():
				var b := Money.button(tr("Borrow %s"), [amount], _borrow.bind(amount), 7)
				b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				row.add_child(b)
			_box.add_child(row)


func _bounties() -> void:
	var board := Loans.bounties(_save, _place)
	for bounty in board:
		var fish := FishCatalog.entry(str(bounty.fish))
		var panel := PanelContainer.new()
		var style := StyleBoxFlat.new()
		style.bg_color = Color("241c2c")
		style.border_color = Color("b55088")
		style.set_border_width_all(1)
		style.set_content_margin_all(3)
		panel.add_theme_stylebox_override("panel", style)
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 4)
		panel.add_child(line)
		var pic := TextureRect.new()
		pic.texture = FishCatalog.art(str(bounty.fish), 16)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		pic.custom_minimum_size = Vector2(16, 16)
		pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		FishTap.attach(pic, str(bounty.fish))   # a tap: the fish pop-up (#940)
		line.add_child(pic)
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 0)
		col.add_child(_label(tr(str(fish.get("name", bounty.fish))), 8, Color("eef6fa")))
		var reward := Money.text(tr("Reward: %s"), [int(bounty.reward)], 7, Color("ffd166"))
		reward.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		col.add_child(reward)
		line.add_child(col)
		if bool(bounty.done):
			line.add_child(_tag(tr("Paid"), Color("63c74d")))
		elif _has(str(bounty.fish)):
			var hand := UiParts.small_button(tr("Hand in"), _claim.bind(bounty))
			hand.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			line.add_child(hand)
		else:
			line.add_child(_tag(tr("Bring one"), Color("5a6988")))
		_box.add_child(panel)
	_box.add_child(_label(tr("New bounties every day, and every embassy posts its own."), 7, Color("5a6988")))
	_proofs()


## Proof of a Hash creature (issue #721; the World Lore's Beasts › Hash {X}: one
## piece is brought back as proof): a Hash piece from the line counts.
func _proofs() -> void:
	var left := Junk.proof_left(_save, _place)
	var line := Money.text(tr("A piece of a Hash creature counts as proof: %s each.") + " " + (tr_n("%d more today.", "%d more today.", left) % left), [Junk.proof_pearls()], 7, Color("c0cbdc"))
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_box.add_child(line)
	var n := Junk.proofs(_bag).size()
	if left > 0 and n > 0:
		_box.add_child(UiParts.button(tr_n("Hand in a Hash piece (%d in your backpack)", "Hand in a Hash piece (%d in your backpack)", n) % n, _hand_in_proof, 8))


func _hand_in_proof() -> void:
	if Junk.hand_in_proof(_save, _bag, _place) < 0:
		return
	_save.play.backpack = _bag.to_dict()
	get_node("/root/SaveManager").save_local()
	Sound.play("coin")
	_refresh()


func _junk() -> void:
	# Cleaning up the waters (issue #349; Deovandski: "junk bounties (an
	# embassy or market pays for cleaning up junk)").
	var left := Junk.cleanup_left(_save, _place)
	var each := int(Junk.cleanup().get("pearls", 2))
	var line := Money.text(tr("Forway pays %s for each piece of junk you bring in.") + " " + (tr_n("%d more today.", "%d more today.", left) % left), [each], 7, Color("c0cbdc"))
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_box.add_child(line)
	var junk := Junk.pieces(_bag).size()
	if left > 0 and junk > 0:
		_box.add_child(UiParts.button(tr_n("Hand in a piece of junk (%d in your backpack)", "Hand in a piece of junk (%d in your backpack)", junk) % junk, _hand_in_junk, 8))
	elif left > 0:
		_box.add_child(_label(tr("No junk in your backpack."), 7, Color("5a6988")))


func _hand_in_junk() -> void:
	if Junk.hand_in(_save, _bag, _place) < 0:
		return
	_save.play.backpack = _bag.to_dict()
	get_node("/root/SaveManager").save_local()
	Sound.play("coin")
	_refresh()


## Storing balls with Forway, and the stranger's blood contracts (issue #270).
func _banking() -> void:
	_box.add_child(_label(tr_n("What you store grows %s a month, and bandits can't take it. Taking it out here takes %d day while a Winga flies to Forway and back.", "What you store grows %s a month, and bandits can't take it. Taking it out here takes %d days while a Winga flies to Forway and back.", Bank.wait_days(_place)) % [Bank.rate_text(), Bank.wait_days(_place)], 7, Color("c0cbdc")))
	var stored := Bank.stored(_save)
	var have := Money.text(tr("Stored with Forway: %s"), [stored], 8, Color("ffd166"))
	have.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_box.add_child(have)
	var pearls := int(_save.get("pearls", 0))
	if pearls > 0:
		var row := UiParts.flow_row(3, true)
		for amount in Bank.amounts():
			if int(amount) < pearls:
				row.add_child(_wide(Money.button(tr("Store %s"), [int(amount)], _store.bind(int(amount)), 7)))
		row.add_child(_wide(Money.button(tr("Store all: %s"), [pearls], _store.bind(-1), 7)))
		_box.add_child(row)
	if stored > 0:
		var row := UiParts.flow_row(3, true)
		for amount in Bank.amounts():
			if int(amount) < stored:
				row.add_child(_wide(Money.button(tr("Take out %s"), [int(amount)], _take_out.bind(int(amount)), 7)))
		row.add_child(_wide(Money.button(tr("Take out all: %s"), [stored], _take_out.bind(-1), 7)))
		_box.add_child(row)
	# What's on its way here, what's ready, and what waits at other embassies.
	var today := int(_save.play.get("day", 1))
	var ready := Bank.ready_at(_save, _place)
	if ready > 0:
		_box.add_child(Money.button(tr("Collect what's ready: %s"), [ready], _collect))
	for o in Bank.waiting_at(_save, _place):
		if int(o.ready) > today:
			var line := Money.text(tr("%s on its way here: ready %s") % ["%s", VrakiDate.text(int(o.ready))], [int(o.amount)], 7, Color("c0cbdc"))
			line.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			_box.add_child(line)
	for o in Bank.waiting_elsewhere(_save, _place):
		var line := Money.text(tr("%s waits at the %s embassy.") % ["%s", tr(str(Travel.place(str(o.place)).get("name", o.place)))], [int(o.amount)], 7, Color("5a6988"))
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_box.add_child(line)
	# Blood contracts: what a stranger paid back is collected here; how each
	# contract stands is told on its quest in the Journal, not here (#723;
	# Deovandski: "If the person pays or not, is notified on the quest, not on
	# the embassy screen").
	var back := Bank.repaid(_save)
	if back > 0:
		_box.add_child(Money.button(tr("Collect what a stranger paid back: %s"), [back], _collect_repaid))


func _wide(b: Button) -> Button:
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return b


func _store(amount: int) -> void:
	if Bank.deposit(_save, amount) > 0:
		get_node("/root/SaveManager").save_local()
		Sound.play("coin")
		_refresh()


func _take_out(amount: int) -> void:
	if Bank.withdraw(_save, amount, _place) > 0:
		get_node("/root/SaveManager").save_local()
		Sound.play("coin")
		_refresh()


func _collect() -> void:
	if Bank.collect(_save, _place) > 0:
		get_node("/root/SaveManager").save_local()
		Sound.play("coins")
		_refresh()


func _collect_repaid() -> void:
	if Bank.collect_repaid(_save) > 0:
		get_node("/root/SaveManager").save_local()
		Sound.play("coins")
		_refresh()


func _add_pay_buttons(owed: int) -> void:
	var pearls := int(_save.get("pearls", 0))
	if pearls >= owed:
		_box.add_child(Money.button(tr("Pay it all: %s"), [owed], _pay.bind(-1)))
	elif pearls > 0:
		_box.add_child(Money.button(tr("Pay what you have: %s"), [pearls], _pay.bind(-1)))


func _has(fish: String) -> bool:
	for piece in _bag.fish():
		if str(piece.get("data", {}).get("fish", piece.item)) == fish and not bool(piece.get("data", {}).get("young", false)):
			return true
	return false


func _borrow(amount: int) -> void:
	if Loans.borrow_forway(_save, amount):
		get_node("/root/SaveManager").save_local()
		Sound.play("coins")
		_refresh()


func _borrow_to_pay() -> void:
	if Loans.borrow_to_pay(_save) > 0:
		get_node("/root/SaveManager").save_local()
		Sound.play("coins")
		_refresh()


func _pay(amount: int) -> void:
	if Loans.pay_forway(_save, amount) > 0:
		get_node("/root/SaveManager").save_local()
		Sound.play("coin")
		_refresh()


func _claim(bounty: Dictionary) -> void:
	var got := Loans.claim_bounty(_save, _bag, bounty)
	if got.is_empty():
		return
	_save.play.backpack = _bag.to_dict()
	get_node("/root/SaveManager").save_local()
	Sound.play("fanfare")
	_refresh()


## A short word on the right of a bounty (no wrapping).
func _tag(text: String, color: Color) -> Label:
	var l := UiParts.line(text, 7, color)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l


func _label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l
