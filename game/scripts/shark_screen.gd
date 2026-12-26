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
## He's the picture, with what he says under him, and his business is on tabs
## (ShopFrame, white paper chapter 16): the loan, the Fake Skin and the deals
## for another shark's debt, each only while there is one. A controller starts
## on paying him back, else on the tab, never on signing in blood.

const LOAN := "loan"
const GEL := "gel"
const DEALS := "deals"

var _save: Dictionary
var _place := ""
var _region := ""
var _frame: ShopFrame
var _danger: DangerBar
var _called_off := false   # every shark just paid: the threat is over (issue #274)


func _ready() -> void:
	theme = UiTheme.build()
	_save = get_node("/root/SaveManager").data
	_place = str(_save.get("location", Travel.start()))
	_region = Market.region(_place)
	if Loans.threatened(_save):   # they've threatened Itanema: her music (issue #434)
		Sound.music("trouble")
	_frame = ShopFrame.new(tr("Loan shark"), tr("< Map"), func(): get_tree().change_scene_to_file("res://scenes/play_map.tscn"), Color("e43b44"), Color("1c1220"))
	_frame.careful = [LOAN, GEL, DEALS]
	_frame.fill = _fill
	add_child(_frame)
	# Him, flipping a pearl, at twice the size: each region has its own (issue #273).
	_frame.picture(SheetArt.new(Loans.shark_sprite(_region), "idle"))
	_danger = DangerBar.new()
	add_child(_danger)
	_build()


## His card right below the header, under the performance counter while it's on.
func _process(_delta: float) -> void:
	var counter := TopRight.counter_size(self)
	var y := TopRight.header_bottom(get_tree(), 18.0) + (counter.y + TopRight.GAP if counter.y > 0.0 else 0.0)
	if _danger != null and not is_equal_approx(_danger.offset_top, y):
		_danger.place_at(y)


func pad_first() -> Control:
	return _frame.first()


## What he says, and the tabs.
func _build() -> void:
	_danger.refresh(_save)
	_frame.clear_side()
	var owed := Loans.shark_owed(_save, _region)
	if _called_off:
		_frame.say(tr("Paid in full. \"A pleasure doing business. Give your girl our best.\" The threat is over."), Color("63c74d"))
	elif Loans.threatened(_save):
		# They threaten Itanema (issue #274): every shark loan is due.
		var left := Loans.threat_days_left(_save)
		_frame.say(tr("\"Sweet girl you have. Sleeps like a stone. Pay us everything by %s, or next time we take her.\"") % VrakiDate.text(Loans.threat_due(_save)), Color("ff6b6b"))
		_frame.say(tr_n("%d day left.", "%d days left.", left) % left if left > 0 else tr("Today is the last day."), Color("c0cbdc"), 7)
	# Organized (issue #680): one debt, and every shark collects it.
	if Loans.united(_save):
		_frame.say(tr("\"We talked, the lot of us. It's one debt now, and every one of us collects it. No more deals, no more loans.\""), Color("ff6b6b"))
	elif owed <= 0 and not Loans.threatened(_save):
		_frame.say(tr("\"Need pearls? No questions, no shares. Sign in blood and they're yours.\""), Color("eef6fa"))
	var list := []
	if owed > 0 or _lends():
		list.append({"id": LOAN, "icon": HudIcons.icon("shark"), "text": tr("Loan"), "color": Color("ff8f5a")})
	# Fake Skin (the World Lore's nari gel, issue #268): only worth it while he
	# owes a shark somewhere (and no use once they've threatened Itanema).
	if Loans.shark_total(_save) > 0 and not Loans.threatened(_save):
		list.append({"id": GEL, "icon": HudIcons.icon("rakuja_gel"), "text": tr("Fake Skin"), "color": Color("e08fc0")})
	# Deals (issue #680): he takes over another shark's debt, for less.
	var deals := Loans.deals_offered(_save, _region).size()
	if deals > 0:
		list.append({"id": DEALS, "icon": HudIcons.icon("barter"), "text": tr("Deals"), "badge": str(deals)})
	_frame.show_tabs(list)


func _lends() -> bool:
	return not Loans.threatened(_save) and not Loans.united(_save)


