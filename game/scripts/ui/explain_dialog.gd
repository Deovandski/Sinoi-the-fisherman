class_name ExplainDialog
extends OverlayPanel
## The dialog a hold opens (issue #247; Explain in explain.gd), and the
## market's ? box: a title (with an icon), a few plain sentences, and
## optionally a small table of stats. A table can compare two things side by
## side, like the rod Sinoi carries and the one on the counter.
##
##   ExplainDialog.show_for(self, {
##       "title": "Light amethyst rod", "icon": tex,
##       "text": "Lands light fish. Fights are 5% easier.",
##       "head": ["", "Yours", "This"],                 # optional column names
##       "rows": [["Fights easier", "0%", "5%", 1]],    # last: 1 better, -1 worse, 0 same
##       "price": 80,                                   # optional, shown as balls
##       "money": ["Owe Forway %s", [120]],             # optional, a line with balls (issue #305)
##       "more": [tr("More about this fish"), callable],  # optional, a button above OK (issue #940)
##   })

const GOOD := Color("63c74d")
const BAD := Color("e43b44")
const PLAIN := Color("eef6fa")

var info: Dictionary = {}


static func show_for(from: Node, p_info: Dictionary) -> ExplainDialog:
	var d := ExplainDialog.new()
	d.info = p_info
	d.border = Color("ffd166")
	OverlayPanel.open(d, from)
	return d


func build() -> void:
	super.build()
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 4)
	box.add_child(top)
	if info.get("icon") != null:
		var pic := TextureRect.new()
		pic.texture = info.icon
		pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		top.add_child(pic)
	var title := label(str(info.get("title", "")), 9, Color("ffd166"), true)
	title.custom_minimum_size = Vector2(WIDTH - 32, 0)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	if str(info.get("text", "")) != "":
		box.add_child(label(str(info.text), 7, PLAIN, true))
	var rows: Array = info.get("rows", [])
	if not rows.is_empty():
		var head: Array = info.get("head", [])
		# With column names, one column each (a row may carry a last
		# "better" mark after them); without, every value is a column.
		var cols := head.size() if not head.is_empty() else (rows[0] as Array).size()
		var grid := GridContainer.new()
		grid.columns = cols
		grid.add_theme_constant_override("h_separation", 6)
		grid.add_theme_constant_override("v_separation", 1)
		box.add_child(grid)
		for h in head:
			var l := label(str(h), 7, Color("9fc3d6"))
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if str(h) != "" else HORIZONTAL_ALIGNMENT_LEFT
			grid.add_child(l)
		for row in rows:
			var r: Array = row
			var better := int(r[r.size() - 1]) if r.size() > cols else 0
			for i in cols:
				var text := str(r[i]) if i < r.size() else ""
				var color := Color("c0cbdc") if i == 0 else PLAIN
				if i == cols - 1 and cols > 2 and better != 0:
					color = GOOD if better > 0 else BAD
				var l := label(text, 7, color)
				if i > 0:
					l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
				else:
					l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				grid.add_child(l)
	if info.has("money"):
		var m: Array = info.money
		var line := Money.text(str(m[0]), m[1], 7, Color("ffd166"), false)
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		box.add_child(line)
	if info.has("price"):
		box.add_child(Money.text(tr("Price: %s"), [int(info.price)], 7, Color("ffd166"), false))
	if info.has("more"):
		var m: Array = info.more
		box.add_child(UiParts.button(str(m[0]), func() -> void:
			close()
			(m[1] as Callable).call(), 8))
	var ok := Button.new()
	ok.text = tr("OK")
	ok.add_theme_font_size_override("font_size", 8)
	ok.pressed.connect(close)
	box.add_child(ok)
