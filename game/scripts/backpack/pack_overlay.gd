class_name PackOverlay
extends Control
## The backpack over the fishing screen (issue #59) and the map (issue #186):
## pack the catch that just arrived in the hand, move things around, or throw
## something back. Covers the whole screen (dimmed), so the fight box behind
## it is paused and takes no touches. Done closes it once the hand is empty.
##
## One sheet in the middle of the screen (issue #307; Deovandski, 2026-12-05:
## "Go with B but can you add do gap in the bottom so the buttons are not so
## far down? Like center on screen?"): the title, the tab bar and one tab
## (every tab is the same size, so the sheet is too), the hand, then Turn |
## Throw back and Done right under it. Throw back is greyed out until there's
## something to throw; Done says "Pack the fish first" while a fish waits.
## Under the title, the Pocket (issue #510): what Sinoi uses by himself
## (Steen, Cut Bait, Rakuja Gel) and what's in use now.
##
##   var pack := PackOverlay.new()
##   add_child(pack)
##   pack.closed.connect(_next_fish)
##   pack.open(bag)              # a Backpack; its changes are made in place

signal closed
## The backpack changed, or a tab was painted (save it).
signal changed

const SHEET_BG := Color("0b1520")
const SHEET_EDGE := Color("ffd166")
const PAD := 4.0
const BUTTON_H := 18.0

var _view: BackpackView
var _note: Label
var _title: Label
var _sheet: Panel
var _turn: Button
var _throw: Button
var _done: Button
var _pocket: VBoxContainer


func _ready() -> void:
	add_to_group("closes_on_back")   # back closes it (BackNav, issue #108)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.06, 0.1, 0.85)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	# The sheet: dark, with a gold edge (like the map pop-up's dividers).
	_sheet = Panel.new()
	var style := StyleBoxFlat.new()
	style.bg_color = SHEET_BG
	style.border_color = SHEET_EDGE
	style.border_width_top = 1
	style.border_width_bottom = 1
	_sheet.add_theme_stylebox_override("panel", style)
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_sheet)

	_title = Label.new()
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 10)
	_title.add_theme_color_override("font_color", Color("f3e3b3"))
	add_child(_title)

	_pocket = VBoxContainer.new()
	_pocket.add_theme_constant_override("separation", 0)
	add_child(_pocket)
	# Lay the sheet out again once the Pocket's lines settle on their height.
	_pocket.minimum_size_changed.connect(func(): _layout.call_deferred())

	_view = BackpackView.new()
	add_child(_view)
	_view.changed.connect(_on_changed)
	_view.painted.connect(func(): changed.emit())
	_view.page_changed.connect(func(_p: int): _refresh())
	_view.refused.connect(func(reason: String) -> void: _note.text = reason)

	_note = UiParts.paragraph("", 7, Color("ffd166"))
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_note)

	_turn = UiParts.small_button(tr("Turn"), _view.turn)
	_throw = UiParts.small_button(tr("Throw back"), _view.throw_back)
	_done = UiParts.small_button(tr("Done"), _close)
	for b in [_turn, _throw, _done]:
		add_child(b)
	resized.connect(_layout)


func open(bag: Backpack) -> void:
	_view.bag = bag
	_view.selected = {}
	# The tab colours live in the save (issue #307): the view paints into them.
	var play: Dictionary = SaveManager.data.get("play", {})
	if typeof(play.get("tab_colors")) != TYPE_ARRAY:
		play["tab_colors"] = []
	_view.tab_colors = play.tab_colors
	visible = true
	move_to_front()
	_refresh()


func is_open() -> bool:
	return visible


