extends Control
## The loan shark (issue #85; Deovandski, 2026-12-03). One works every
## region, unnamed: a private lender, or someone from one of the factions,
## not a faction of his own (issue #268; his placeholder sprite isn't tied to
## anyone). He lends one loan per region at 4% a day or more (issue #429), takes nothing
## automatically, and wants it all back by a final day. Less paperwork than
## Forway, but signed in blood like every contract in the world, Forway's
## too (Deovandski, 2026-12-04). He also sells Fake Skin, the nari gel that
## gives Sinoi someone else's face for a few nights so the days late stop
## counting, though every gel makes the sharks angrier. Late loans fill the
## danger bar, and the sharks may go for Sinoi's daughter Itanema.


var _save: Dictionary
var _place := ""
var _region := ""
var _leave: Button
var _repay: Button
var _box: VBoxContainer
var _purse: Money
var _danger: DangerBar
var _sprite: Sheet
var _art: Control
var _t := 0.0
var _called_off := false   # every shark just paid: the threat is over (issue #274)


func _ready() -> void:
	theme = UiTheme.build()
	_save = get_node("/root/SaveManager").data
	_place = str(_save.get("location", Travel.start()))
	_region = Market.region(_place)
	_sprite = Sheet.open(Loans.shark_sprite(_region))   # each region has its own shark (issue #273)
	if Loans.threatened(_save):   # they've threatened Itanema: her music (issue #434)
		Sound.music("trouble")
	var bg := ColorRect.new()
	bg.color = Color("1c1220")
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
	_leave = UiParts.back_button(tr("< Map"), func(): get_tree().change_scene_to_file("res://scenes/play_map.tscn"))
	top.add_child(_leave)
	var title := UiParts.line(tr("Loan shark"), 9, Color("e43b44"))
	top.add_child(title)
	_purse = Money.new(0, 8, Color("ffd166"))
	top.add_child(_purse)

	# Him, flipping a pearl, at twice the size (the frame's top is empty).
	_art = Control.new()
	_art.anchor_left = 0.5
	_art.anchor_right = 0.5
	_art.offset_left = -48
	_art.offset_right = 48
	_art.offset_top = -6
	_art.offset_bottom = 90
	TapSize.under_bar(_art)
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.draw.connect(func():
		if _sprite != null:
			_art.draw_set_transform(Vector2.ZERO, 0.0, Vector2(2, 2))
			_sprite.draw(_art, _sprite.frame_at("idle", _t), Vector2.ZERO))
	add_child(_art)

	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.offset_left = 10
	scroll.offset_right = -4
	scroll.offset_top = 88
	scroll.offset_bottom = -4
	TapSize.under_bar(scroll)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	_box = VBoxContainer.new()
	_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_box.add_theme_constant_override("separation", 3)
	scroll.add_child(_box)
	_danger = DangerBar.new()
	add_child(_danger)
	_build()


func _process(delta: float) -> void:
	_t += delta
	_art.queue_redraw()


