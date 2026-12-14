class_name DangerBar
extends Control
## The loan sharks' danger bar (issue #85), shown while Sinoi owes a loan
## shark: a small dark-blue card in the top right corner (issue #216) with a
## thin horizontal meter on top and the loan shark under it, flipping his
## pearl as on his own screen. The meter's green part is always lit while
## the card shows (issue #224); it fills on from the start edge into amber
## (medium), then red (high), as the danger grows (the late debt, the days
## late, the Fake Skin evasion). Tapping the card opens the loan sharks'
## screen (SharkStatus, issue #399): the level, tonight's chance, how long a
## gel still hides him, and every shark, with Winga mail to the ones he's
## met. Holding it explains the card in plain words (issue #247).
##
##   var bar := DangerBar.new()
##   add_child(bar)
##   bar.refresh(SaveManager.data)      # after anything that changes the loans
##   bar.place_at(STAGE_TOP + 20)        # optional: where its top goes (default 19, under the top bar)
##
## It hides itself when there's no shark loan. While the sharks threaten
## Itanema (issue #274) the meter is a red countdown instead: it empties as
## the days to pay run out, and the screen says what he owes and by when.

## Smaller since #476 (Deovandski: "reduce the loan shark warning on top
## right and have the forway below it"): ForwayCard sits under it.
const W := 30.0                     # the card
const H := 41.0
const BAND := 8.0                   # the numbers along its bottom (issue #476)
const BAR := Rect2(3, 3, 24, 4)     # the meter, inside the card
const SHARK_BOX := Rect2(12, 11, 22, 37)   # where he is in his 48 x 48 frame
const BG := Color(0.05, 0.1, 0.16, 0.94)   # the map pop-up's dark blue
const EDGE := Color("ffd166")
const COLORS := {"": Color("63c74d"), "low": Color("63c74d"), "medium": Color("feae34"), "high": Color("e43b44"), "threat": Color("e43b44")}

var _fill := 0.0
var _level := ""
var _shark: Sheet
var _shark_path := ""
var _t := 0.0
var _owed := ""      # what he owes the sharks, short (650, 1k)
var _days := ""      # the most urgent loan's days left (3d), or late (-2d)
var _late := false


func _init() -> void:
	anchor_left = 1.0
	anchor_right = 1.0
	offset_right = -2
	offset_left = -2 - W
	place_at(19)
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_meta("pad_focus", true)   # a controller can focus it and press A (PadInput, #520)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false
	Explain.attach(self, func() -> Dictionary: return Explainers.danger(SaveManager.data))


func _ready() -> void:
	if _shark == null:
		_shark_path = Loans.shark_sprite("")
		_shark = Sheet.open(_shark_path)


## Puts the card's top `y` pixels down from the top of the screen.
## Puts the card's top `y` pixels down from the top of the screen, `right`
## pixels in from its right edge (#808: the loan cards side by side).
func place_at(y: float, right := 2.0) -> void:
	offset_top = y
	offset_bottom = y + H
	offset_right = -right
	offset_left = -right - W


func refresh(save: Dictionary) -> void:
	visible = Loans.shark_total(save) > 0
	# The shark Sinoi owes most (each region has its own, issue #273).
	var path := Loans.shark_sprite(Loans.biggest_shark(save))
	if visible and path != _shark_path:
		_shark_path = path
		_shark = Sheet.open(path)
		queue_redraw()
	# What he owes and the days left, on the card itself (Deovandski,
	# 2026-12-10, issue #476: "Have the forway/Loanshark display that").
	_owed = short(Loans.shark_total(save))
	var left := 999
	for region in Loans.loans(save).sharks:
		left = mini(left, Loans.days_left(save, str(region)))
	if Loans.threatened(save):
		left = Loans.threat_days_left(save)
	_days = ("%dd" % left) if left >= 0 else ("-%dd" % -left)
	_late = left <= 1 or Loans.threatened(save)
	if left == 999:
		_days = ""
	if Loans.threatened(save):
		# The countdown (issue #274): full when they threaten, empty on the last day.
		var to_pay := Loans.threat_days_left(save)
		_level = "threat"
		_fill = clampf(float(to_pay + 1) / float(Loans.threat_days() + 1), 0.05, 1.0)
	else:
		_level = Loans.danger(save)
		_fill = Loans.danger_fill(save)
	queue_redraw()


## What the danger is, in a few lines (the loan sharks' screen shows them,
## issue #399): the threat's countdown, or the level, tonight's chance and
## the nights a Fake Skin still hides him.
static func status_lines(save: Dictionary) -> Array[String]:
	var lines: Array[String] = []
	if Loans.threatened(save):
		var left := Loans.threat_days_left(save)
		lines.append(TranslationServer.translate("The loan sharks threatened Itanema."))
		lines.append(TranslationServer.translate("Pay them everything you owe by %s, or they'll take her.") % VrakiDate.text(Loans.threat_due(save)))
		lines.append(TranslationServer.translate_plural("%d day left.", "%d days left.", left) % left if left > 0 else TranslationServer.translate("Today is the last day."))
		return lines
	var level := Loans.danger(save)
	lines.append(TranslationServer.translate("Loan sharks: danger %s.") % level_name(level))
	if level == "":
		var left := 999
		for region in Loans.loans(save).sharks:
			left = mini(left, Loans.days_left(save, str(region)))
		lines.append(TranslationServer.translate_plural("Nothing yet: the first loan is due in %d day.", "Nothing yet: the first loan is due in %d days.", left) % left)
	else:
		lines.append(TranslationServer.translate("Tonight's chance they go for Itanema: %d%%.") % roundi(Loans.roll_chance(save) * 100.0))
	if Loans.hidden(save):
		var days := int(Loans.loans(save).hidden_until) - int(save.play.get("day", 1)) + 1
		lines.append(TranslationServer.translate_plural("Fake Skin hides him %d more night.", "Fake Skin hides him %d more nights.", days) % days)
	return lines


