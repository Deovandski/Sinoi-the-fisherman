class_name SinoiStatus
extends PanelContainer
## Sinoi's status (issues #305, #476, #640): his face, then his chips to the
## right (the inn's buff, his Steen, what he stored with Forway), wrapping
## under him. It shows only while one of them is bad news (Deovandski,
## 2026-12-10: "If a status is bad Sinoi appears on the top left and the
## chips appears to the right of him"), and then its frame flashes red and
## orange (#670), starting on the worst chip's colour, on every screen it's on (Deovandski, 2026-12-12:
## "Sinoi status should appear on the fight screen as well, but flashing upper
## left. Have it flash on all screens as well to call out attention"). With
## Reduce flashing and motion on (#610), the frame stays lit instead.
## What he owes isn't here: the sharks' and Forway's cards show it.
##
##   var status := SinoiStatus.new()
##   add_child(status)
##   status.refresh(SaveManager.data, 120.0)   # widest it may be; hides itself when all is well

const BG := Color(0.05, 0.1, 0.16, 0.94)   # the map pop-up's dark blue, as DangerBar.BG
const CALM := Color("9fc3d6")   # the frame between flashes
const FLASH_TIME := 0.5          # seconds lit, then as long dim

var tone := ""   # the worst chip's tone while it shows: "orange" or "red"
## A column of cards instead of a row (#808; Deovandski: "have Sinoi
## warnings all be the same size and stacked vertically on the top left right
## below the header", then "have the battery match the size of the other
## warnings"): each chip the width of his battery card (Battery.chip_size(1);
## since the battery stood up, #836, the card is taller than a chip),
## one under the other, with no face (the battery card
## above has it); the bad ones flash red and orange themselves. The world map.
var column := false
## The map (#836): a tap on a card (or A on it) opens Sinoi's panel at that
## card instead of its Explain: on_open.call(id).
var on_open := Callable()
var _chips: Array = []   # the column's cards, with the tone each started on
var _style := StyleBoxFlat.new()
var _time := 0.0
var _lit := true


func _init() -> void:
	_style.bg_color = BG
	_style.border_color = CALM
	_style.set_border_width_all(1)
	_style.set_content_margin_all(2)
	add_theme_stylebox_override("panel", _style)
	visible = false
	set_process(false)


## Builds the row again from the save. `room` is the widest it may grow.
func refresh(save: Dictionary, room: float) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var row := NoticeChips.new(null if column else HudIcons.icon("face"))
	tone = fill(row, save, on_open if column else Callable())
	if tone == "":
		row.free()
		visible = false
		set_process(false)
		return
	_chips = []
	if column:
		_style.bg_color = Color(0, 0, 0, 0)
		_style.set_border_width_all(0)
		_style.set_content_margin_all(0)
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 2)
		for c in row.get_children():
			if c is NoticeChips.Chip:
				row.remove_child(c)
				(c as NoticeChips.Chip).as_card(1, Battery.chip_size(1))
				c.set_meta("pad_focus", true)   # A on it opens Sinoi's panel (#836)
				col.add_child(c)
				_chips.append([c, str(c.tone)])
		row.free()
		add_child(col)
		visible = true
		_time = 0.0
		_set_lit(true)
		set_process(not AccessSettings.calm)
		reset_size()
		return
	var want := 0.0
	for c in row.get_children():
		want += (c as Control).get_combined_minimum_size().x + 1.0
	row.custom_minimum_size.x = minf(want, room - 6.0)
	add_child(row)
	visible = true
	_time = 0.0
	_set_lit(true)
	set_process(not AccessSettings.calm)
	reset_size()


## The cards in the column, top to bottom (the map's Sinoi tab, #836).
func cards() -> Array:
	var out := []
	for c in _chips:
		if is_instance_valid(c[0]):
			out.append(c[0])
	return out


## The chips, into `row`. Returns the worst tone among the bad ones
## ("red" over "orange"), or "" when all is well. With `on_open`, a tap on a
## chip calls it with the chip's id ("buff", "steen", "awake", "bank").
static func fill(row: NoticeChips, save: Dictionary, on_open := Callable()) -> String:
	var worst := ""
	for item in items(save):
		worst = _worse(worst, str(item.get("bad", "")))
		var c := row.chip(item.icon, item.look, item.explain, on_open.bind(str(item.id)) if on_open.is_valid() else Callable())
		c.pips = int(item.get("pips", 0))
		c.fx = item.get("fx", [])
		c.set_meta("status_id", str(item.id))
	return worst


