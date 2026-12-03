class_name DangerBar
extends Control
## The loan sharks' danger bar (issue #85): a thin upright meter on the left
## of the screen, shown while Sinoi owes a loan shark. It fills from the
## bottom as the danger grows (the late debt, the days late, the Nari Gel
## evasion), green, then amber (medium), then red (high). Tapping it opens a
## short note: the level, tonight's chance, and how long a gel still hides him.
##
##   var bar := DangerBar.new()
##   add_child(bar)
##   bar.refresh(SaveManager.data)      # after anything that changes the loans
##
## It hides itself when there's no shark loan. While the sharks hold Itanema
## (issue #152) it's a red countdown instead: it empties as the days to pay
## run out, and its note says what he owes and by when.

const W := 6.0
const COLORS := {"": Color("63c74d"), "low": Color("63c74d"), "medium": Color("feae34"), "high": Color("e43b44"), "taken": Color("e43b44")}

var _fill := 0.0
var _level := ""
var _note: PanelContainer
var _text: Label


func _init() -> void:
	set_anchors_preset(Control.PRESET_LEFT_WIDE)
	offset_left = 1
	offset_right = 1 + W
	offset_top = 20
	offset_bottom = -150
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_note = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.04, 0.06, 0.95)
	style.border_color = Color("e43b44")
	style.set_border_width_all(1)
	style.set_content_margin_all(3)
	_note.add_theme_stylebox_override("panel", style)
	_note.position = Vector2(W + 3, 0)
	_note.visible = false
	_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_text = Label.new()
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(110, 0)
	_text.add_theme_font_size_override("font_size", 7)
	_text.add_theme_color_override("font_color", Color("eef6fa"))
	_note.add_child(_text)
	add_child(_note)


func refresh(save: Dictionary) -> void:
	visible = Loans.shark_total(save) > 0
	var lines: Array[String] = []
	if Loans.itanema_taken(save):
		# The countdown (issue #152): full when they take her, empty on the last day.
		var left := Loans.ransom_days_left(save)
		_level = "taken"
		_fill = clampf(float(left + 1) / float(Loans.ransom_days() + 1), 0.05, 1.0)
		lines.append(tr("The loan sharks hold Itanema."))
		lines.append(tr("Pay them everything you owe by %s, or you'll never see her again.") % VrakiDate.text(Loans.ransom_due(save)))
		lines.append(tr_n("%d day left.", "%d days left.", left) % left if left > 0 else tr("Today is the last day."))
		_text.text = "\n".join(lines)
		queue_redraw()
		return
	_level = Loans.danger(save)
	_fill = Loans.danger_fill(save)
	lines.append(tr("Loan sharks: danger %s.") % level_name(_level))
	if _level == "":
		var left := 999
		for region in Loans.loans(save).sharks:
			left = mini(left, Loans.days_left(save, str(region)))
		lines.append(tr_n("Nothing yet: the first loan is due in %d day.", "Nothing yet: the first loan is due in %d days.", left) % left)
	else:
		lines.append(tr("Tonight's chance they go for Itanema: %d%%.") % roundi(Loans.roll_chance(save) * 100.0))
	if Loans.hidden(save):
		var days := int(Loans.loans(save).hidden_until) - int(save.play.get("day", 1)) + 1
		lines.append(tr_n("Nari Gel hides him %d more night.", "Nari Gel hides him %d more nights.", days) % days)
	_text.text = "\n".join(lines)
	queue_redraw()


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


func _process(_delta: float) -> void:
	if _level == "taken" and visible:
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if (event is InputEventScreenTouch or event is InputEventMouseButton) and event.pressed:
		_note.visible = not _note.visible
		accept_event()


func _draw() -> void:
	var h := size.y
	draw_rect(Rect2(0, 0, W, h), Color("1a0a10"))
	if _level == "taken":
		var th := (h - 2) * _fill
		var pulse := 0.75 + 0.25 * sin(Time.get_ticks_msec() / 250.0)
		draw_rect(Rect2(1, h - 1 - th, W - 2, th), Color(0.9, 0.23, 0.27, pulse))
		draw_rect(Rect2(0, 0, W, h), Color("181425"), false, 1.0)
		return
	# Faint zones, so the empty bar already says where medium and high start.
	var high := 0.5   # Loans.danger_fill is full at twice the high mark
	var medium := high * float(Loans.config().get("danger", {}).get("medium", 8)) / float(Loans.config().get("danger", {}).get("high", 20))
	draw_rect(Rect2(1, h * (1.0 - medium), W - 2, h * medium - 1), Color(0.39, 0.78, 0.3, 0.18))
	draw_rect(Rect2(1, h * (1.0 - high), W - 2, h * (high - medium)), Color(1.0, 0.68, 0.2, 0.18))
	draw_rect(Rect2(1, 1, W - 2, h * (1.0 - high) - 1), Color(0.9, 0.23, 0.27, 0.18))
	if _fill > 0.0:
		var fh := (h - 2) * _fill
		draw_rect(Rect2(1, h - 1 - fh, W - 2, fh), COLORS.get(_level, COLORS[""]))
	draw_rect(Rect2(0, 0, W, h), Color("181425"), false, 1.0)
	for mark in [medium, high]:
		draw_line(Vector2(0, h * (1.0 - mark)), Vector2(W, h * (1.0 - mark)), Color("181425"), 1.0)
