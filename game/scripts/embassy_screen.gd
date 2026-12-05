extends Control
## The Forway embassy at Sinoi's place (issue #84). Every named city and
## kingdom has one (World Lore: embassies bank, lend, post quests). Two
## things here:
## - A Forway loan: one at a time, 3% a day; while it's owed, 70% of every
##   sale and bounty goes to Forway. Pay it back here any time.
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
	var title := Label.new()
	title.text = tr("Forway embassy")
	title.add_theme_font_size_override("font_size", 9)
	title.add_theme_color_override("font_color", Color("8fd3ff"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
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
	_box.add_child(_label(tr("%s embassy. Forway lends, and pays bounties on Hash fish to keep the waters safe for fishers and hunters.") % tr(str(Travel.place(_place).get("name", _place))), 7, Color("c0cbdc")))
	# Forrday, the rest day: embassies are closed to the public (World Lore;
	# issue #144).
	var today := int(_save.play.get("day", 1))
	if VrakiDate.is_rest_day(today):
		_box.add_child(_label(tr("Closed: it's Forrday, the rest day. The embassy opens again tomorrow: %s") % VrakiDate.text(today + 1), 8, Color("feae34")))
		return

	# The loan.
	_box.add_child(_label(tr("Forway loan"), 9, Color("8fd3ff")))
	var rate := roundi(Loans.forway_rate(_save) * 100.0)
	var share := roundi(Loans.garnish_share() * 100.0)   # data/loans.json
	var owed := Loans.forway_owed(_save)
	if owed > 0:
		var debt := Money.text(tr("You owe Forway %s"), [owed], 8, Color("ffd166"))
		debt.alignment = BoxContainer.ALIGNMENT_BEGIN
		_box.add_child(debt)
		_box.add_child(_label(tr("It grows %d%% a day. %d%% of everything you sell or hand in goes to Forway until it's paid.") % [rate, share], 7, Color("c0cbdc")))
		var pearls := int(_save.get("pearls", 0))
		if pearls >= owed:
			_box.add_child(Money.button(tr("Pay it all: %s"), [owed], _pay.bind(-1)))
		elif pearls > 0:
			_box.add_child(Money.button(tr("Pay what you have: %s"), [pearls], _pay.bind(-1)))
	else:
		_box.add_child(_label(tr("One loan at a time, %d%% a day, signed in blood like every contract. Until it's paid, %d%% of everything you sell or hand in goes to Forway.") % [rate, share], 7, Color("c0cbdc")))
		# While the sharks threaten Itanema, Forway lends what he's short of
		# paying them (Deovandski, issues #152, #274).
		if Loans.can_borrow_to_pay(_save):
			_box.add_child(_label(tr("The guard has heard about the loan sharks' threat. Forway can lend you what you're short of paying them."), 7, Color("e43b44")))
			_box.add_child(Money.button(tr("Borrow what you're short: %s"), [Loans.threat_short(_save)], _borrow_to_pay))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 3)
		for amount in Loans.forway_amounts():
			var b := Money.button(tr("Borrow %s"), [amount], _borrow.bind(amount), 7)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(b)
		_box.add_child(row)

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
		reward.alignment = BoxContainer.ALIGNMENT_BEGIN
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
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 7)
	l.add_theme_color_override("font_color", color)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l


func _label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l