## What the chips show, in order: {id, icon, look, explain, bad (the tone it
## counts as), pips and fx (the buff's card)}. Sinoi's panel (#836) reads it
## too, so the two never say different things.
static func items(save: Dictionary) -> Array:
	var out := []
	var buff := Inn.buff_name(save)
	if buff != "":
		var b := Inn.buff(save)
		var about := Inn.describe_buff(b)
		var text := TranslationServer.translate("%s: %s, until he sleeps again.") % [TranslationServer.translate(buff), about] if about != "" \
			else TranslationServer.translate("%s, until he sleeps again.") % TranslationServer.translate(buff)
		var fx := []
		if int(b.get("xp", 0)) > 0:
			fx.append(HudIcons.icon("fx_xp"))
		if int(b.get("sense", 0)) > 0:
			fx.append(HudIcons.icon("fx_sense"))
		if float(b.get("market", 0.0)) > 0.0:
			fx.append(HudIcons.icon("fx_market"))
		var tiers: Array = Inn.config().get("tiers", [])
		var pips := 0
		for i in tiers.size():
			if str(tiers[i].get("id", "")) == str(save.get("play", {}).get("buff", "")):
				pips = clampi(i, 1, 3)
		out.append({"id": "buff", "icon": HudIcons.icon("buff"), "look": {"tone": "gold"}, "explain": {"title": TranslationServer.translate(buff), "text": text}, "pips": pips, "fx": fx})
	# His Steen (issue #435): the days he has left, or how many he's gone
	# without, orange then red as it gets worse.
	var sticks := Steen.sticks(save)
	var gone := Steen.without(save)
	var steen_tone := ""
	if Steen.stage_id(save) == "withdrawn":
		steen_tone = "red"
	elif gone > 0 or sticks == 0:
		steen_tone = "orange"
	var steen_text: String = ("%dd" % sticks) if gone == 0 else ("-%dd" % gone)
	out.append({"id": "steen", "icon": HudIcons.icon("steen"), "look": {"text": steen_text, "tone": steen_tone}, "explain": Explainers.steen(save), "bad": steen_tone})
	# How long he's been up (issue #814): from a day and a half, orange, then
	# red when he's close to collapsing; the number is the days awake.
	var sleepy := Awake.stage(save)
	# Itanema at home (issue #839): sad, or her keep owed.
	var her := ItanemaCare.mood(save)
	if str(her.get("tone", "")) != "" or ItanemaCare.owed(save) > 0:
		var her_tone := str(her.get("tone", "")) if str(her.get("tone", "")) != "" else "orange"
		out.append({"id": "itanema", "icon": HudIcons.icon("heart"), "look": {"text": "%d" % ItanemaCare.happy(save), "tone": her_tone},
			"explain": {"title": TranslationServer.translate(str(her.get("name", ""))), "text": ItanemaCare.about(save)}, "bad": her_tone})
	if str(sleepy.get("tone", "")) != "":
		out.append({"id": "awake", "icon": HudIcons.icon("zzz"), "look": {"text": "%dd" % floori(Awake.days(save)), "tone": str(sleepy.tone)}, "explain": Explainers.awake(save), "bad": str(sleepy.tone)})
	# What he stored with Forway (issue #270): green, and gold when there's
	# something to collect at an embassy.
	var banked := Bank.stored(save)
	var to_collect := Bank.repaid(save)
	for o in Bank.state(save).out:
		if int(o.ready) <= int(save.play.get("day", 1)):
			to_collect += int(o.amount)
	if banked > 0 or to_collect > 0:
		var text := TranslationServer.translate("It grows %s a month, and bandits can't take it.") % Bank.rate_text()
		if to_collect > 0:
			text += " " + TranslationServer.translate("Something is ready to collect at a Forway embassy.")
		var short := str(banked) if banked < 1000 else "%dk" % (banked / 1000)
		out.append({"id": "bank", "icon": HudIcons.icon("embassy"), "look": {"text": short, "tone": "gold" if to_collect > 0 else "green"},
			"explain": {"title": TranslationServer.translate("Stored with Forway"), "money": [TranslationServer.translate("Stored with Forway: %s"), [banked]], "text": text}})
	return out


static func _worse(a: String, b: String) -> String:
	if a == "red" or b == "red":
		return "red"
	if a == "orange" or b == "orange":
		return "orange"
	return ""


## The flash. It only runs while it shows and isn't calm, and only writes to
## the frame when it changes (the Performance rules: nothing ticks for a
## hidden screen).
func _process(delta: float) -> void:
	if is_visible_in_tree():
		step(delta)


## Moves the flash on by `delta` seconds.
func step(delta: float) -> void:
	_time += delta
	var lit := fmod(_time, FLASH_TIME * 2.0) < FLASH_TIME
	if lit != _lit:
		_set_lit(lit)


## The frame flips between the worst chip's colour and the other warning
## colour (#670; Deovandski: "Sinoi warnings should flip between a red and
## orange border instead of yes/no border"): red and orange, always lit, always
## 2 px. Calm (Reduce flashing) keeps the worst colour.
func _set_lit(lit: bool) -> void:
	_lit = lit
	if column:
		# Each bad card flips between red and orange; the others stay.
		for pair in _chips:
			var c: NoticeChips.Chip = pair[0]
			var first: String = pair[1]
			if first == "red" or first == "orange":
				c.tone = first if lit else ("orange" if first == "red" else "red")
				c.queue_redraw()
		return
	var worst: Color = NoticeChips.TONES.get(tone, CALM) if tone != "" else CALM
	var other: Color = NoticeChips.TONES.orange if tone == "red" else NoticeChips.TONES.red
	_style.border_color = worst if lit else other
	_style.set_border_width_all(2)
	_style.set_content_margin_all(1)
	queue_redraw()
