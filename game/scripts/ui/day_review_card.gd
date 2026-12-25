class_name DayReviewCard
extends OverlayPanel
## The day in review (issue #937): the card before bed. Today (the fish, the
## best of them, the balls in and out, what he owes now if that changed),
## then Tomorrow (DayLedger.tomorrow's lines). One tap on Good night closes
## it (so does Back, or a tap outside); Don't show again turns it off
## (Settings › Accessibility › Day in review turns it back on).
##
##   DayReviewCard.show_for(self, DayLedger.review(save))
##   DayReviewCard.show_due(self, save, then)   # whatever waits, then `then`
##
## `done` fires as it closes, so the bedtime scene can go on. The end of trip
## card (TripReviewCard) is this one with a trip's words.

signal done

var review: Dictionary = {}
var save: Dictionary = {}
var _closed := false


static func show_for(from: Node, p_review: Dictionary, p_save: Dictionary = {}) -> DayReviewCard:
	var c := DayReviewCard.new()
	c.review = p_review
	c.save = p_save
	c.border = Color("ffd166")
	OverlayPanel.open(c, from)
	return c


## Shows the cards that wait (DayLedger.take_due), one after the other, then
## calls `then`: at once when none does.
static func show_due(from: Node, p_save: Dictionary, then: Callable) -> void:
	_show_next(from, DayLedger.take_due(), p_save, then)


static func _show_next(from: Node, cards: Array, p_save: Dictionary, then: Callable) -> void:
	if not is_instance_valid(from) or not from.is_inside_tree():
		return
	if cards.is_empty():
		then.call()
		return
	var first: Dictionary = cards[0]
	var card := TripReviewCard.show_trip(from, first.review, p_save) if first.trip else show_for(from, first.review, p_save)
	# Deferred: the closing card is gone before the next one opens.
	card.done.connect(func(): _show_next.call_deferred(from, cards.slice(1), p_save, then))


func build() -> void:
	super.build()
	for l in _head():
		box.add_child(l)
	# Today, and Tomorrow under it, or beside it on a wide screen, so the
	# whole day shows at once.
	var sides := BoxContainer.new()
	sides.vertical = not ScreenFit.landscape(get_viewport_rect().size)
	sides.add_theme_constant_override("separation", 4 if sides.vertical else 10)
	for part in _parts():
		var into := VBoxContainer.new()
		into.add_theme_constant_override("separation", 4)
		part.call(into)
		sides.add_child(into)
	box.add_child(sides)
	var row2 := UiParts.flow_row()
	var night := UiParts.small_button(_ok(), close)
	night.add_to_group("close_button")
	night.set_meta("pad_start", true)   # a controller starts here, not on turning it off
	row2.add_child(night)
	row2.add_child(UiParts.small_button(tr("Don't show again"), func():
		if not save.is_empty():
			_never()
			var sm := get_node_or_null("/root/SaveManager")
			if sm != null:
				sm.save_local()
		close()))
	box.add_child(row2)


## The title and the lines under it.
func _head() -> Array:
	return [label(tr("The day in review"), 9, Color("ffd166"), true),
		label(VrakiDate.text(int(review.get("day", 1))), 7, Color("9fc3d6"), true)]


## The two sides.
func _parts() -> Array[Callable]:
	return [_today, _tomorrow]


## The button that closes it.
func _ok() -> String:
	return tr("Good night")


## Don't show again.
func _never() -> void:
	DayLedger.set_wanted(save, false)


func _today(into: VBoxContainer) -> void:
	into.add_child(_heading(tr("Today")))
	var fish := int(review.get("fish", 0))
	if fish == 0:
		into.add_child(_line(tr("No fish today.")))
	else:
		into.add_child(_line(tr_n("%d fish caught", "%d fish caught", fish) % fish))
		_best(into)
	_balls(into)


## The best fish, with its picture.
func _best(into: VBoxContainer) -> void:
	var best: Dictionary = review.get("best", {})
	if best.is_empty():
		return
	var names: Array = FishCatalog.rewards().get("quality_names", ["Normal"])
	var quality := str(names[clampi(int(best.get("quality", 0)), 0, names.size() - 1)])
	_fish_row(into, str(best.get("fish", "")), tr("Best: %s, %s, %.1f cm") % [_fish_name(str(best.get("fish", ""))), tr(quality), float(best.get("size_cm", 0.0))])


func _fish_name(id: String) -> String:
	return tr(str(FishCatalog.entry(id).get("name", id)))


func _fish_row(into: VBoxContainer, id: String, text: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	var art := TextureRect.new()
	art.texture = FishCatalog.art(id, 16)
	art.custom_minimum_size = Vector2(16, 16)
	art.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	art.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(art)
	var l := label(text, 7, Color("eef6fa"), true)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.custom_minimum_size.x = WIDTH - 40
	row.add_child(l)
	into.add_child(row)


## The balls in and out, and what he owes now if that changed.
func _balls(into: VBoxContainer) -> void:
	var gained := int(review.get("in", 0))
	var spent := int(review.get("out", 0))
	if gained > 0:
		into.add_child(_money(tr("Balls in: %s"), gained, Color("63c74d")))
	if spent > 0:
		into.add_child(_money(tr("Balls out: %s"), spent, Color("e8a0a0")))
	if gained == 0 and spent == 0:
		into.add_child(_line(tr("No balls in or out.")))
	var was := int(review.get("debt_was", 0))
	var owed := int(review.get("debt", 0))
	if owed != was:
		var m := Money.text(tr("Owed now: %s (was %s)"), [owed, was], 7, Color("ffd166"), false)
		m.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		into.add_child(m)


func _tomorrow(into: VBoxContainer) -> void:
	into.add_child(_heading(tr("Tomorrow")))
	var ahead: Array = review.get("tomorrow", [])
	if ahead.is_empty():
		into.add_child(_line(tr("Nothing on the books. Go fishing!")))
	for t in ahead:
		into.add_child(_line("• " + str(t)))


func close() -> void:
	if not _closed:
		_closed = true
		done.emit()
	super.close()


func _heading(text: String) -> Label:
	return label(text, 8, Color("f3e3b3"), true)


func _line(text: String) -> Label:
	return label(text, 7, Color("d7e6ec"), true)


func _money(format: String, amount: int, color: Color) -> Control:
	var m := Money.text(format, [amount], 7, color, false)
	m.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	return m
