class_name PhotoScreen
extends Control
## Take a pic (issue #727): the Journal's camera. A viewfinder shows Sinoi
## with his biggest of a fish (PhotoCard); two reels pick his pose and the
## backdrop (the spot where he caught it first, then the other spots he has
## fished at); the shutter takes it (a white flash, a steady fade with Reduce
## flashing on, the "snap" sound). Then Save keeps the picture and Share
## hands it to the device's share sheet (ShareLink). The game sends nothing.
## Back goes to the Journal, at that fish.
##
##   PhotoScreen.fish = "sabala"
##   get_tree().change_scene_to_file("res://scenes/photo.tscn")

const SCENE := "res://scenes/photo.tscn"

static var fish := ""

var _card: PhotoCard
var _view: TextureRect
var _flash: ColorRect
var _note: Label
var _after: Control
var _scroll: ScrollContainer
var _shutter: Button
var _pose_reel: ReelPicker
var _spot_reel: ReelPicker
var _spots: Array = []
var _png := PackedByteArray()
var _entry := {}


## Opens the camera for `id` (the Journal's 📷).
static func open(tree: SceneTree, id: String) -> void:
	fish = id
	tree.change_scene_to_file(SCENE)


func _ready() -> void:
	theme = UiTheme.build()
	var save: Dictionary = SaveManager.data
	_entry = save.get("journal", {}).get(fish, {})
	var bg := ColorRect.new()
	bg.color = Color("0d1b2a")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var scroll := ScrollContainer.new()
	_scroll = scroll
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 3)
	scroll.add_child(box)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 4)
	box.add_child(top)
	top.add_child(UiParts.back_button(tr("< Journal"), _to_journal))
	var title := UiParts.line(tr("Take a pic"), 9, Color("ffd166"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	if _entry.is_empty() or int(_entry.get("caught", 0)) <= 0:
		box.add_child(UiParts.paragraph(tr("Catch one first: then Sinoi can pose with it."), 7, Color("c9dbe4")))
		return
	# The viewfinder.
	_card = PhotoCard.new()
	add_child(_card)
	# One game pixel to one screen pixel, so the viewfinder is as crisp as the picture.
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(_card.size)
	holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	# The choices under it, or beside it on a wide screen.
	var sides := BoxContainer.new()
	sides.add_theme_constant_override("separation", 6)
	sides.vertical = not ScreenFit.landscape(get_viewport_rect().size)
	resized.connect(func(): sides.vertical = not ScreenFit.landscape(size))
	box.add_child(sides)
	sides.add_child(holder)
	box = VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	box.add_theme_constant_override("separation", 3)
	sides.add_child(box)
	_view = TextureRect.new()
	_view.texture = _card.get_texture()
	_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_view.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	_view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	holder.add_child(_view)
	var corners := _ViewfinderCorners.new()
	corners.set_anchors_preset(Control.PRESET_FULL_RECT)
	holder.add_child(corners)
	_flash = ColorRect.new()
	_flash.color = Color(1, 1, 1, 0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	holder.add_child(_flash)
	# The pose and the backdrop.
	var home := PhotoCard.home_spot(fish, _entry)
	_spots = PhotoCard.spots_for(save, home)
	box.add_child(UiParts.line(tr("Pose"), 7, Color("9fc3d6")))
	_pose_reel = _reel()
	_pose_reel.triggers = true   # L2/R2 turn the pose; the backdrop turns with the d-pad when it has focus
	var pose_cards := []
	for p in PhotoCard.poses():
		pose_cards.append(UiParts.line(tr(str(p.name)), 8, Color("eef6fa")))
	_pose_reel.set_cards(pose_cards, 0)
	box.add_child(_pose_reel)
	box.add_child(UiParts.line(tr("Backdrop"), 7, Color("9fc3d6")))
	_spot_reel = _reel()
	var spot_cards := []
	for s in _spots:
		spot_cards.append(UiParts.line(tr(str(SpotCatalog.spot(s).get("name", s))), 8, Color("eef6fa")))
	_spot_reel.set_cards(spot_cards, 0)
	box.add_child(_spot_reel)
	_pose_reel.picked.connect(func(_i): _retake())
	_spot_reel.picked.connect(func(_i): _retake())
	# The shutter, then Save and Share.
	_shutter = UiParts.button(tr("Take the picture"), _take)
	_shutter.set_meta("pad_start", true)   # a controller starts here
	box.add_child(_shutter)
	Explain.attach(_shutter, tr("Take a pic"), tr("Takes the picture as the viewfinder shows it. Then you can save it, or share it through your device's own share menu. The game sends nothing."), HudIcons.icon("camera"))
	_after = UiParts.flow_row()
	_after.visible = false
	box.add_child(_after)
	_after.add_child(UiParts.button(tr("Save"), _save))
	_after.add_child(UiParts.button(tr("Share"), _share))
	_note = UiParts.paragraph("", 7, Color("63c74d"))
	box.add_child(_note)
	_retake()


func _reel() -> ReelPicker:
	var reel := ReelPicker.new()
	reel.card_height = 18
	reel.animate = not AccessSettings.calm
	return reel


func _pose_id() -> String:
	return str(PhotoCard.poses()[_pose_reel.index].id) if _pose_reel != null else ""


func _spot_id() -> String:
	return str(_spots[_spot_reel.index]) if _spot_reel != null and not _spots.is_empty() else ""


## The viewfinder after a new pose or backdrop: the picture isn't taken yet.
func _retake() -> void:
	_card.setup(fish, _entry, _pose_id(), _spot_id())
	_png = PackedByteArray()
	if _after != null:
		_after.visible = false
		_note.text = ""


func _take() -> void:
	Audio.play("snap")
	# The flash: white and quick, or a steady fade with Reduce flashing on.
	var t := create_tween()
	if AccessSettings.calm:
		_flash.color = Color(1, 1, 1, 0.35)
		t.tween_property(_flash, "color:a", 0.0, 0.6)
	else:
		_flash.color = Color(1, 1, 1, 1)
		t.tween_property(_flash, "color:a", 0.0, 0.25)
	await RenderingServer.frame_post_draw
	_png = _card.picture().save_png_to_buffer()
	_after.visible = true
	var save: Dictionary = SaveManager.data
	Achievements.count(save, "photos_taken")
	PhotoAlbum.add(save, fish, _pose_id(), _spot_id(), _entry)   # into the Photo album (issue #952)
	_note.text = tr("Got it! It's in the Photo album. Save it, or share it.")
	SaveManager.save_local()
	# On a short phone Save and Share come up below the screen: into view.
	await get_tree().process_frame
	await get_tree().process_frame
	if is_inside_tree():
		_scroll.ensure_control_visible(_after)


func _file_name() -> String:
	return "sinoi-%s-%s.png" % [fish, Time.get_datetime_string_from_system(false).replace(":", "").replace("-", "").replace("T", "-")]


func _save() -> void:
	if _png.is_empty():
		return
	ShareLink.save_picture(_png, _file_name(), func(note: String): _note.text = note)


func _share() -> void:
	if _png.is_empty():
		return
	var text := tr("My %s in Sinoi the Fisherman") % tr(str(FishCatalog.entry(fish).get("name", fish)))
	ShareLink.share_picture(self, _png, _file_name(), text, func(note: String): _note.text = note)


func go_back() -> bool:
	_to_journal()
	return true


func _to_journal() -> void:
	JournalBack.fish = fish
	get_tree().change_scene_to_file("res://scenes/journal.tscn")


## The viewfinder's corner marks.
class _ViewfinderCorners:
	extends Control

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size).grow(-3.0)
		var c := Color(1, 1, 1, 0.8)
		var l := 8.0
		for corner in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
			var dx := l if corner.x == r.position.x else -l
			var dy := l if corner.y == r.position.y else -l
			draw_line(corner, corner + Vector2(dx, 0), c, 1.0)
			draw_line(corner, corner + Vector2(0, dy), c, 1.0)
