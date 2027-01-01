class_name EmbassyDesk
extends Control
## One desk of a Forway embassy (issue #84; white paper chapter 9, "Inside a
## town"). Every named city and kingdom has an embassy (World Lore: embassies
## bank, lend, post quests). There's no menu: he walks into the embassy's own
## view (CityView), each service is a pin on its spot there (CityPoints), and
## the pin opens this panel with that service alone (Deovandski, 2026-12-25:
## "actually going inside the embassy and having the different options appear
## on the embassy"):
## - Loan: one at a time, 3% a day; while it's owed, 70% of every sale and
##   bounty goes to Forway. Pay it back any time.
## - Store: balls stored with Forway grow a little each day, and bandits
##   can't take them; taking them out takes two days (issue #270).
## - Bounties: today's Hash bounties; hand in a matching Hash fish.
## - Junk: Forway pays for junk brought in (issue #349).
## - Escort: a Forway guard for the next trip (issue #968).
##
##   var desk := EmbassyDesk.open(self, EmbassyDesk.STORE)
##   desk.closed.connect(func(): …)
##
## A town without a picture of its embassy has no floors to walk: with no
## `kind`, the panel is the guard at its door, who points to each desk. He also
## says so when it's closed (Forrday).

signal closed

const LOAN := "loan"
const STORE := "store"
const BOUNTIES := "bounties"
const JUNK := "junk"
const ESCORT := "escort"   # a Forway escort for the road (issue #968)
const SERVICES := [BOUNTIES, JUNK, LOAN, STORE, ESCORT]   # from the first floor up
const CAREFUL := [LOAN, STORE]   # A never signs a loan or puts his balls away by itself

var kind := ""
var _save: Dictionary
var _place := ""
var _bag: Backpack
var _box: VBoxContainer   # the service's own rows while it fills
var _frame: ShopFrame
var _head: Control        # the service's name: where a controller starts at a careful desk
var _explain: Explain


static func open(from: Node, which := "") -> EmbassyDesk:
	var desk := EmbassyDesk.new()
	desk.kind = which
	var host: Node = from.get_tree().current_scene if from.get_tree().current_scene != null else from.get_tree().root
	host.add_child(desk)
	return desk


func _ready() -> void:
	add_to_group("closes_on_back")   # back closes it (BackNav, issue #108)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = UiTheme.build()
	_save = get_node("/root/SaveManager").data
	_place = str(_save.get("location", Travel.start()))
	_bag = Bags.backpack(_save.play)
	_frame = ShopFrame.new(tr("Forway embassy"), tr("< Back"), close, Color("8fd3ff"), Color("1a2130"))
	add_child(_frame)
	# A Forway guard at a black desk, writing with a blue feather and now and
	# then looking up at Sinoi (issue #118), at twice the size.
	_frame.picture(SheetArt.new("res://assets/placeholder/characters/forway_guard", "idle"))
	# A broken blood contract is told on its quest now (#723), not here.
	if not Bank.take_broken(_save).is_empty():
		get_node("/root/SaveManager").save_local()
	move_to_front()
	_build()


func close() -> void:
	closed.emit()
	queue_free()


## The guard's line and the service (or, on Forrday, the closed sign; with the
## badge flagged, only the loan).
func _build() -> void:
	_frame.clear_side()
	var rows := _frame.rows()
	_head = null
	# Forrday, the rest day: embassies are closed to the public (World Lore;
	# issue #144).
	var today := int(_save.play.get("day", 1))
	if VrakiDate.is_rest_day(today):
		_frame.say(tr("Closed: it's Forrday, the rest day. The embassy opens again tomorrow: %s") % VrakiDate.text(today + 1), Color("feae34"))
		return
	var flagged := ForwayDebt.in_default(_save)
	_frame.say(tr("Your badge is flagged.") if flagged else tr("What can Forway do for you?"), Color("e43b44") if flagged else Color("d7e6ec"))
	if kind == "":
		for service in open_desks(_save):
			var waits := mark(_save, _place, service)
			var b := UiParts.button(title(service) + (" (%s)" % waits.text if not waits.is_empty() else ""), func(): _walk_to(service))
			b.icon = icon(service)
			b.set_meta("desk", service)
			Explain.attach(b, title(service), about(service), icon(service))
			rows.add_child(b)
		return
	_head = ShopFrame.heading(icon(kind), title(kind))
	_head.gui_input.connect(_on_head)
	_explain = Explain.attach(_head, title(kind), about(kind), icon(kind))
	rows.add_child(_head)
	var into := VBoxContainer.new()
	into.add_theme_constant_override("separation", 3)
	rows.add_child(into)
	fill(kind, into)


