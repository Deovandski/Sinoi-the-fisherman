class_name HowToPlayPanel
extends OverlayPanel
## A mini-game's lesson again, in the middle of a fight (issue #1064;
## Deovandski, 2026-12-24: "Yes, a "How to play" button in the paused menu"):
## its name, the lesson (ModePreview, played with whatever the player has in
## hand) and its rules in words. Settings offers it while a fight waits behind
## it; closing it goes back to the fight.
##
##   HowToPlayPanel.show_for(from, HowToPlayPanel.stage(get_tree()))

## The picture's side: a phone's width, less on a short screen.
const PICTURE := 132.0
const LEAST_PICTURE := 84.0

var fight: FightStage
var preview: ModePreview
var _holder: Control


## The fight that's on, if there is one with a mini-game in its box.
static func stage(tree: SceneTree) -> FightStage:
	for n in tree.get_nodes_in_group("fight_stage"):
		if n is FightStage and n.mode != null and n.is_visible_in_tree() and not n.is_queued_for_deletion():
			return n
	return null


static func show_for(from: Node, on: FightStage) -> HowToPlayPanel:
	var p := HowToPlayPanel.new()
	p.fight = on
	p.border = Color("ffd166")
	OverlayPanel.open(p, from)
	return p


func build() -> void:
	super.build()
	var words := fight.how_to_play()
	var head := HBoxContainer.new()
	var title := UiParts.line(str(words.get("name", "")), 10, Color("ffd166"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var x := Button.new()
	x.text = "X"
	x.tooltip_text = tr("Close")
	x.add_theme_font_size_override("font_size", 7)
	x.custom_minimum_size = Vector2(12, 11)
	x.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	x.pressed.connect(close)
	x.add_to_group("close_button")
	head.add_child(x)
	pin_header(head)
	# Upright: the lesson over the words. A wide screen has room beside it.
	var screen := get_viewport_rect().size
	var wide := ScreenFit.landscape(screen)
	var row: BoxContainer = HBoxContainer.new() if wide else VBoxContainer.new()
	row.add_theme_constant_override("separation", 8 if wide else 4)
	box.add_child(row)
	_holder = Control.new()
	_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	row.add_child(_holder)
	preview = ModePreview.new()
	_holder.add_child(preview)
	_fit()
	fight.dress(preview)
	preview.show_mode(fight.mode, fight.pad_side())
	var hint := UiParts.paragraph(str(words.get("hint", "")), 7, Color("c0cbdc"))
	hint.custom_minimum_size.x = WIDTH - 12.0
	hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(hint)


func _process(_delta: float) -> void:
	if not is_instance_valid(fight) or fight.mode == null:
		close()
		return
	_fit()   # a finger under a follow game's picture takes more room than a mouse


## The picture, and the room under it for the hands.
func _fit() -> void:
	var room := get_viewport_rect().size.y - 46.0   # the header and the panel's edges
	var side := maxf(ModePreview.fits(fight.mode, PICTURE, room, fight.pad_side()), LEAST_PICTURE)
	var strip := ModePreview.beside(fight.mode, side)
	preview.position.x = strip.x
	var want := Vector2(side + strip.x + strip.y, side + ModePreview.below(fight.mode, side, fight.pad_side()))
	if _holder.custom_minimum_size != want:
		_holder.custom_minimum_size = want
		preview.size = Vector2(side, side)
