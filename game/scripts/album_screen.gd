class_name AlbumScreen
extends Control
## The Photo album (issue #952): every picture taken with Take a pic, drawn
## again from its recipe (PhotoAlbum, PhotoCard). ‹ › flip through them; a
## picture can be made a favourite (kept when the album is full), deleted,
## saved or shared again (ShareLink; the game sends nothing). Back goes to
## the Journal, at the fish it was opened from.
##
##   AlbumScreen.open(get_tree(), "sabala")   # at the newest picture of a fish ("" for any)

const SCENE := "res://scenes/album.tscn"

static var fish := ""

var _at := -1
var _card: PhotoCard
var _box: VBoxContainer
var _count: Label
var _note: Label
var _fav: Button


static func open(tree: SceneTree, from_fish: String) -> void:
	fish = from_fish
	tree.change_scene_to_file(SCENE)


func _ready() -> void:
	theme = UiTheme.build()
	var bg := ColorRect.new()
	bg.color = Color("0d1b2a")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	_box = VBoxContainer.new()
	_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_box.add_theme_constant_override("separation", 3)
	scroll.add_child(_box)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 4)
	_box.add_child(top)
	top.add_child(UiParts.back_button(tr("< Journal"), _to_journal))
	var title := UiParts.line(tr("Photo album"), 9, Color("ffd166"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	var save: Dictionary = SaveManager.data
	_at = PhotoAlbum.newest(save, fish)
	if _at < 0:
		_at = PhotoAlbum.newest(save)
	if _at < 0:
		_box.add_child(UiParts.paragraph(tr("No pictures yet. Take one from a fish's page in the Journal, with the camera."), 7, Color("c9dbe4")))
		return
	_card = PhotoCard.new()
	add_child(_card)
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(_card.size)
	holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var sides := _sides()
	_box.add_child(sides)
	sides.add_child(holder)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	column.add_theme_constant_override("separation", 3)
	sides.add_child(column)
	var view := TextureRect.new()
	view.texture = _card.get_texture()
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	view.set_anchors_preset(Control.PRESET_FULL_RECT)
	holder.add_child(view)
	var flip := UiParts.flow_row()
	column.add_child(flip)
	flip.add_child(UiParts.button("‹", func(): _go(-1)))
	_count = UiParts.line("", 8, Color("eef6fa"))
	flip.add_child(_count)
	var on := UiParts.button("›", func(): _go(1))
	on.set_meta("pad_start", true)
	flip.add_child(on)
	var acts := UiParts.flow_row()
	column.add_child(acts)
	_fav = UiParts.button(tr("Favourite"), _toggle_fav)
	acts.add_child(_fav)
	acts.add_child(UiParts.button(tr("Save"), _save))
	acts.add_child(UiParts.button(tr("Share"), _share))
	acts.add_child(UiParts.button(tr("Delete"), _delete))
	_note = UiParts.paragraph("", 7, Color("63c74d"))
	column.add_child(_note)
	column.add_child(UiParts.paragraph(tr("Favourites stay when the album is full; the oldest of the rest makes room."), 7, Color("8b9bb4")))
	_show()


## The picture and its buttons: under it, or beside it on a wide screen.
func _sides() -> BoxContainer:
	var sides := BoxContainer.new()
	sides.add_theme_constant_override("separation", 6)
	sides.vertical = not ScreenFit.landscape(get_viewport_rect().size)
	resized.connect(func(): sides.vertical = not ScreenFit.landscape(size))
	return sides


func _photos() -> Array:
	return PhotoAlbum.list(SaveManager.data)


func _show() -> void:
	var photos := _photos()
	if photos.is_empty():
		get_tree().reload_current_scene()
		return
	_at = clampi(_at, 0, photos.size() - 1)
	var p: Dictionary = photos[_at]
	_card.setup(str(p.fish), p.get("entry", {}), str(p.get("pose", "")), str(p.get("spot", "")))
	_count.text = tr("%d of %d") % [_at + 1, photos.size()]
	_fav.text = ("★ " if bool(p.get("fav", false)) else "☆ ") + tr("Favourite")
	_note.text = ""


func _go(step: int) -> void:
	var n := _photos().size()
	_at = posmod(_at + step, n)
	_show()


func _toggle_fav() -> void:
	PhotoAlbum.toggle_fav(SaveManager.data, _at)
	SaveManager.save_local()
	_show()


func _delete() -> void:
	ConfirmPanel.ask(self, tr("Delete this picture?"), tr("It's gone for good."), tr("Delete"), _delete_now, true)


func _delete_now() -> void:
	PhotoAlbum.remove(SaveManager.data, _at)
	SaveManager.save_local()
	_show()


func _png() -> PackedByteArray:
	return _card.picture().save_png_to_buffer()


func _file_name() -> String:
	return "sinoi-%s-album-%d.png" % [str(_photos()[_at].fish), _at + 1]


func _save() -> void:
	ShareLink.save_picture(_png(), _file_name(), func(note: String): _note.text = note)


func _share() -> void:
	var f := str(_photos()[_at].fish)
	var text := tr("My %s in Sinoi the Fisherman") % tr(str(FishCatalog.entry(f).get("name", f)))
	ShareLink.share_picture(self, _png(), _file_name(), text, func(note: String): _note.text = note)


func go_back() -> bool:
	_to_journal()
	return true


func _to_journal() -> void:
	JournalBack.fish = fish
	get_tree().change_scene_to_file("res://scenes/journal.tscn")
