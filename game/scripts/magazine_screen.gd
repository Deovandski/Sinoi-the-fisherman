extends Control
## Tight Lines, the magazine guide, to leaf through (issue #1167;
## Deovandski: "I want to have it on the game itself, where it shows like a
## magazine and the user flips the page to read through"). One leaf at a time
## on an upright screen, two on a wide one, as the magazine lies open. What it
## says: Magazine; how each block looks: MagazinePages.
##
## Turning a page: a swipe (the page follows the finger), a tap on a side of
## the page, ‹ and ›, the mouse wheel, Page Up and Page Down, L2 and R2 on a
## controller. L1 and R1 (Q and E) go a whole page of the magazine, X (F) to
## the contents. With Reduce flashing and motion the page changes at once.
## Arabic reads from the right, so the spine and every direction turn round.
##
## A "sheet" is the cover (0), a page of the magazine (1…) or the back (last).
## Each is cut into as many leaves as its blocks need on this screen, in this
## language and text size: built when it's near, freed when it's not.

const INK := MagazinePages.INK
const BOTTOM := 24.0          # the row of ‹, where he is and › on an upright screen
const ARROW := 22.0
const LEAF_WIDEST := 230.0
const PAD := 5.0
const FOOT := 11.0
const SWIPE := 24.0           # how far a finger goes to turn the page, let go (Carousel's)
const EDGE := 0.28            # a tap this near a side turns that way
const TURN := 0.34            # seconds
const SHADE := 0.45

## Where he left off, while the game runs: [sheet, spread].
static var last := [0, 0]

var sheet := 0
var spread := 0
var turning := false

var _save: Dictionary
var _title: Label
var _where: Label
var _prev: Button
var _next: Button
var _contents: Button
var _book: Control          # the leaves lie in it
var _measure: VBoxContainer
var _leaf := Vector2.ZERO
var _two := false
var _leaves := {}           # sheet -> [leaf, …]
var _making := {}
var _round := 0             # counts up when everything has to be built again
var _to := []               # while turning: [sheet, spread, step]
var _amount := 0.0
var _press := Vector2(-1, -1)
var _dragging := false
var _pulled := {}
var _wheel_at := 0
var _swiped_at := 0
var _tween: Tween
var _falls_over := false


func _ready() -> void:
	theme = UiTheme.build()
	_save = get_node("/root/SaveManager").data
	var bg := ColorRect.new()
	bg.color = Color("3f2832")   # a cabin table
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var top := HBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 2
	top.offset_right = -2
	top.offset_top = 2
	top.offset_bottom = 15
	top.add_theme_constant_override("separation", 4)
	add_child(top)
	top.add_child(UiParts.back_button(tr("< Home"), func(): get_tree().change_scene_to_file("res://scenes/main.tscn")))
	_title = UiParts.line(Magazine.text(str(Magazine.data().get("title", ""))), 9, Color("fee761"))
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top.add_child(_title)
	_contents = UiParts.small_button(Magazine.word("contents"), open_contents)
	top.add_child(_contents)

	_book = Control.new()
	_book.set_anchors_preset(Control.PRESET_FULL_RECT)
	_book.offset_top = 18
	TapSize.under_bar(_book)
	_book.gui_input.connect(_on_book)
	# Leaves are placed by hand, the way he reads worked out in _lay(): only
	# what's on them turns round by itself (_facing).
	_book.layout_direction = Control.LAYOUT_DIRECTION_LTR
	add_child(_book)
	# Blocks are laid out here first, unseen, to know how tall they are.
	var hidden := Control.new()
	hidden.modulate.a = 0.0
	hidden.position = Vector2(0, -20000)
	hidden.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hidden)
	_measure = VBoxContainer.new()
	hidden.add_child(_measure)

	_prev = _arrow(-1)
	_next = _arrow(1)
	_next.set_meta("pad_start", true)   # he came to read: A turns the page
	_where = UiParts.line("", 7, Color("ead4aa"))
	_where.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_where.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_where)
	add_to_group(PadTabs.GROUP)
	var pad := get_node_or_null("/root/PadInput")
	if pad != null:
		pad.kind_changed.connect(_glyphs)
		pad.glyphs_changed.connect(_glyphs)
	_glyphs()
	sheet = clampi(int(last[0]), 0, sheets() - 1)
	spread = int(last[1])
	_book.resized.connect(_rebuild)
	_rebuild.call_deferred()