## The level's name as shown: low, medium, high (none before a loan is late).
static func level_name(level: String) -> String:
	match level:
		"low":
			return TranslationServer.translate("low")
		"medium":
			return TranslationServer.translate("medium")
		"high":
			return TranslationServer.translate("high")
	return TranslationServer.translate("none yet")


func _process(delta: float) -> void:
	if visible:
		_t += delta
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	# On letting go, so a hold (which explains the card) doesn't also open
	# the loan sharks' screen (issue #399).
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		OverlayPanel.open(SharkStatus.new(), self)
		accept_event()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BG)
	# Him, flipping his pearl, under the meter (the frame trimmed to him).
	if _shark != null:
		var at := Vector2(floorf((size.x - SHARK_BOX.size.x) / 2.0), BAR.end.y + 1) - SHARK_BOX.position
		var clip := Rect2(Vector2(1, BAR.end.y + 1), Vector2(size.x - 2, size.y - BAR.end.y - BAND - 2))
		_shark.draw_clipped(self, _shark.frame_at("idle", _t), at, clip)
	draw_numbers(self, size, _owed, _days, Color("e43b44"), Color("e43b44") if _late else Color("f77622"))
	draw_rect(Rect2(Vector2.ZERO, size), EDGE, false, 1.0)
	_draw_meter(BAR)


## The band along a card's bottom: what's owed at the start, the days at the
## end (issue #476), in the chips' 3 x 5 digits.
static func draw_numbers(canvas: CanvasItem, card: Vector2, owed: String, days: String, owed_color: Color, days_color: Color) -> void:
	var band := Rect2(1, card.y - BAND, card.x - 2, BAND - 1)
	canvas.draw_rect(band, Color(0, 0, 0, 0.55))
	var y := band.position.y + 1.0
	var rtl := canvas is Control and (canvas as Control).is_layout_rtl()
	var start := band.position.x + 1.0
	var finish := band.end.x - 1.0
	var owed_x := finish - NoticeChips.text_width(owed) if rtl else start
	var days_x := start if rtl else finish - NoticeChips.text_width(days)
	NoticeChips.draw_glyphs(canvas, owed, Vector2(owed_x, y), owed_color)
	if days != "":
		NoticeChips.draw_glyphs(canvas, days, Vector2(days_x, y), days_color)


## A short number: 1234 as 1k.
static func short(n: int) -> String:
	return str(n) if n < 1000 else "%dk" % (n / 1000)


## The meter, filling from the start edge (the right one in Arabic).
func _draw_meter(r: Rect2) -> void:
	var rtl := is_layout_rtl()
	var fill_rect := func(from: float, to: float, color: Color) -> void:
		var a := r.position.x + 1 + (r.size.x - 2) * from
		var b := r.position.x + 1 + (r.size.x - 2) * to
		if rtl:
			var w := r.position.x * 2 + r.size.x
			var na := w - b
			b = w - a
			a = na
		draw_rect(Rect2(a, r.position.y + 1, b - a, r.size.y - 2), color)
	draw_rect(r, Color("1a0a10"))
	if _level == "threat":
		var pulse := 0.75 + 0.25 * sin(Time.get_ticks_msec() / 250.0)
		fill_rect.call(0.0, _fill, Color(0.9, 0.23, 0.27, pulse))
		draw_rect(r, Color("181425"), false, 1.0)
		return
	# Faint zones, so the empty meter already says where medium and high start.
	var high := 0.5   # Loans.danger_fill is full at twice the high mark
	var medium := high * float(Loans.config().get("danger", {}).get("medium", 8)) / float(Loans.config().get("danger", {}).get("high", 20))
	fill_rect.call(0.0, medium, Color(0.39, 0.78, 0.3, 0.18))
	fill_rect.call(medium, high, Color(1.0, 0.68, 0.2, 0.18))
	fill_rect.call(high, 1.0, Color(0.9, 0.23, 0.27, 0.18))
	# Lit (Deovandski, 2026-12-04, issue #224): the green part always, while
	# the card shows; then amber and red as the danger grows into them.
	var lit := maxf(_fill, medium)
	fill_rect.call(0.0, minf(lit, medium), COLORS["low"])
	if lit > medium:
		fill_rect.call(medium, minf(lit, high), COLORS["medium"])
	if lit > high:
		fill_rect.call(high, lit, COLORS["high"])
	draw_rect(r, Color("181425"), false, 1.0)
	for mark in [medium, high]:
		var m: float = mark
		var x: float = r.position.x + 1 + (r.size.x - 2) * (1.0 - m if rtl else m)
		draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), Color("181425"), 1.0)
