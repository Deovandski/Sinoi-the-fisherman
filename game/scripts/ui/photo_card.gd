class_name PhotoCard
extends SubViewport
## The Journal's photo (issue #727): Sinoi with his biggest of a fish, at the
## spot where he caught it (or another he has fished at), in the night's tint
## when he caught it at night, square, with the
## game's and the series' logos stamped at the top and the catch's stats
## along the bottom. Drawn at data/photo.json's `size` game pixels; the scene
## (the fishing spot's own art, Sinoi's own sprite, the fish's own picture,
## all through FishingScene) is drawn `world_zoom` times bigger. Saved
## `scale` times bigger, crisp, by picture().
##
##   var card := PhotoCard.new()
##   add_child(card)
##   card.setup("sabala", journal_entry, "proud", "forway_docks")
##   await RenderingServer.frame_post_draw
##   var png := card.picture().save_png_to_buffer()
##
## A TextureRect showing card.get_texture() is the viewfinder.

const DATA := "res://data/photo.json"
const TITLE := "res://assets/credits/sinoi_title.png"     # the main menu's (main.gd, #553)
const LOGO := "res://assets/credits/husbandoutworld_logo.png"

static var _data := {}

var fish_id := ""
var entry := {}
var pose_id := ""
var spot_id := ""
var _world: Control
var _scene: FishingScene
var _prop: _FishProp
var _card: VBoxContainer


static func data() -> Dictionary:
	if _data.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA))
		_data = parsed if typeof(parsed) == TYPE_DICTIONARY else {}
	return _data


static func poses() -> Array:
	return data().get("poses", [])


static func pose(id: String) -> Dictionary:
	for p in poses():
		if str(p.id) == id:
			return p
	return poses()[0] if not poses().is_empty() else {"id": "proud", "tag": "catch"}


## True when Sinoi holds a fish this long up; false when he stands beside it.
static func holds(cm: float) -> bool:
	return cm <= float(data().get("hold_cm", 60))


## How tall a fish this long stands beside him, in the scene's pixels.
static func stand_px(cm: float) -> float:
	return cm / float(data().get("sinoi_cm", 170)) * float(data().get("sinoi_px", 35))


## The spot the biggest one was caught at, else the first spot of its place,
## else the fish's own region's (older catches didn't say).
static func home_spot(fish_id: String, e: Dictionary) -> String:
	var big: Dictionary = e.get("biggest", {})
	if str(big.get("spot", "")) != "":
		return str(big.spot)
	for f in Travel.fishing(str(big.get("place", ""))):
		if str(f.get("spot", "")) != "":
			return str(f.spot)
	return SpotCatalog.for_region(str(FishCatalog.entry(fish_id).get("region", "")))


## The spots Sinoi has fished at (the catch log's and the Journal's places),
## `first` first: where the picture can be taken.
static func spots_for(save: Dictionary, first: String) -> Array:
	var places := {}
	for c in save.get("catches", []):
		if typeof(c) == TYPE_DICTIONARY and str(c.get("place", "")) != "":
			places[str(c.place)] = true
			if str(c.get("spot", "")) != "":
				places["spot:" + str(c.spot)] = true
	for id in save.get("journal", {}):
		var big: Dictionary = save.journal[id].get("biggest", {})
		if str(big.get("place", "")) != "":
			places[str(big.place)] = true
		if str(big.get("spot", "")) != "":
			places["spot:" + str(big.spot)] = true
	var out := [first]
	for key in places:
		var ids := []
		if str(key).begins_with("spot:"):
			ids = [str(key).trim_prefix("spot:")]
		else:
			for f in Travel.fishing(str(key)):
				ids.append(str(f.get("spot", "")))
		for s in ids:
			if s != "" and not out.has(s) and not SpotCatalog.spot(s).is_empty() and str(SpotCatalog.spot(s).id) == s:
				out.append(s)
	return out


## The fish's picture for the photo: the shiny or the crowned one when the
## biggest was.
static func art_id(fish_id: String, e: Dictionary) -> String:
	var big: Dictionary = e.get("biggest", {})
	if bool(big.get("shiny", false)):
		return fish_id + FishCatalog.SHINY_SUFFIX
	if bool(big.get("legend", false)):
		return fish_id + FishCatalog.LEGEND_SUFFIX
	return fish_id


## The photo's record line: what makes this catch one to show.
static func records(e: Dictionary) -> Array:
	var big: Dictionary = e.get("biggest", {})
	var out := []
	if bool(big.get("legend", false)):
		out.append(TranslationServer.translate("A legend!"))
	if bool(big.get("shiny", false)):
		out.append(TranslationServer.translate("Shiny!"))
	if int(e.get("caught", 0)) <= 1:
		out.append(TranslationServer.translate("His first one ever!"))
	else:
		out.append(TranslationServer.translate("His biggest yet"))
	if bool(big.get("night", false)):
		out.append(TranslationServer.translate("Caught at night"))
	return out


func _init() -> void:
	var px := int(data().get("size", 180))
	size = Vector2i(px, px)
	transparent_bg = false
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST


