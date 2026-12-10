extends Control
## The Forway embassy at Sinoi's place (issue #84). Every named city and
## kingdom has one (World Lore: embassies bank, lend, post quests). Two
## things here:
## - A Forway loan: one at a time, 3% a day; while it's owed, 70% of every
##   sale and bounty goes to Forway. Pay it back here any time.
## - Storing balls with Forway (issue #270): they grow a little each day, and
##   bandits can't take them; taking them out takes two days.
## - Today's Hash bounties: hand in a matching Hash fish for the reward.

var _save: Dictionary
var _place := ""
var _bag: Backpack
var _box: VBoxContainer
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
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	_box = VBoxContainer.new()
	_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_box.add_theme_constant_override("separation", 3)
	scroll.add_child(_box)
	_build()


func _process(delta: float) -> void:
	_t += delta
	_art.queue_redraw()


func _build() -> void:
	for child in _box.get_children():
		_box.remove_child(child)
		child.queue_free()
	_purse.amount = int(_save.get("pearls", 0))
	_box.add_child(_label(tr("%s embassy. Forway lends, keeps your balls safe, and pays bounties on Hash fish to keep the waters safe for fishers and hunters.") % tr(str(Travel.place(_place).get("name", _place))), 7, Color("c0cbdc")))
	# Forrday, the rest day: embassies are closed to the public (World Lore;
	# issue #144).
	var today := int(_save.play.get("day", 1))
	if VrakiDate.is_rest_day(today):
		_box.add_child(_label(tr("Closed: it's Forrday, the rest day. The embassy opens again tomorrow: %s") % VrakiDate.text(today + 1), 8, Color("feae34")))
		return

	# The loan.
	_box.add_child(_label(tr("Forway loan"), 9, Color("8fd3ff")))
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

	_banking()

	# The bounties.
	_box.add_child(_label(tr("Today's Hash bounties"), 9, Color("b55088")))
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

	# Cleaning up the waters (issue #349; Deovandski: "junk bounties (an
	# embassy or market pays for cleaning up junk)").
	_box.add_child(_label(tr("Clean up the waters"), 9, Color("63c74d")))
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
	_build()


## Storing balls with Forway, and the stranger's blood contracts (issue #270).
func _banking() -> void:
	_box.add_child(_label(tr("Store balls with Forway"), 9, Color("8fd3ff")))
	_box.add_child(_label(tr("What you store grows %s a day, and bandits can't take it. Taking it out takes %d days while the embassy writes to Forway.") % [Bank.rate_text(), Bank.wait_days()], 7, Color("c0cbdc")))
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
	# Blood contracts: a stranger's loan that came back, or never did.
	var back := Bank.repaid(_save)
	if back > 0:
		_box.add_child(_label(tr("A stranger kept his blood contract: Forway holds what he paid back."), 7, Color("63c74d")))
		_box.add_child(Money.button(tr("Collect it: %s"), [back], _collect_repaid))
	for amount in Bank.take_broken(_save):
		var gone := Money.text(tr("The stranger who borrowed %s never came back."), [int(amount)], 7, Color("e43b44"))
		gone.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_box.add_child(gone)
		get_node("/root/SaveManager").save_local()
	for l in Bank.state(_save).lent:
		var due := Money.text((tr("Lent %s to a stranger. Due back %s.") % ["%s", VrakiDate.text(int(l.due))]).replace("..", "."), [int(l.amount)], 7, Color("c0cbdc"))
		due.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_box.add_child(due)


func _wide(b: Button) -> Button:
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return b


func _store(amount: int) -> void:
	if Bank.deposit(_save, amount) > 0:
		get_node("/root/SaveManager").save_local()
		Sound.play("coin")
		_build()


func _take_out(amount: int) -> void:
	if Bank.withdraw(_save, amount, _place) > 0:
		get_node("/root/SaveManager").save_local()
		Sound.play("coin")
		_build()


func _collect() -> void:
	if Bank.collect(_save, _place) > 0:
		get_node("/root/SaveManager").save_local()
		Sound.play("coins")
		_build()


func _collect_repaid() -> void:
	if Bank.collect_repaid(_save) > 0:
		get_node("/root/SaveManager").save_local()
		Sound.play("coins")
		_build()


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
		_build()


func _borrow_to_pay() -> void:
	if Loans.borrow_to_pay(_save) > 0:
		get_node("/root/SaveManager").save_local()
		Sound.play("coins")
		_build()


func _pay(amount: int) -> void:
	if Loans.pay_forway(_save, amount) > 0:
		get_node("/root/SaveManager").save_local()
		Sound.play("coin")
		_build()


func _claim(bounty: Dictionary) -> void:
	var got := Loans.claim_bounty(_save, _bag, bounty)
	if got.is_empty():
		return
	_save.play.backpack = _bag.to_dict()
	get_node("/root/SaveManager").save_local()
	Sound.play("fanfare")
	_build()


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