func _build() -> void:
	for child in _box.get_children():
		_box.remove_child(child)
		child.queue_free()
	_repay = null
	_purse.amount = int(_save.get("pearls", 0))
	_danger.refresh(_save)
	if _called_off:
		_box.add_child(_label(tr("Paid in full. \"A pleasure doing business. Give your girl our best.\" The threat is over."), 8, Color("63c74d")))
	elif Loans.threatened(_save):
		# They threaten Itanema (issue #274): every shark loan is due.
		var left := Loans.threat_days_left(_save)
		_box.add_child(_label(tr("\"Sweet girl you have. Sleeps like a stone. Pay us everything by %s, or next time we take her.\"") % VrakiDate.text(Loans.threat_due(_save)), 8, Color("e43b44")))
		_box.add_child(_label(tr_n("%d day left.", "%d days left.", left) % left if left > 0 else tr("Today is the last day."), 7, Color("c0cbdc")))
	# Organized (issue #680): one debt, and every shark collects it.
	if Loans.united(_save):
		_box.add_child(_label(tr("\"We talked, the lot of us. It's one debt now, and every one of us collects it. No more deals, no more loans.\""), 8, Color("e43b44")))
	var rate := roundi(Loans.shark_rate(_save, Loans.united_region(_save) if Loans.united(_save) else _region) * 100.0)
	var owed := Loans.shark_owed(_save, _region)
	if owed > 0:
		var debt := Money.text(tr("You owe him %s"), [owed], 8, Color("ffd166"))
		debt.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_box.add_child(debt)
		var left := Loans.days_left(_save, _region)
		if left >= 0:
			_box.add_child(_label(tr_n("Grows %d%% a day. All of it is due in %d day.", "Grows %d%% a day. All of it is due in %d days.", left) % [rate, left], 7, Color("c0cbdc")))
		else:
			_box.add_child(_label(tr_n("Grows %d%% a day. It's %d day late.", "Grows %d%% a day. It's %d days late.", -left) % [rate, -left], 7, Color("e43b44")))
		var pearls := int(_save.get("pearls", 0))
		if pearls >= owed:
			_repay = Money.button(tr("Pay it all: %s"), [owed], _pay)
			_box.add_child(_repay)
		elif pearls > 0:
			_repay = Money.button(tr("Pay what you have: %s"), [pearls], _pay)
			_box.add_child(_repay)
		# Buy time (issue #429): a share of the debt now for a month more.
		var share := roundi(Loans.buy_time_share(_save, _region) * 100.0)
		_box.add_child(_label(tr("\"Pay %d%% now and you get another %d days. Next time it costs more.\"") % [share, Loans.buy_time_days()], 7, Color("eef6fa")))
		var buy := Money.button(tr("Buy time: %s"), [Loans.buy_time_price(_save, _region)], _buy_time)
		buy.disabled = not Loans.can_buy_time(_save, _region)
		_box.add_child(buy)
	elif not Loans.threatened(_save) and not Loans.united(_save):
		_box.add_child(_label(tr("\"Need pearls? No questions, no shares. Sign in blood and they're yours.\""), 8, Color("eef6fa")))
		_box.add_child(_label(tr("One loan in this region, %d%% a day, signed in blood. Nothing is taken from your sales: pay it all back here within %d days.") % [rate, int(Loans.config().get("sharks", {}).get("days", 10))], 7, Color("c0cbdc")))
		var row := UiParts.flow_row(3, true)
		for amount in Loans.shark_amounts():
			var b := Money.button(tr("Borrow %s"), [amount], _borrow.bind(amount), 7)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(b)
		_box.add_child(row)

	# Fake Skin (the World Lore's nari gel, issue #268): only worth it while he
	# owes a shark somewhere (and no use once they've threatened Itanema).
	if Loans.shark_total(_save) > 0 and not Loans.threatened(_save):
		_box.add_child(_label(tr("Fake Skin (nari gel)"), 9, Color("b55088")))
		_box.add_child(_label(tr_n("A nari gel that gives Sinoi someone else's face for %d night: the days late stop counting. Every gel makes the sharks angrier, and when the danger is high they find him anyway.", "A nari gel that gives Sinoi someone else's face for %d nights: the days late stop counting. Every gel makes the sharks angrier, and when the danger is high they find him anyway.", Loans.gel_days()) % Loans.gel_days(), 7, Color("c0cbdc")))
		var gel := Money.button(tr("Buy Fake Skin: %s"), [Loans.gel_price()], _buy_gel)
		gel.disabled = not Loans.can_buy_gel(_save)
		_box.add_child(gel)
	var elsewhere := Loans.shark_total(_save) - owed
	if elsewhere > 0:
		var other := Money.text(tr("Other regions' sharks are owed %s."), [elsewhere], 7, Color("8b9bb4"))
		other.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_box.add_child(other)
	# Deals (issue #680): he takes over another shark's debt, for less.
	var deals := Loans.deals_offered(_save, _region)
	if not deals.is_empty():
		var off := roundi((1.0 - float(Loans.config().get("sharks", {}).get("deal", {}).get("discount", 0.8))) * 100.0)
		_box.add_child(_label(tr("\"Owe one of the others? I'll square it with him. He takes %d%% less from me, and you owe me instead, %d days from today.\"") % [off, int(Loans.config().get("sharks", {}).get("days", 30))], 7, Color("eef6fa")))
		for other in deals:
			var b := Money.button(tr("Take over %s's debt: you owe %s") % [Loans.region_name(str(other)), "%s"], [Loans.deal_price(_save, str(other))], _deal.bind(str(other)), 7)
			_box.add_child(b)


## Where a controller starts: paying him back, or the way out. Never on
## signing in blood (the controls proposal, 2026-12-22).
func pad_first() -> Control:
	return _repay if _repay != null else _leave


func _borrow(amount: int) -> void:
	if Loans.borrow_shark(_save, _region, amount):
		get_node("/root/SaveManager").save_local()
		Sound.play("coins")
		_build()


func _deal(other: String) -> void:
	if Loans.make_deal(_save, _region, other) > 0:
		get_node("/root/SaveManager").save_local()
		Sound.play("coins")
		_build()


func _pay() -> void:
	var was_threatened := Loans.threatened(_save)
	if Loans.pay_shark(_save, _region) > 0:
		_called_off = was_threatened and not Loans.threatened(_save)
		get_node("/root/SaveManager").save_local()
		Sound.play("coin")
		_build()


func _buy_time() -> void:
	if Loans.buy_time(_save, _region) > 0:
		get_node("/root/SaveManager").save_local()
		Sound.play("coin")
		_build()


func _buy_gel() -> void:
	if Loans.buy_gel(_save):
		get_node("/root/SaveManager").save_local()
		Sound.play("coin")
		_build()


func _label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l