## How many sheets: the cover, the pages, the back.
func sheets() -> int:
	return Magazine.pages().size() + 2


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_title.text = Magazine.text(str(Magazine.data().get("title", "")))
		_contents.text = Magazine.word("contents")
		_rebuild.call_deferred()


# ------------------------------------------------------------------ the layout

func _rebuild() -> void:
	if _book.size.x < 40.0 or _book.size.y < 40.0:
		return
	# A page already on its way over has turned (a controller's first press
	# brings the button strip, and the magazine makes room for it).
	if _tween != null and _falls_over and not _to.is_empty():
		sheet = _to[0]
		spread = _to[1]
	_stop()
	_round += 1
	_making.clear()
	for s in _leaves:
		for leaf in _leaves[s]:
			leaf.queue_free()
	_leaves.clear()
	var room := _book.size
	_two = ScreenFit.landscape(size)
	var low := room.y - (4.0 if _two else BOTTOM)
	var wide := (room.x - ARROW * 2.0 - 8.0) / 2.0 if _two else room.x - 6.0
	_leaf = Vector2(minf(wide, LEAF_WIDEST), low - 2.0).floor()
	var y := _book.position.y
	if _two:
		var left := floorf(room.x / 2.0 - _leaf.x)
		_put(_prev, Rect2(left - ARROW - 2.0, y + low / 2.0 - 16.0, ARROW, 32), true)
		_put(_next, Rect2(left + _leaf.x * 2.0 + 2.0, y + low / 2.0 - 16.0, ARROW, 32), true)
	else:
		_put(_prev, Rect2(3, y + low, 34, BOTTOM - 2.0), true)
		_put(_next, Rect2(room.x - 37.0, y + low, 34, BOTTOM - 2.0), true)
		_put(_where, Rect2(40, y + low, room.x - 80.0, BOTTOM - 2.0), false)
	_where.visible = not _two
	await _need(sheet)
	if not is_inside_tree():
		return
	spread = clampi(spread, 0, _spreads(sheet) - 1)
	_settle()


## Something at a place of its own on a leaf, reading the way his language
## does. Out of the tree a control placed by hand in Arabic lands elsewhere, so
## the place belongs to a plain box and `c` fills it.
func _place(leaf: Control, c: Control, at: Rect2) -> void:
	var box := _plain(Control.new())
	leaf.add_child(box)
	box.position = at.position
	box.size = at.size
	c.layout_direction = Control.LAYOUT_DIRECTION_RTL if is_layout_rtl() else Control.LAYOUT_DIRECTION_LTR
	box.add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## A control that's put by hand: x is from the left in every language.
func _plain(c: Control) -> Control:
	c.layout_direction = Control.LAYOUT_DIRECTION_LTR
	return c


func _put(c: Control, r: Rect2, turns_round: bool) -> void:
	if turns_round and is_layout_rtl():
		r.position.x = size.x - r.end.x
	c.position = r.position
	c.size = r.size


## Builds a sheet's leaves; returns once they're there.
func _need(s: int) -> void:
	var now := _round
	if _making.has(s):
		while now == _round and not _leaves.has(s):
			await get_tree().process_frame
		return
	if _leaves.has(s):
		return
	_making[s] = true
	var made: Array[Control] = []
	if s == 0:
		made = [_cover()]
	elif s == sheets() - 1:
		made = [_back()]
	else:
		var page: Dictionary = Magazine.pages()[s - 1]
		var width := _leaf.x - PAD * 2.0
		var holder := VBoxContainer.new()
		_measure.add_child(holder)
		holder.custom_minimum_size.x = width
		holder.size = Vector2(width, 0)
		var band := _band(page)
		holder.add_child(band)
		var strip := _strip(page)
		holder.add_child(strip)
		var blocks := MagazinePages.blocks(page, _save, width, go_to_page)
		for b in blocks:
			holder.add_child(b)
		# Text that wraps knows its height once its width has settled.
		for i in 3:
			await get_tree().process_frame
		if now != _round:
			holder.queue_free()
			return
		made = _cut(page, band, strip, blocks)
		holder.queue_free()
	for leaf in made:
		leaf.visible = false
		_quiet(leaf)
		_book.add_child(leaf)
	_leaves[s] = made
	_making.erase(s)