## A tap on the desk's name says what it's for, as a hold does: A does something
## where a controller starts.
func _on_head(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed and not _explain._fired and event.position.distance_to(_explain._at) <= Explain.SLOP:
		_explain.fire()


## From the guard at the door to a desk, and back to him.
func _walk_to(service: String) -> void:
	EmbassyDesk.open(self, service).closed.connect(_build)


## The desks that serve him: once Forway called his debt in (issue #327), only
## the loan's, which takes payments.
static func open_desks(save: Dictionary) -> Array:
	return [LOAN] if ForwayDebt.in_default(save) else SERVICES


## Where a controller starts: on paying back, on the first thing to do, or, at
## a desk where A could sign something, on the desk's name.
func pad_first() -> Control:
	var buttons := _frame.rows_shown().filter(func(b): return not b.disabled)
	for b in buttons:
		if b.has_meta("pad_start"):
			return b
	if not buttons.is_empty() and not CAREFUL.has(kind):
		return buttons[0]
	return _head


## What waits at a desk, shown on its pin: {"text", "color"}, or {} for nothing.
static func mark(save: Dictionary, place: String, service: String) -> Dictionary:
	match service:
		LOAN:
			var state := ForwayDebt.state(save)
			if ForwayDebt.in_default(save) or state == ForwayDebt.WARNED:
				return {"text": "!", "color": Color("e43b44")}
			if Loans.forway_owed(save) > 0:
				return {"text": "!", "color": Color("ffd166")}
		STORE:
			if Bank.ready_at(save, place) > 0 or Bank.repaid(save) > 0:
				return {"text": "!", "color": Color("63c74d")}
		BOUNTIES:
			var bag := Bags.backpack(save.play)
			var ready := 0
			for bounty in Loans.bounties(save, place):
				if not bool(bounty.done) and _has(bag, str(bounty.fish)):
					ready += 1
			if ready > 0:
				return {"text": str(ready), "color": Color("63c74d")}
		JUNK:
			var n := mini(Junk.pieces(Bags.backpack(save.play)).size(), Junk.cleanup_left(save, place))
			if n > 0:
				return {"text": str(n), "color": Color("63c74d")}
	return {}


static func icon(service: String) -> Texture2D:
	return HudIcons.icon("pennant" if service == ESCORT else "embassy_" + service)


## What a desk does, as its pin's title.
static func title(service: String) -> String:
	match service:
		LOAN:
			return TranslationServer.translate("Forway loan")
		STORE:
			return TranslationServer.translate("Store balls with Forway")
		BOUNTIES:
			return TranslationServer.translate("Today's Hash bounties")
		ESCORT:
			return TranslationServer.translate("A Forway escort")
	return TranslationServer.translate("Clean up the waters")


## What a desk is for: its pin's line, and when held.
static func about(service: String) -> String:
	match service:
		LOAN:
			return TranslationServer.translate("Borrow balls from Forway, or pay back what you owe.")
		STORE:
			return TranslationServer.translate("Keep balls safe with Forway, where bandits can't take them.")
		BOUNTIES:
			return TranslationServer.translate("Forway pays for the Hash fish on today's list.")
		ESCORT:
			return TranslationServer.translate("A Forway guard goes with you on your next trip and waves off the bandits.")
	return TranslationServer.translate("Forway pays for junk you bring in from the water.")


## Fills `into` with a service: its rule in a line or
## two, where it stands, and its buttons.
func fill(service: String, into: VBoxContainer) -> void:
	_box = into
	match service:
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
	_box.add_child(_label(tr("A Forway guard goes with you on your next trip, wherever you go. The Blue Wozens, the Aldemeri bandits and smugglers see the badge, and nearly always let you pass."), 7, Color("c0cbdc")))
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
			_build()))
	else:
		_box.add_child(UiParts.button(tr("Book an escort"), func():
			ForwayEscort.book(_save, true)
			get_node("/root/SaveManager").save_local()
			Sound.play("ui_tap")
			_build()))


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
		elif _has(_bag, str(bounty.fish)):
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
	_build()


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
	_build()


## Storing balls with Forway, and the stranger's blood contracts (issue #270).
func _banking() -> void:
	_box.add_child(_label(tr_n("What you store grows %s a month, and bandits can't take it. Taking it out here takes %d day while a Winga flies to Forway and back.", "What you store grows %s a month, and bandits can't take it. Taking it out here takes %d days while a Winga flies to Forway and back.", Bank.wait_days(_place, _save)) % [Bank.rate_text(), Bank.wait_days(_place, _save)], 7, Color("c0cbdc")))
	if Bank.flies(_place):
		_box.add_child(_label(Winga.storm_text(), 7, Color("8b9bb4")))
	if Winga.wait(_save, _place, "Forway") > 0:
		_box.add_child(_label(Winga.late_text(), 7, Color("ffd166")))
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
		if not Bank.can_ask(_save, _place):
			for b in row.get_children():
				(b as Button).disabled = true
			_box.add_child(_label(Winga.no_pearl_text(), 7, Color("e43b44")))
		elif Bank.flies(_place):
			var post := Money.text(tr("The letter to Forway costs %s."), [Winga.price()], 7, Color("c0cbdc"))
			post.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			_box.add_child(post)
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
	if pearls <= 0:
		return
	var pay := Money.button(tr("Pay it all: %s"), [owed], _pay.bind(-1)) if pearls >= owed else Money.button(tr("Pay what you have: %s"), [pearls], _pay.bind(-1))
	pay.set_meta("pad_start", true)   # paying back is the safe choice
	_box.add_child(pay)


static func _has(bag: Backpack, fish: String) -> bool:
	for piece in bag.fish():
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
