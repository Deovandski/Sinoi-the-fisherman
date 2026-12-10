class_name ReportPanel
extends OverlayPanel
## Report issue (issue #475): a title and a description, what the game adds
## for debugging (shown before sending), and Send, which opens GitHub's
## new-issue page with it all filled in (BugReport). From Settings › Report
## issue, and from the main menu after a crash (`crash`).
##
##   ReportPanel.show_for(some_control)          # from Settings
##   ReportPanel.show_for(some_control, true)    # after a crash

var crash := false
var _title: LineEdit
var _words: TextEdit
var _details: Label


static func show_for(from: Node, p_crash := false) -> ReportPanel:
	var p := ReportPanel.new()
	p.crash = p_crash
	return OverlayPanel.open(p, from) as ReportPanel


func build() -> void:
	super.build()
	box.add_child(label(tr("Report issue"), 10, Color("f3e3b3")))
	if crash:
		box.add_child(label(tr("The game closed unexpectedly last time. Sorry! Telling us what you were doing helps fix it."), 7, Color("feae34"), true))
	box.add_child(label(tr("Title"), 7, Color("9fc3d6")))
	_title = LineEdit.new()
	# After a crash the title is a hint, used when the box is left empty
	# (issue #479: typed into a prefilled title, a phone's keyboard put the
	# words in front of it).
	_title.placeholder_text = tr("The game closed unexpectedly") if crash else tr("What went wrong, in a few words")
	_title.max_length = 120
	_title.add_theme_font_size_override("font_size", 7)
	box.add_child(_title)
	box.add_child(label(tr("What happened"), 7, Color("9fc3d6")))
	_words = TextEdit.new()
	_words.placeholder_text = tr("What were you doing? What did you expect?")
	_words.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_words.custom_minimum_size = Vector2(0, 40)
	_words.add_theme_font_size_override("font_size", 7)
	box.add_child(_words)
	# What the game adds, for the player to see before it goes anywhere.
	# It scrolls, so a long list of errors never pushes Send off the screen.
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(0, 60)
	scroll.visible = false
	var show := UiParts.small_button(tr("Show what the game adds"), func():
		scroll.visible = not scroll.visible
		_center.call_deferred())
	box.add_child(show)
	_details = label(BugReport.info(_save_data(), crash), 6, Color("8b9bb4"), true)
	scroll.add_child(_details)
	box.add_child(scroll)
	box.add_child(label(tr("Send opens GitHub in your browser, with all of this filled in. Reports are public, and you need a GitHub account to post one."), 7, Color("c9dbe4"), true))
	var row := UiParts.flow_row(3, true)
	row.add_child(UiParts.button(tr("Send"), _send))
	row.add_child(UiParts.button(tr("Not now") if crash else tr("Cancel"), close))
	box.add_child(row)


func _send() -> void:
	BugReport.send(title_text(), _words.text, _save_data(), crash)
	close()


func close() -> void:
	if crash:
		BugReport.forget_crash()
	super.close()


func _save_data() -> Dictionary:
	var save := get_node_or_null("/root/SaveManager") if is_inside_tree() else null
	return save.data if save != null else {}


## The title that's sent: what the player typed, or after a crash the hint.
func title_text() -> String:
	if _title.text.strip_edges() == "" and crash:
		return _title.placeholder_text
	return _title.text