## Fills leaves with the page's blocks, in order.
func _cut(page: Dictionary, band: Control, strip: Control, blocks: Array[Control]) -> Array[Control]:
	const GAP := 4.0
	var tall := {}
	for c in [band, strip] + blocks:
		tall[c] = ceilf(c.get_combined_minimum_size().y)
	var made: Array[Control] = []
	var leaf: Control = null
	var column: VBoxContainer = null
	var left := 0.0
	var i := 0
	while i < blocks.size():
		# A heading goes with what's under it.
		var together: Array[Control] = [blocks[i]]
		while together[-1].has_meta("keep_with_next") and i + together.size() < blocks.size():
			together.append(blocks[i + together.size()])
		var need := 0.0
		for c in together:
			need += tall[c] + GAP
		if leaf == null or need - GAP > left:
			if leaf != null and column.get_child_count() == 0:
				pass   # taller than a whole leaf: it scrolls, below
			else:
				leaf = _paper()
				var head := band if made.is_empty() else strip
				if head.get_parent() != null and not made.is_empty() and strip.has_meta("used"):
					head = _strip(page)
				else:
					head.get_parent().remove_child(head)
				if head != band:
					strip.set_meta("used", true)
				var head_tall: float = tall[band] if made.is_empty() else tall[strip]
				_place(leaf, head, Rect2(0, 0, _leaf.x, head_tall))
				column = VBoxContainer.new()
				column.add_theme_constant_override("separation", int(GAP))
				left = _leaf.y - head_tall - GAP - FOOT - 2.0
				_place(leaf, column, Rect2(PAD, head_tall + GAP, _leaf.x - PAD * 2.0, left))
				leaf.set_meta("column", column)
				made.append(leaf)
		if need - GAP > left:
			var scroll := ScrollContainer.new()
			scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
			scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
			var inside := VBoxContainer.new()
			inside.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			scroll.add_child(inside)
			column.add_child(scroll)
			for c in together:
				c.get_parent().remove_child(c)
				inside.add_child(c)
			left = 0.0
		else:
			for c in together:
				c.get_parent().remove_child(c)
				column.add_child(c)
			left -= need
		i += together.size()
	if _two and made.size() % 2 == 1:
		made.append(_blank(page))
	for n in made.size():
		_foot(made[n], page, n, made.size())
	return made


# ------------------------------------------------------------------ the leaves

func _paper(ground := MagazinePages.PAPER) -> Control:
	var leaf := _plain(Control.new())
	leaf.size = _leaf
	leaf.clip_contents = true
	var sheet_bg := ColorRect.new()
	_plain(sheet_bg)
	sheet_bg.color = ground
	sheet_bg.size = _leaf
	leaf.add_child(sheet_bg)
	return leaf


## A page's own header: its kicker on a yellow label, its title, print dots.
func _band(page: Dictionary) -> Control:
	var tint := MagazinePages.colour(page)
	var dark := MagazinePages.colour(page, true)
	var p := MagazinePages.panel(tint, Color.TRANSPARENT, int(PAD))
	p.draw.connect(func() -> void:
		for x in range(0, int(p.size.x * 0.45), 4):
			var r := 1.5 * (1.0 - x / (p.size.x * 0.45))
			for y in range(2, int(p.size.y), 4):
				var at := p.size.x - x - 2.0 if not is_layout_rtl() else x + 2.0
				p.draw_circle(Vector2(at, y), r, dark)
		p.draw_rect(Rect2(0, p.size.y - 2.0, p.size.x, 2), dark))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 1)
	p.add_child(v)
	var tag := MagazinePages.panel(MagazinePages.YELLOW, Color.TRANSPARENT, 1)
	tag.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var kicker := Label.new()
	kicker.text = Magazine.text(str(page.kicker))
	kicker.add_theme_font_size_override("font_size", 6)
	kicker.add_theme_color_override("font_color", INK)
	tag.add_child(kicker)
	v.add_child(tag)
	var title := MagazinePages.words(str(page.title), 11, Color.WHITE)
	title.add_theme_constant_override("outline_size", 3)
	title.add_theme_color_override("font_outline_color", dark)
	v.add_child(title)
	return p


## The header of the leaves after a page's first.
func _strip(page: Dictionary) -> Control:
	var p := MagazinePages.panel(MagazinePages.colour(page), Color.TRANSPARENT, 1)
	(p.get_theme_stylebox("panel") as StyleBoxFlat).content_margin_left = PAD
	(p.get_theme_stylebox("panel") as StyleBoxFlat).content_margin_right = PAD
	p.add_child(UiParts.line(Magazine.text(str(page.title)), 7, Color.WHITE))
	return p