func _fill(id: String, body: VBoxContainer) -> void:
	match id:
		LOAN:
			_loan(body)
		GEL:
			_gel(body)
		DEALS:
			_deals(body)


func _loan(body: VBoxContainer) -> void:
	var rate := roundi(Loans.shark_rate(_save, Loans.united_region(_save) if Loans.united(_save) else _region) * 100.0)
	var owed := Loans.shark_owed(_save, _region)
	if owed > 0:
		body.add_child(Money.text(tr("You owe him %s"), [owed], 8, Color("ffd166")))
		var left := Loans.days_left(_save, _region)
		if left >= 0:
			body.add_child(UiParts.paragraph(tr_n("Grows %d%% a day. All of it is due in %d day.", "Grows %d%% a day. All of it is due in %d days.", left) % [rate, left], 7, Color("c0cbdc")))
		else:
			body.add_child(UiParts.paragraph(tr_n("Grows %d%% a day. It's %d day late.", "Grows %d%% a day. It's %d days late.", -left) % [rate, -left], 7, Color("ff6b6b")))
		var pearls := int(_save.get("pearls", 0))
		if pearls > 0:
			var repay := Money.button(tr("Pay it all: %s"), [owed], _pay) if pearls >= owed else Money.button(tr("Pay what you have: %s"), [pearls], _pay)
			repay.set_meta("pad_start", true)
			body.add_child(repay)
		# Buy time (issue #429): a share of the debt now for a month more.
		body.add_child(ShopFrame.rule())
		var share := roundi(Loans.buy_time_share(_save, _region) * 100.0)
		body.add_child(UiParts.paragraph(tr("\"Pay %d%% now and you get another %d days. Next time it costs more.\"") % [share, Loans.buy_time_days()], 7, Color("eef6fa")))
		var buy := Money.button(tr("Buy time: %s"), [Loans.buy_time_price(_save, _region)], _buy_time)
		buy.disabled = not Loans.can_buy_time(_save, _region)
		body.add_child(buy)
	elif _lends():
		body.add_child(UiParts.paragraph(tr("One loan in this region, %d%% a day, signed in blood. Nothing is taken from your sales: pay it all back here within %d days.") % [rate, int(Loans.config().get("sharks", {}).get("days", 10))], 7, Color("c0cbdc")))
		var row := UiParts.flow_row(3, true)
		for amount in Loans.shark_amounts():
			var b := Money.button(tr("Borrow %s"), [amount], _borrow.bind(amount), 7)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(b)
		body.add_child(row)
	var elsewhere := Loans.shark_total(_save) - owed
	if elsewhere > 0:
		body.add_child(Money.text(tr("Other regions' sharks are owed %s."), [elsewhere], 7, Color("8b9bb4")))


func _gel(body: VBoxContainer) -> void:
	body.add_child(UiParts.line(tr("Fake Skin (nari gel)"), 9, Color("e08fc0")))
	body.add_child(UiParts.paragraph(tr_n("A nari gel that gives Sinoi someone else's face for %d night: the days late stop counting. Every gel makes the sharks angrier, and when the danger is high they find him anyway.", "A nari gel that gives Sinoi someone else's face for %d nights: the days late stop counting. Every gel makes the sharks angrier, and when the danger is high they find him anyway.", Loans.gel_days()) % Loans.gel_days(), 7, Color("c0cbdc")))
	var gel := Money.button(tr("Buy Fake Skin: %s"), [Loans.gel_price()], _buy_gel)
	gel.disabled = not Loans.can_buy_gel(_save)
	body.add_child(gel)


func _deals(body: VBoxContainer) -> void:
	var off := roundi((1.0 - float(Loans.config().get("sharks", {}).get("deal", {}).get("discount", 0.8))) * 100.0)
	body.add_child(UiParts.paragraph(tr("\"Owe one of the others? I'll square it with him. He takes %d%% less from me, and you owe me instead, %d days from today.\"") % [off, int(Loans.config().get("sharks", {}).get("days", 30))], 7, Color("eef6fa")))
	for other in Loans.deals_offered(_save, _region):
		body.add_child(Money.button(tr("Take over %s's debt: you owe %s") % [Loans.region_name(str(other)), "%s"], [Loans.deal_price(_save, str(other))], _deal.bind(str(other)), 7))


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
