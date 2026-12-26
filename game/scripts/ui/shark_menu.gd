class_name SharkMenu
extends WheelMenu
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
## He's in the middle of his wheel (WheelMenu), with what he says on the sign,
## and his business around him: the loan, the Fake Skin and the deals for
## another shark's debt, the last two faded while there's nothing in them. In
## the loan's dialog a controller starts on paying him back, else on the X,
## never on signing in blood.
##
##   SharkMenu.open(self, "Sanbi").closed.connect(func(): ...)

const LOAN := "loan"
const GEL := "gel"
const DEALS := "deals"

var _region := ""
var _called_off := false   # every shark just paid: the threat is over (issue #274)


static func open(from: Node, at: String, pin := Callable()) -> SharkMenu:
	var menu := SharkMenu.new()
	menu.place = at
	menu._region = Market.region(at)
	menu.sign_lines = 5
	return put(menu, from, pin) as SharkMenu


func _ready() -> void:
	super._ready()
	if Loans.threatened(_save):   # they've threatened Itanema: her music (issue #434)
		Sound.music("trouble")


func leave() -> void:
	Sound.music_for("world")   # the map's again
	super.leave()


func title() -> String:
	return tr("Loan shark")


func options() -> Array:
	var gel_off := ""
	if Loans.threatened(_save):
		gel_off = tr("A new face won't help any more.")
	elif Loans.shark_total(_save) <= 0:
		gel_off = tr("Only of use while he owes a loan shark.")
	var deals := Loans.deals_offered(_save, _region).size()
	return [
		{"id": LOAN, "icon": HudIcons.icon("shark"), "name": tr("Loan"), "about": func() -> Dictionary: return Explainers.place("shark")},
		# Fake Skin (the World Lore's nari gel, issue #268): only worth it while
		# he owes a shark somewhere (and no use once they've threatened Itanema).
		{"id": GEL, "icon": HudIcons.icon("rakuja_gel"), "name": tr("Fake Skin"), "off": gel_off, "about": func() -> Dictionary: return {"title": tr("Fake Skin (nari gel)"), "text": _gel_text()}},
		# Deals (issue #680): he takes over another shark's debt, for less.
		{"id": DEALS, "icon": HudIcons.icon("barter"), "name": tr("Deals"), "count": str(deals) if deals > 0 else "", "off": "" if deals > 0 else tr("No other shark's debt to take over."), "about": func() -> Dictionary: return {"title": tr("Deals"), "text": _deal_text()}},
	]


## Him, flipping a pearl: each region has its own (issue #273).
func middle(id: String) -> Control:
	return SheetArt.new(Loans.shark_sprite(_region), "idle", 1.0) if id == "" else null


## What he says.
func words(_id: String) -> Array:
	var owed := Loans.shark_owed(_save, _region)
	var out := []
	if _called_off:
		out.append(UiParts.paragraph(tr("Paid in full. \"A pleasure doing business. Give your girl our best.\" The threat is over."), 8, Color("63c74d")))
	elif Loans.threatened(_save):
		# They threaten Itanema (issue #274): every shark loan is due.
		var left := Loans.threat_days_left(_save)
		out.append(UiParts.paragraph(tr("\"Sweet girl you have. Sleeps like a stone. Pay us everything by %s, or next time we take her.\"") % VrakiDate.text(Loans.threat_due(_save)), 8, Color("ff6b6b")))
		out.append(UiParts.paragraph(tr_n("%d day left.", "%d days left.", left) % left if left > 0 else tr("Today is the last day."), 7, Color("c0cbdc")))
	# Organized (issue #680): one debt, and every shark collects it.
	if Loans.united(_save):
		out.append(UiParts.paragraph(tr("\"We talked, the lot of us. It's one debt now, and every one of us collects it. No more deals, no more loans.\""), 8, Color("ff6b6b")))
	elif owed <= 0 and not Loans.threatened(_save) and not _called_off:
		out.append(UiParts.paragraph(tr("\"Need pearls? No questions, no shares. Sign in blood and they're yours.\""), 8, Color("eef6fa")))
	elif owed > 0 and not Loans.threatened(_save):
		out.append(Money.text(tr("You owe him %s"), [owed], 8, Color("ffd166"), false))
	return out


func careful(_id: String) -> bool:
	return true


func _lends() -> bool:
	return not Loans.threatened(_save) and not Loans.united(_save)


func fill(id: String, body: VBoxContainer) -> void:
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
	body.add_child(UiParts.paragraph(_gel_text(), 7, Color("c0cbdc")))
	var gel := Money.button(tr("Buy Fake Skin: %s"), [Loans.gel_price()], _buy_gel)
	gel.disabled = not Loans.can_buy_gel(_save)
	body.add_child(gel)


func _deals(body: VBoxContainer) -> void:
	body.add_child(UiParts.paragraph(_deal_text(), 7, Color("eef6fa")))
	for other in Loans.deals_offered(_save, _region):
		body.add_child(Money.button(tr("Take over %s's debt: you owe %s") % [Loans.region_name(str(other)), "%s"], [Loans.deal_price(_save, str(other))], _deal.bind(str(other)), 7))


func _gel_text() -> String:
	return tr_n("A nari gel that gives Sinoi someone else's face for %d night: the days late stop counting. Every gel makes the sharks angrier, and when the danger is high they find him anyway.", "A nari gel that gives Sinoi someone else's face for %d nights: the days late stop counting. Every gel makes the sharks angrier, and when the danger is high they find him anyway.", Loans.gel_days()) % Loans.gel_days()


func _deal_text() -> String:
	var less := roundi((1.0 - float(Loans.config().get("sharks", {}).get("deal", {}).get("discount", 0.8))) * 100.0)
	return tr("\"Owe one of the others? I'll square it with him. He takes %d%% less from me, and you owe me instead, %d days from today.\"") % [less, int(Loans.config().get("sharks", {}).get("days", 30))]


func _borrow(amount: int) -> void:
	if Loans.borrow_shark(_save, _region, amount):
		Sound.play("coins")
		deal("")


func _deal(other: String) -> void:
	if Loans.make_deal(_save, _region, other) > 0:
		Sound.play("coins")
		deal("")


func _pay() -> void:
	var was_threatened := Loans.threatened(_save)
	if Loans.pay_shark(_save, _region) > 0:
		_called_off = was_threatened and not Loans.threatened(_save)
		Sound.play("coin")
		deal("")


func _buy_time() -> void:
	if Loans.buy_time(_save, _region) > 0:
		Sound.play("coin")
		deal("")


func _buy_gel() -> void:
	if Loans.buy_gel(_save):
		Sound.play("coin")
		deal("")