func _foot(leaf: Control, page: Dictionary, n: int, of: int) -> void:
	var foot := ColorRect.new()
	_plain(foot)
	foot.color = INK
	foot.position = Vector2(0, _leaf.y - FOOT)
	foot.size = Vector2(_leaf.x, FOOT)
	leaf.add_child(foot)
	var row := HBoxContainer.new()
	_place(foot, row, Rect2(PAD, 0, _leaf.x - PAD * 2.0, FOOT))
	var issue := UiParts.line(Magazine.issue(), 6, Color("c0cbdc"))
	issue.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(issue)
	var number := Label.new()
	number.text = str(Magazine.pages().find(page) + 2) + ("" if of < 2 else "  %d/%d" % [n + 1, of])
	number.add_theme_font_size_override("font_size", 7)
	number.add_theme_color_override("font_color", MagazinePages.YELLOW)
	number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(number)


## The other side of a page with nothing more to say: a fish, drawn big.
func _blank(page: Dictionary) -> Control:
	var leaf := _paper(MagazinePages.PAPER.lerp(MagazinePages.colour(page), 0.18))
	var all := FishCatalog.entries()
	var fish := MagazinePages.image(FishCatalog.art(str(all[Magazine.pages().find(page) % all.size()].id), 32), Vector2(96, 96))
	_plain(fish)
	fish.size = Vector2(96, 96)
	fish.position = ((_leaf - fish.size) / 2.0).floor()
	leaf.add_child(fish)
	return leaf


func _cover() -> Control:
	var leaf := _paper(Color("124e89"))
	var d := Magazine.data()
	# As wide as the cover at least, never cropped at the sides of a tall one:
	# there the sky goes on above it and the water under it.
	var picture := Magazine.picture("pic/cover")
	var shape := picture.get_size() * maxf(_leaf.x / picture.get_width(), 1.0)
	var pixels := picture.get_image()
	if shape.y < _leaf.y:
		(leaf.get_child(0) as ColorRect).color = pixels.get_pixel(0, pixels.get_height() - 1)
		var sky := ColorRect.new()
		_plain(sky)
		sky.color = pixels.get_pixel(0, 0)
		sky.size = Vector2(_leaf.x, _leaf.y / 2.0)
		leaf.add_child(sky)
	var art := MagazinePages.image(picture, shape)
	_plain(art)
	art.stretch_mode = TextureRect.STRETCH_SCALE
	art.size = shape
	art.position = Vector2((_leaf.x - shape.x) / 2.0, (_leaf.y - shape.y) * 0.4 if shape.y < _leaf.y else 0.0).floor()
	art.set_meta("alt", Magazine.text(str(d.get("cover_alt", ""))))
	leaf.add_child(art)
	var top := VBoxContainer.new()
	top.add_theme_constant_override("separation", 2)
	_place(leaf, top, Rect2(4, 5, _leaf.x - 8.0, _leaf.y / 2.0))
	var name := UiParts.line(Magazine.text(str(d.get("title", ""))), 26, MagazinePages.YELLOW)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name.add_theme_constant_override("outline_size", 6)
	name.add_theme_color_override("font_outline_color", Color("a22633"))
	top.add_child(name)
	var strap := MagazinePages.panel(INK, Color.TRANSPARENT, 2)
	var words := MagazinePages.words(str(d.get("strap", "")), 7, Color.WHITE)
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	strap.add_child(words)
	top.add_child(strap)
	var low := VBoxContainer.new()
	low.add_theme_constant_override("separation", 2)
	low.alignment = BoxContainer.ALIGNMENT_END
	_place(leaf, low, Rect2(4, _leaf.y / 2.0, _leaf.x - 8.0, _leaf.y / 2.0 - 4.0))
	var grounds := [Color("e43b44"), MagazinePages.YELLOW, Color("2c1836")]
	var inks := [Color.WHITE, INK, Color("63c74d")]
	var lines: Array = d.get("cover", [])
	for i in lines.size():
		var p := MagazinePages.panel(grounds[i % 3], Color.TRANSPARENT, 2)
		p.add_child(MagazinePages.words(str(lines[i]), 8, inks[i % 3]))
		low.add_child(p)
	var under := MagazinePages.panel(INK, Color.TRANSPARENT, 1)
	var row := UiParts.flow_row(8)
	under.add_child(row)
	for t in [Magazine.issue(), Magazine.text(str(d.get("price", "")))]:
		var l := Label.new()
		l.text = t
		l.add_theme_font_size_override("font_size", 6)
		l.add_theme_color_override("font_color", Color("ead4aa"))
		row.add_child(l)
	low.add_child(under)
	return leaf