## Lays the sheet out in the middle of the screen. Every tab is the same
## size, so it only changes when the backpack gets its first second tab.
func _layout() -> void:
	if _view.bag == null:
		return
	var w := size.x - 2.0 * PAD
	_view.position = Vector2(PAD, 0)
	_view.size = Vector2(w, 400)        # the width sets the cell size first
	var view_h := _view.content_height() + 2.0
	# The title, and room for the grid's frame under it; taller when the title
	# is (Larger text, issue #706).
	var title_h := maxf(17.0, _title.get_combined_minimum_size().y + 6.0)
	var note_h := 11.0
	# The Pocket's lines and chips wrap at the sheet's width: give them that
	# width before measuring, or they measure one word (or chip) a line.
	for c in _pocket.get_children():
		(c as Control).custom_minimum_size.x = w
	var pocket_h := _pocket.get_combined_minimum_size().y + 3.0 if _pocket.get_child_count() > 0 else 0.0
	var total := title_h + pocket_h + view_h + note_h + BUTTON_H * 2.0 + 3.0 * 3.0
	var top := floorf((size.y - total) / 2.0)
	_sheet.position = Vector2(0, top - PAD)
	_sheet.size = Vector2(size.x, total + 2.0 * PAD)
	_title.position = Vector2(PAD, top)
	_title.size = Vector2(w, title_h)
	var y := top + title_h
	_pocket.position = Vector2(PAD, y - 3.0)
	_pocket.size = Vector2(w, maxf(pocket_h - 3.0, 0.0))
	y += pocket_h
	_view.position = Vector2(PAD, y + (0.0 if _view.shows_tabs() else 2.0))
	_view.size = Vector2(w, view_h)
	y += view_h
	_note.position = Vector2(PAD, y)
	_note.size = Vector2(w, note_h)
	y += note_h + 3.0
	var half := floorf((w - 3.0) / 2.0)
	_turn.position = Vector2(PAD, y)
	_turn.size = Vector2(half, BUTTON_H)
	_throw.position = Vector2(PAD + half + 3.0, y)
	_throw.size = Vector2(w - half - 3.0, BUTTON_H)
	y += BUTTON_H + 3.0
	_done.position = Vector2(PAD, y)
	_done.size = Vector2(w, BUTTON_H)


func _process(_delta: float) -> void:
	if not visible or _view.bag == null:
		return
	# Throw back only when there's a fish to throw: the one picked, or in hand.
	var piece: Dictionary = _view.selected
	if piece.is_empty():
		var waiting := _view.bag.hand()
		piece = waiting[0] if not waiting.is_empty() else {}
	_throw.disabled = piece.is_empty() or Gear.is_gear(str(piece.item)) and Gear.kind_of(str(piece.item)) != "food"
	_turn.disabled = piece.is_empty()


func _on_changed() -> void:
	Sound.play("pack")
	var waited := _done.disabled
	_refresh()
	if waited and not _done.disabled:   # the last one's packed: Done is next
		get_node("/root/PadInput").go_to.call_deferred(_done)
	changed.emit()


func _refresh() -> void:
	var bag := _view.bag
	if bag.pages() > 1:
		_title.text = tr("Backpack: tab %d of %d, %d/%d cells") % [_view.page + 1, bag.pages(), bag.used_in_page(_view.page), bag.cells_per_page()]
	else:
		_title.text = tr("Backpack %d/%d cells") % [bag.used_cells(), bag.size.x * bag.size.y]
	var waiting := bag.hand().size()
	_done.disabled = waiting > 0
	_done.text = tr("Pack the fish first") if waiting > 0 else tr("Done")
	if waiting > 0:
		_note.text = tr("Put the fish in the backpack, or throw it back.")
	else:
		_note.text = ""
	_build_pocket()
	_layout.call_deferred()


## The Pocket (issue #510): "Used by himself", its chips, and what's on the
## line now.
func _build_pocket() -> void:
	for c in _pocket.get_children():
		_pocket.remove_child(c)
		c.queue_free()
	var save: Dictionary = SaveManager.data
	_pocket.add_child(UiParts.line(tr("Used by himself"), 7, Color("ffd166")))
	_pocket.add_child(Pocket.row(save, _view.bag))
	var now := Pocket.now_line(save)
	if now != "":
		_pocket.add_child(UiParts.paragraph(now, 7, Color("63c74d")))


## Back closes it too (BackNav, issue #108), if nothing is left in hand.
func close() -> void:
	_close()


func _close() -> void:
	if not _view.bag.hand().is_empty():
		return
	visible = false
	closed.emit()
