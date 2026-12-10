class_name TimeKeeperPanel
extends OverlayPanel
## The Time Keeper's panel (issue #467), opened by tapping the watch: the
## pixel watch large, the half timehunk it is now, its part of the day and the
## hours it's like (the World Lore's comparison), and when the sun turns. Over
## a trip it pauses the fight (an OverlayPanel, issue #309); back closes it.
##
##   OverlayPanel.open(TimeKeeperPanel.new(TimeKeeper.minute(save)), self)

var minute := 360.0


func _init(p_minute := 360.0) -> void:
	minute = p_minute
	border = Color("ffd166")


func build() -> void:
	super.build()
	var top := HBoxContainer.new()
	var title := UiParts.line(tr("Time Keeper"), 9, Color("ffd166"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	top.add_child(UiParts.small_button("X", close))
	box.add_child(top)
	var watch := TimeKeeperWatch.new(36)
	watch.opens_panel = false
	watch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	watch.minute = minute
	watch.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(watch)
	var hunk := TimeKeeper.hunk_at(minute)
	box.add_child(UiParts.line(tr("Right now it is"), 7, Color("d7e6ec")))
	box.add_child(UiParts.line(tr(str(hunk.get("name", ""))), 10, Color("ffd166")))
	# The hours stay in reading order in Arabic (an LTR isolate, CLAUDE.md › Translations).
	box.add_child(UiParts.line("%s · \u2066%s\u2069" % [tr(str(hunk.get("part", ""))), tr(str(hunk.get("compare", "")))], 7, Color("d7e6ec")))
	var turn := tr("Sunset at %s.") % tr(TimeKeeper.name_at(TimeKeeper.sunset())) if not TimeKeeper.is_night_at(minute) \
		else tr("Sunrise at %s.") % tr(TimeKeeper.name_at(TimeKeeper.start()))
	box.add_child(UiParts.paragraph(turn, 7))