## The back cover: who made it, the series, and the one to print.
func _back() -> Control:
	var leaf := _paper(Color("10243a"))
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	_place(leaf, scroll, Rect2(Vector2(PAD, PAD), _leaf - Vector2(PAD, PAD) * 2.0))
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 4)
	scroll.add_child(v)
	v.add_child(MagazinePages.image(load("res://assets/credits/sinoi_title.png"), Vector2(0, 52), true))
	for t in Magazine.data().get("back", []):
		v.add_child(_middle(MagazinePages.words(str(t), 8, MagazinePages.YELLOW)))
	v.add_child(_middle(MagazinePages.plain(tr("Every page is on the website too, as a PDF to print."), 7, Color("eef6fa"))))
	v.add_child(UiParts.button(tr("Print the magazine"), func(): Credits.open_url(Credits.from_app(Credits.link("magazine")))))
	v.add_child(_middle(MagazinePages.plain(tr(Credits.support_text()), 7, Color("c9dbe4"))))
	var links := UiParts.flow_row(3, true)
	links.add_child(UiParts.button(tr("eBooks on Amazon"), func(): Credits.open("amazon")))
	links.add_child(UiParts.button(tr("Read it free"), func(): Credits.open("series")))
	v.add_child(links)
	return leaf


func _middle(l: Label) -> Label:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


## Only buttons (and what scrolls) take a press: the rest of a leaf is paper,
## and a press on it is the book's.
func _quiet(c: Control) -> void:
	if not (c is BaseButton or c is ScrollContainer or c is ScrollBar):
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in c.get_children():
		if child is Control:
			_quiet(child)


# ------------------------------------------------------------------ where he is

func _spreads(s: int) -> int:
	var n: int = (_leaves.get(s, []) as Array).size()
	return maxi(ceili(n / 2.0) if _two else n, 1)


## The leaves of a spread: [first, second] on a wide screen (the cover has
## nothing on its first side, the back nothing on its second), else [leaf].
func _pair(s: int, at: int) -> Array:
	var list: Array = _leaves.get(s, [])
	if not _two:
		return [list[at] if at < list.size() else null]
	if s == 0:
		return [null, list[0] if not list.is_empty() else null]
	return [list[at * 2] if at * 2 < list.size() else null, list[at * 2 + 1] if at * 2 + 1 < list.size() else null]


## Lays `leaf` in its place: side 0 is the first page of a spread. `share` is
## how much of it is turned towards the reader (1: flat).
func _lay(leaf: Control, side: int, share := 1.0) -> void:
	if leaf == null:
		return
	var rtl := is_layout_rtl()
	var middle := floorf(_book.size.x / 2.0)
	var x := floorf(middle - _leaf.x / 2.0)
	var spine_left := not rtl            # an upright leaf is held at its spine
	if _two:
		var on_left := (side == 0) != rtl
		x = middle - _leaf.x if on_left else middle
		spine_left = not on_left
	leaf.position = Vector2(x, 1)
	leaf.pivot_offset = Vector2(0.0 if spine_left else _leaf.x, _leaf.y / 2.0)
	leaf.scale = Vector2(maxf(share, 0.001), 1.0 + 0.03 * sin(PI * share))
	var light := 1.0 - SHADE * (1.0 - share)
	leaf.modulate = Color(light, light, light)
	leaf.visible = share > 0.001


## Everything still: the spread he's on, its neighbours ready, the rest gone.
func _settle() -> void:
	turning = false
	_tween = null
	_to = []
	for s in _leaves:
		for leaf in _leaves[s]:
			leaf.visible = false
	var pair := _pair(sheet, spread)
	for i in pair.size():
		_lay(pair[i], i)
	last = [sheet, spread]
	_prev.disabled = sheet == 0 and spread == 0
	_next.disabled = sheet == sheets() - 1 and spread >= _spreads(sheet) - 1
	# The last page's › can't be pressed: a controller stays on ‹.
	if _next.disabled and _next.has_focus():
		_prev.grab_focus()
	elif _prev.disabled and _prev.has_focus():
		_next.grab_focus()
	var tab := ""
	if sheet > 0 and sheet < sheets() - 1:
		tab = Magazine.text(str(Magazine.pages()[sheet - 1].tab))
	_where.text = tab
	for s in _leaves.keys():
		if absi(s - sheet) > 1:
			for leaf in _leaves[s]:
				leaf.queue_free()
			_leaves.erase(s)
	for s in [sheet + 1, sheet - 1]:
		if s >= 0 and s < sheets():
			_need(s)


