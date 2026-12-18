class_name FishPopup
extends OverlayPanel
## The fish pop-up (issue #290; Deovandski, 2026-12-05: "Issue #290: Sinoi
## says it!"). Tapping a fish chip (FishChips) opens it: Sinoi pops up with
## a mumble in his Vol. 2 voice (sinoi_lines.json, moments fish_more,
## fish_fewer, fish_none and fish_unknown), and under him a card with the
## fish (its lore teaser once caught), why it's on the chip today (one line
## per weather or season row that names it), today's price at the market
## there, and Journal and Close.
## A fish Sinoi hasn't caught, and his Fish sense doesn't cover, stays "???"
## with its silhouette and no price. Back closes it (OverlayPanel).
##
##   FishPopup.show_for(chip_row, "sanbi", {
##       "save": SaveManager.data,         # needed: the chips pass theirs
##       "place": "Sanbi",                 # the market whose price shows
##       "mark": 1,                         # the tapped chip: 1 more, -1 fewer, 0 none
##       "reasons": [{"icon": tex, "title": "Cloudy today", "mark": 1}],
##       "journal": true,                   # false where leaving the screen would lose something
##       "say": true,                       # false: no mumble (a picture outside the chips, #940)
##   })

const LINES := "res://data/sinoi_lines.json"
const BUBBLE := Color("f3e3b3")
const BUBBLE_EDGE := Color("181425")
const BUBBLE_TEXT := Color("262b44")
const UP := Color("4fd06b")
const DOWN := Color("ff5a5a")
const NONE := Color("8b9bb4")
const W := 164.0    # a little wider than other panels: Sinoi and his bubble share the top

static var _lines := {}

var fish_id := ""
var opts := {}
var said := ""      # Sinoi's line (tests read it)


static func show_for(from: Node, id: String, p_opts: Dictionary) -> FishPopup:
	var p := FishPopup.new()
	p.fish_id = id
	p.opts = p_opts
	p.border = Color("ffd166")
	OverlayPanel.open(p, from)
	return p


## One of Sinoi's lines for `moment`, translated; "" if there are none.
static func mumble(moment: String, rng: RandomNumberGenerator = null) -> String:
	if _lines.is_empty() and FileAccess.file_exists(LINES):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(LINES))
		if parsed is Dictionary:
			_lines = parsed
	var options: Array = _lines.get("lines", {}).get(moment, [])
	if options.is_empty():
		return ""
	var i := rng.randi_range(0, options.size() - 1) if rng != null else randi() % options.size()
	return TranslationServer.translate(str(options[i].get("say", "")))


## The moment for a chip: unknown fish first, then what the tapped row does.
static func moment_for(known: bool, mark: int) -> String:
	if not known:
		return "fish_unknown"
	match mark:
		1:
			return "fish_more"
		-1:
			return "fish_fewer"
	return "fish_none"


