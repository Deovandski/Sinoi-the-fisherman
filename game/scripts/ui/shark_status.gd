class_name SharkStatus
extends OverlayPanel
## The loan sharks' screen (issue #399; Deovandski, 2026-12-06), opened by
## tapping the danger card on the world map. On top, the danger: its level,
## tonight's chance, the Fake Skin nights left (or the threat's countdown).
## Then every region's loan shark. The ones Sinoi has borrowed from are
## "communicable": what he owes, the rate, when it's due, any Winga mail on
## its way, and "Ask for more time", which sends one a drawing by Winga mail
## (WingaMailScreen) from a Forway embassy. The ones he's never met are
## greyed out.
##
##   OverlayPanel.open(SharkStatus.new(), danger_card)

const PORTRAIT := Vector2(24, 26)
## Where the shark's head and shoulders are in his 48 x 48 frame.
const HEAD := Rect2(12, 9, 24, 26)



func build() -> void:
	border = Color("e43b44")
	super.build()
	var save: Dictionary = SaveManager.data
	var top := HBoxContainer.new()
	box.add_child(top)
	var title := UiParts.line(tr("Loan sharks"), 9, Color("ffd166"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	top.add_child(UiParts.small_button(tr("X"), close))
	for l in DangerBar.status_lines(save):
		box.add_child(UiParts.paragraph(l, 7, Color("e43b44") if Loans.threatened(save) else Color("c0cbdc")))
	var place := str(save.get("location", ""))
	for region in Loans.shark_regions():
		box.add_child(HSeparator.new())
		box.add_child(_row(save, str(region), place))


## One loan shark: his portrait, and what's between him and Sinoi.
func _row(save: Dictionary, region: String, place: String) -> Control:
	var met := Loans.contacted(save).has(region)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	var face := _Portrait.new()
	face.sheet = Sheet.open(Loans.shark_sprite(region))
	face.custom_minimum_size = PORTRAIT
	face.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	if not met:
		face.modulate = Color(1, 1, 1, 0.3)
	row.add_child(face)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 1)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	col.add_child(UiParts.line(tr("%s's loan shark") % Loans.region_name(region), 8, Color("ffd166") if met else Color("8b9bb4")))
	if not met:
		col.add_child(UiParts.paragraph(tr("Not met yet: borrow from him to be able to write to him."), 6, Color("8b9bb4")))
		return row
	col.add_child(UiParts.line(tr("Communicable"), 6, Color("8fd3ff")))
	var owed := Loans.shark_owed(save, region)
	if owed <= 0:
		col.add_child(UiParts.paragraph(tr("Nothing owed."), 7, Color("63c74d")))
	else:
		var rate := roundi(Loans.shark_rate(save, region) * 100.0)
		var debt := Money.text(tr("Owed: %s") + " · " + (tr("%d%% a day") % rate), [owed], 7, Color("eef6fa"), false)
		# Lined up with the lines above it, on the reading side.
		debt.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if TextServerManager.get_primary_interface().is_locale_right_to_left(TranslationServer.get_locale()) else HORIZONTAL_ALIGNMENT_LEFT
		col.add_child(debt)
		var left := Loans.days_left(save, region)
		var due := ""
		if left > 0:
			due = tr_n("Due in %d day.", "Due in %d days.", left) % left
		elif left == 0:
			due = tr("Due today.")
		else:
			due = tr_n("%d day late.", "%d days late.", -left) % -left
		col.add_child(UiParts.paragraph(due, 7, Color("e43b44") if left < 0 else Color("c0cbdc")))
	var p := Loans.plea(save, region)
	if not p.is_empty():
		var wait := int(p.arrives) - int(save.play.get("day", 1))
		if LettersToSinoi.waiting(save) > 0 and Loans.answers_landed(save).has(region):
			col.add_child(UiParts.paragraph(LettersToSinoi.text(save), 7, Color("ffd166")))   # it waits at an embassy (#1148)
		else:
			col.add_child(UiParts.paragraph(tr_n("Winga mail on its way: an answer in about %d day.", "Winga mail on its way: an answer in about %d days.", maxi(wait, 1)) % maxi(wait, 1), 7, Color("8fd3ff")))
	if owed > 0 and p.is_empty():
		var why := Loans.plea_blocked(save, region, place)
		var ask := UiParts.small_button(tr("Ask for more time"), func(): _ask(region))
		ask.disabled = why != ""
		col.add_child(ask)
		Explain.attach(ask, func() -> Dictionary: return Explainers.plea())
		if why != "":
			col.add_child(UiParts.paragraph(why, 6, Color("8b9bb4")))
		else:
			# How long the Winga takes to his home and back (issue #680).
			var days := Loans.reply_days(place, region, save)
			col.add_child(UiParts.paragraph(tr_n("Sent from here, the answer takes about %d day.", "Sent from here, the answer takes about %d days.", days) % days, 6, Color("8fd3ff")))
			if Winga.days(place, Loans.shark_home(region)) > 0:
				col.add_child(UiParts.paragraph(Winga.storm_text(), 6, Color("8b9bb4")))
			col.add_child(Money.text(tr("The letter costs %s."), [Winga.price()], 6, Color("8fd3ff"), false))
			if Winga.wait(save, place, Loans.shark_home(region)) > 0:
				col.add_child(UiParts.paragraph(Winga.late_text(), 6, Color("ffd166")))
	return row


## Sends the drawing: the Winga mail screen plays it and saves the plea.
func _ask(region: String) -> void:
	WingaMailScreen.start(self, "send", region)


## A loan shark's head and shoulders, flipping his pearl.
class _Portrait extends Control:
	var sheet: Sheet
	var t := 0.0

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.1, 0.16))
		if sheet == null:
			return
		var frame: Rect2 = sheet.frames[sheet.frame_at("idle", t)]
		var src := Rect2(frame.position + HEAD.position, HEAD.size)
		draw_texture_rect_region(sheet.texture, Rect2(Vector2.ZERO, HEAD.size), src)
		draw_rect(Rect2(Vector2.ZERO, size), Color("e43b44", 0.6), false, 1.0)