# ------------------------------------------------------------------ turning

## One page on (1) or back (-1), the way he reads.
func turn(step: int) -> void:
	if turning or not _leaves.has(sheet) or not await _begin(step):
		return
	_finish(true)


## Straight to a sheet of the magazine: from the contents, L1 and R1.
func go_to(s: int, at := 0) -> void:
	s = clampi(s, 0, sheets() - 1)
	if turning or s == sheet and at == spread or not _leaves.has(sheet):
		return
	if not await _begin(1 if s > sheet or s == sheet and at > spread else -1, s, at):
		return
	_finish(true)


func go_to_page(i: int) -> void:
	if not _just_swiped():
		go_to(i + 1)


func _just_swiped() -> bool:
	return _swiped_at > 0 and Time.get_ticks_msec() - _swiped_at < 100


func open_contents() -> void:
	go_to(1)


## Gets a turn ready to be shown: false when there's no page that way.
func _begin(step: int, s := -1, at := 0) -> bool:
	if s < 0:
		s = sheet
		at = spread + step
		if at < 0:
			s -= 1
		elif at >= _spreads(sheet):
			s += 1
			at = 0
		if s < 0 or s >= sheets():
			return false
	turning = true
	var now := _round
	await _need(s)
	if now != _round or not _leaves.has(s):
		return false
	if at < 0:
		at = _spreads(s) - 1
	_to = [s, clampi(at, 0, _spreads(s) - 1), step]
	# What's turning lies on top of what doesn't move.
	var order := _pair(s, _to[1]) + _pair(sheet, spread) if step > 0 or _two else _pair(sheet, spread) + _pair(s, _to[1])
	for leaf in order:
		if leaf != null:
			_book.move_child(leaf, -1)
	if _two:
		var arriving: Control = _pair(s, _to[1])[0 if step > 0 else 1]
		if arriving != null:
			_book.move_child(arriving, -1)
	_pose(0.0)
	return true


## The turn, `amount` of the way: 0 is the page he's on, 1 the next.
func _pose(amount: float) -> void:
	_amount = amount
	var from := _pair(sheet, spread)
	var to := _pair(_to[0], _to[1])
	var step: int = _to[2]
	if not _two:
		# On: this leaf folds away towards the spine, and the next lies under
		# it. Back: the last one unfolds over this.
		_lay(from[0], 0, 1.0 - amount if step > 0 else 1.0)
		_lay(to[0], 0, 1.0 if step > 0 else amount)
		return
	var leaving := 1 if step > 0 else 0   # the side the page is lifted from
	var landing := 1 - leaving
	_lay(to[leaving], leaving)
	_lay(from[landing], landing)
	_lay(from[leaving], leaving, maxf(1.0 - amount * 2.0, 0.0))
	_lay(to[landing], landing, maxf(amount * 2.0 - 1.0, 0.0))