func build() -> void:
	super.build()
	_panel.custom_minimum_size.x = W
	var save: Dictionary = opts.get("save", {})
	var known := FishChips._known(save, fish_id)
	var hash_kind := fish_id == "hash"
	var fish := {} if hash_kind else FishCatalog.entry(fish_id)

	# Sinoi and his bubble.
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 0)
	box.add_child(top)
	var sinoi := SinoiReaction.new()
	sinoi.sheet = SinoiReaction.FISHING
	sinoi.tag = "idle"
	sinoi.fit = Vector2(26, 36)
	top.add_child(sinoi)
	said = FishPopup.mumble(FishPopup.moment_for(known, int(opts.get("mark", 1)))) if bool(opts.get("say", true)) else ""
	if said != "":
		top.add_child(_Tail.new())
		top.add_child(_bubble(said))
	else:
		top.visible = false   # no line, no Sinoi: just the card (#940)

	# The fish.
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 4)
	box.add_child(head)
	var pic := TextureRect.new()
	pic.texture = FishCatalog.art("hash_sanbi" if hash_kind else fish_id, 32)
	pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	pic.custom_minimum_size = Vector2(32, 32)
	if not known:
		pic.modulate = Color(0.16, 0.18, 0.3)
	head.add_child(pic)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_child(words)
	var name := "???"
	if known:
		name = tr("Hash fish") if hash_kind else FishCatalog.display_name(fish)
	var title := label(name, 9, Color("ffd166") if known else Color("6fa3c0"), true)
	title.custom_minimum_size = Vector2(W - 48, 0)
	words.add_child(title)
	var region := str(fish.get("region", ""))
	if region != "":
		var where := label(tr("Found around %s") % tr(region), 7, Color("9fc3d6"), true)
		where.custom_minimum_size = Vector2(W - 48, 0)
		words.add_child(where)

	# What it is (or how to find out).
	if not known:
		box.add_child(label(tr("Catch it, or grow Fish sense, to learn more."), 7, Color("c0cbdc"), true))
	elif hash_kind:
		box.add_child(label(tr("Harder fish that bite at night. Some markets pay extra for them."), 7, Color("eef6fa"), true))
	else:
		# The journal's lore teaser (CLAUDE.md, "Nudge the lore"), else how it fights.
		var journal: Dictionary = save.get("journal", {}).get(fish_id, {})
		var about := str(fish.get("lore", fish.get("description", "")))
		if int(journal.get("caught", 0)) > 0 and about != "":
			box.add_child(label(tr(about), 7, Color("eef6fa"), true))
		elif Skills.sensed(save).has(fish_id):
			box.add_child(label(tr("Fish sense: %s") % Skills.describe(fish), 7, Color("63c74d"), true))

	# Why it's on the chip today.
	for r in opts.get("reasons", []):
		box.add_child(_reason(r))

	# Today's price at the market there.
	var place := str(opts.get("place", save.get("location", "")))
	if known and not hash_kind and not fish.is_empty() and Market.buys(place, fish_id):
		var range: Array = fish.get("pearls", [1, 1])
		var lo := Market.price_today(save, {"fish": fish_id, "value": range[0]}, place)
		var hi := Market.price_today(save, {"fish": fish_id, "value": range[range.size() - 1]}, place)
		var line: MoneyText
		if lo == hi:
			line = Money.text(tr("Sells here today: %s"), [lo], 7, Color("ffd166"), false)
		else:
			line = Money.text(tr("Sells here today: %s to %s"), [lo, hi], 7, Color("ffd166"), false)
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		box.add_child(line)

	# Journal and Close.
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 4)
	box.add_child(buttons)
	if bool(opts.get("journal", true)) and not hash_kind:
		var j := Button.new()
		j.text = tr("Journal")
		j.icon = HudIcons.icon("hook")
		j.add_theme_font_size_override("font_size", 8)
		j.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		j.pressed.connect(open_journal)
		buttons.add_child(j)
	var close_button := Button.new()
	close_button.text = tr("Close")
	close_button.add_theme_font_size_override("font_size", 8)
	close_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	close_button.pressed.connect(close)
	buttons.add_child(close_button)


## The Journal, scrolled to this fish; its Back comes back to this screen.
func open_journal() -> void:
	var tree := get_tree()
	var here := tree.current_scene.scene_file_path if tree.current_scene != null else ""
	if here != "":
		JournalBack.scene = here
	JournalBack.fish = fish_id
	tree.change_scene_to_file("res://scenes/journal.tscn")


## Sinoi's speech bubble, as in the fishing scene: cream with a dark edge.
func _bubble(text: String) -> Control:
	var wrap := MarginContainer.new()
	wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wrap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var bubble := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = BUBBLE
	style.border_color = BUBBLE_EDGE
	style.set_border_width_all(1)
	style.content_margin_left = 4
	style.content_margin_right = 4
	style.content_margin_top = 2
	style.content_margin_bottom = 3
	bubble.add_theme_stylebox_override("panel", style)
	wrap.add_child(bubble)
	var l := UiParts.paragraph(text, 7, BUBBLE_TEXT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(W - 62, 0)
	bubble.add_child(l)
	return wrap


## One "why": the weather or season icon, then what it does, coloured.
func _reason(r: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	if r.get("icon") != null:
		var pic := TextureRect.new()
		pic.texture = r.icon
		pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		pic.custom_minimum_size = Vector2(10, 12)
		row.add_child(pic)
	var mark := int(r.get("mark", 0))
	var text := ""
	var color := NONE
	match mark:
		1:
			text = tr("%s: more bite") % str(r.get("title", ""))
			color = UP
		-1:
			text = tr("%s: fewer bite") % str(r.get("title", ""))
			color = DOWN
		_:
			text = tr("%s: none bite") % str(r.get("title", ""))
	var l := label(text, 7, color, true)
	l.custom_minimum_size = Vector2(W - 26, 0)
	row.add_child(l)
	return row


## The bubble's little tail, between Sinoi and the bubble, pointing at him.
## Drawn over the bubble's edge (z 1) so the two join.
class _Tail extends Control:
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(4, 0)
		z_index = 1

	func _draw() -> void:
		var y := roundf(size.y / 2.0)
		# Right to left (Arabic), Sinoi is on the right: mirror it.
		var x := func(v: float) -> float: return size.x - v if is_layout_rtl() else v
		draw_colored_polygon(PackedVector2Array([Vector2(x.call(5.0), y - 4), Vector2(x.call(5.0), y + 4), Vector2(x.call(-1.0), y)]), Color("181425"))
		draw_colored_polygon(PackedVector2Array([Vector2(x.call(5.0), y - 3), Vector2(x.call(5.0), y + 3), Vector2(x.call(1.0), y)]), Color("f3e3b3"))