func setup(fish: String, e: Dictionary, pose_name: String, spot: String) -> void:
	fish_id = fish
	entry = e
	pose_id = pose_name
	spot_id = spot
	for c in get_children():
		c.queue_free()
	var px := float(size.x)
	var zoom := float(data().get("world_zoom", 2))
	var cm := float(e.get("biggest_cm", 0.0))
	var big: Dictionary = e.get("biggest", {})
	var day := int(big.get("day", e.get("first_day", 1)))
	# The scene, drawn bigger.
	_world = Control.new()
	_world.layout_direction = Control.LAYOUT_DIRECTION_LTR   # a picture: never mirrored in Arabic
	_world.size = Vector2(px, px) / zoom
	_world.scale = Vector2(zoom, zoom)
	_world.clip_contents = true
	add_child(_world)
	_scene = FishingScene.new()
	_scene.size = _world.size
	_scene.holds_rod = false
	_scene.show_name = false
	_scene.switchable = false
	_scene.season = Seasons.of(day)
	var feet := floorf(_world.size.y * float(data().get("feet", 0.68)))
	_scene.stand_at = feet
	var held := holds(cm)
	_scene.sinoi_x = floorf(_world.size.x * (0.5 if held else 0.34))
	_world.add_child(_scene)
	_scene.position = Vector2.ZERO   # set again once inside: a size set outside the tree is mirrored in Arabic
	_scene.size = _world.size
	_scene.set_spot(spot)
	# Caught at night: the scene in the night's moonlight green, as on the trip.
	if bool(big.get("night", false)):
		_world.modulate = FishingScene.NIGHT_TINT
	var art := FishCatalog.art(art_id(fish, e), 32)
	var p := pose(pose_name)
	var in_hands: bool = held and str(p.get("tag", "")) == "catch"
	_scene.pose.call_deferred(str(p.get("tag", "catch")), art if in_hands else null)
	_prop = _FishProp.new()
	_prop.size = _world.size
	_prop.art = art
	_prop.mode = "" if in_hands else ("ground" if held else "stand")
	_prop.feet = Vector2(_scene.sinoi_x, feet)
	_prop.tall = stand_px(cm)
	_world.add_child(_prop)
	_prop.position = Vector2.ZERO
	_prop.size = _world.size
	# The logos, stamped at the top.
	var title := _logo(TITLE, Vector2(px * 0.47, px * 0.2))
	title.position = Vector2(3, 2)
	var series := _logo(LOGO, Vector2(px * 0.27, px * 0.18))
	series.position = Vector2(px - series.size.x - 3, 3)
	# The stats along the bottom.
	var back := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.11, 0.17, 0.85)
	style.set_content_margin_all(3)
	back.add_theme_stylebox_override("panel", style)
	back.custom_minimum_size.x = px
	add_child(back)
	# Kept on the bottom edge as it finds its height (a long language wraps).
	back.resized.connect(func(): back.position = Vector2(0, px - back.size.y))
	_card = VBoxContainer.new()
	_card.add_theme_constant_override("separation", 0)
	back.add_child(_card)
	var names: Array = FishCatalog.rewards().get("quality_names", ["Normal"])
	var quality := tr(str(names[clampi(int(e.get("biggest_quality", 0)), 0, names.size() - 1)]))
	var where := tr(str(SpotCatalog.spot(spot).get("name", "")))
	_card.add_child(_line(tr(str(FishCatalog.entry(fish).get("name", fish))), 9, Color("ffd166")))
	_card.add_child(_line(tr("%.1f cm · %s") % [cm, quality], 7, Color("eef6fa")))
	var when := VrakiDate.text(day) if big.has("day") else ""
	if where != "" or when != "":
		_card.add_child(_line(_joined([where, when]), 7, Color("c9dbe4")))
	_card.add_child(_line(_joined(records(e)), 7, Color("63c74d")))


## Pieces on one line with dots between, each in its own direction (an
## Arabic date with a Latin "A.G." stays in reading order beside a place).
static func _joined(parts: Array) -> String:
	var out := []
	for p in parts:
		if str(p) != "":
			out.append("\u2068%s\u2069" % p)
	return " · ".join(out)


func _logo(path: String, box: Vector2) -> TextureRect:
	var r := TextureRect.new()
	r.texture = load(path)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR   # big art shrunk: smooth
	r.size = box
	add_child(r)
	return r


func _line(text: String, font_size: int, color: Color) -> Label:
	var l := UiParts.line(text, font_size, color)
	l.custom_minimum_size.x = float(size.x) - 6.0
	return l


## The picture, `scale` times bigger, crisp. Call after a frame has drawn
## (await RenderingServer.frame_post_draw).
func picture() -> Image:
	var img: Image = null if DisplayServer.get_name() == "headless" else get_texture().get_image()
	if img == null:   # no renderer (headless): an empty picture
		img = Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	var k := int(data().get("scale", 6))
	img.resize(img.get_width() * k, img.get_height() * k, Image.INTERPOLATE_NEAREST)
	return img


## The fish beside him (standing on its tail, to scale) or at his feet.
class _FishProp:
	extends Control
	var art: Texture2D
	var mode := ""        # "stand", "ground" or "" (in his hands: the scene draws it)
	var feet := Vector2.ZERO
	var tall := 32.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		if art == null or mode == "":
			return
		var s := art.get_size()
		if mode == "ground":
			draw_texture_rect(art, Rect2(feet + Vector2(6, -s.y * 0.45), s * 0.6), false)
			return
		# Standing on its tail beside him: the picture turned a quarter, to scale.
		var k := maxf(tall / s.x, 0.5)
		var w := s.x * k
		var h := s.y * k
		draw_set_transform(feet + Vector2(8.0 + h / 2.0, 2.0 - w / 2.0), -PI / 2.0, Vector2(k, k))
		draw_texture(art, -s / 2.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