## Lets the page fall: over to the next (`over`), or back where it was.
func _finish(over: bool) -> void:
	if over:
		Sound.play("ui_tap")
	if AccessSettings.calm:
		_land(over)
		return
	var goal := 1.0 if over else 0.0
	_falls_over = over
	_tween = create_tween()
	_tween.tween_method(_pose, _amount, goal, maxf(TURN * absf(goal - _amount), 0.05)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_callback(_land.bind(over))


func _land(over: bool) -> void:
	if over and not _to.is_empty():
		sheet = _to[0]
		spread = _to[1]
	_settle()


func _stop() -> void:
	if _tween != null:
		_tween.kill()
		_tween = null
	turning = false
	_dragging = false
	_press = Vector2(-1, -1)
	_to = []


# ------------------------------------------------------------------ hands

func _arrow(step: int) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(ARROW, 16)
	b.add_theme_font_size_override("font_size", 12)
	b.text_direction = Control.TEXT_DIRECTION_LTR
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.tooltip_text = tr("Next page") if step > 0 else tr("Previous page")
	b.accessibility_name = b.tooltip_text
	b.pressed.connect(turn.bind(step))
	add_child(b)
	return b


## ‹ and ›, or L2 and R2 on them while a controller is in use.
func _glyphs(_kind := "") -> void:
	var pad := get_node_or_null("/root/PadInput")
	var on: bool = pad != null and pad.uses_buttons() and str(pad.kind) != "keys"
	var left := _next if is_layout_rtl() else _prev
	var right := _prev if is_layout_rtl() else _next
	left.icon = ButtonGlyph.tex(["axis", JOY_AXIS_TRIGGER_LEFT]) if on else null
	right.icon = ButtonGlyph.tex(["axis", JOY_AXIS_TRIGGER_RIGHT]) if on else null
	left.text = "" if on else "‹"
	right.text = "" if on else "›"


## A step on the screen (left -1, right 1) as a step through the pages.
func _reads(step: int) -> int:
	return -step if is_layout_rtl() else step


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or TopPanel.covers(self):
		return
	if event is InputEventJoypadMotion and event.axis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]:
		var was := bool(_pulled.get(event.axis, false))
		_pulled[event.axis] = event.axis_value > (0.3 if was else 0.5)
		if _pulled[event.axis] and not was:
			turn(_reads(-1 if event.axis == JOY_AXIS_TRIGGER_LEFT else 1))
			get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and event.keycode in [KEY_PAGEUP, KEY_PAGEDOWN]:
		turn(1 if event.keycode == KEY_PAGEDOWN else -1)
		get_viewport().set_input_as_handled()
		return
	var step := PadTabs.step(event)
	if step != 0:
		go_to(sheet + _reads(step))
		get_viewport().set_input_as_handled()
		return
	_drag(event)


## The page follows the finger (or the mouse, held down), wherever on it the
## press began: on the paper or on a button of the contents.
func _drag(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press = event.position if _book.get_global_rect().has_point(event.position) else Vector2(-1, -1)
		elif _dragging:
			var dx: float = event.position.x - _press.x
			_dragging = false
			_press = Vector2(-1, -1)
			if not _to.is_empty():
				_finish(absf(dx) >= SWIPE and _reads(-1 if dx > 0.0 else 1) == int(_to[2]))
			_swiped_at = Time.get_ticks_msec()   # what's under the finger hears it let go too: that's no tap
		return
	if not event is InputEventMouseMotion or _press.x < 0.0 or not event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		return
	var by: Vector2 = event.position - _press
	if not _dragging:
		if turning or absf(by.x) < 8.0 or absf(by.x) < absf(by.y) * 1.5:
			return
		_dragging = true
		if not await _begin(_reads(-1 if by.x > 0.0 else 1)):
			_dragging = false
			return
		if not _dragging:   # let go while the page was being made ready
			_finish(true)
			return
	if _to.is_empty() or AccessSettings.calm:
		return
	var way := -signf(by.x) * float(_reads(1)) * float(_to[2])
	_pose(clampf(absf(by.x) / _leaf.x * (0.5 if _two else 1.0), 0.0, 1.0) if way > 0.0 else 0.0)


## A tap on a side of the page turns it; the wheel too, one page a notch.
func _on_book(event: InputEvent) -> void:
	if not event is InputEventMouseButton:
		return
	if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_UP]:
		if Time.get_ticks_msec() - _wheel_at > 200:   # a trackpad sends many
			_wheel_at = Time.get_ticks_msec()
			turn(1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1)
		_book.accept_event()
	elif not event.pressed and event.button_index == MOUSE_BUTTON_LEFT and not turning and not _just_swiped():
		var x: float = event.position.x / maxf(_book.size.x, 1.0)
		if x < EDGE:
			turn(_reads(-1))
		elif x > 1.0 - EDGE:
			turn(_reads(1))


## A controller's one shortcut here: X (F) opens the contents.
func pad_shortcut() -> Array:
	return [Magazine.word("contents"), open_contents]


func pad_first() -> Control:
	return _next if not _next.disabled else _prev


## The button strip.
func prompts() -> Array:
	return [["triggers", tr("Turn")], ["tabs", tr("Pages")], ["ui_fish", Magazine.word("contents")], ["move", tr("Move")], ["ui_accept", tr("Select")], ["ui_cancel", tr("Back")]]
