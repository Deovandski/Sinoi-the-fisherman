class_name AssetPreview
extends Control
## Draws one AssetCatalog item, animated, scaled to fit (whole pixels when it
## fits, so pixel art stays crisp). Used for the big preview and the small
## tiles in Debug › Assets.
##
##   var preview := AssetPreview.new()
##   preview.item = AssetCatalog.items()[0]
##   preview.variant = 1        # which tag / layer / image to show
##   preview.season = "winter"  # backgrounds in that season (issue #154)
##   preview.night = true       # as the game shows it at night

signal tapped

var item := {}:
	set(value):
		item = value
		variant = 0
		_time = 0.0
		queue_redraw()
var variant := 0:
	set(value):
		var count: int = (item.get("variants", [""]) as Array).size()
		variant = posmod(value, maxi(count, 1))
		_time = 0.0
		queue_redraw()
var backdrop := Color("08121c")
## The season backgrounds are shown in ("spring", "summer", "fall", "winter").
var season := "summer":
	set(value):
		season = value
		queue_redraw()
## Night: drawn with the game's night tint (FishingScene.NIGHT_TINT), as the
## trip shows it until the night art exists (issue #48).
var night := false:
	set(value):
		night = value
		queue_redraw()
var _time := 0.0


var _press_at := Vector2.INF


func _ready() -> void:
	# Pass, so a drag over a tile still scrolls the list it sits in.
	mouse_filter = Control.MOUSE_FILTER_PASS
	clip_contents = true


func variant_name() -> String:
	var variants: Array = item.get("variants", [])
	return str(variants[variant]) if variant < variants.size() else ""


## Frames in the current variant (1 for stills).
func frame_count() -> int:
	if item.get("kind") == "sheet":
		var sheet := Sheet.open(item.path)
		if sheet != null:
			var r: Vector2i = sheet.tags.get(variant_name(), Vector2i(0, sheet.frames.size() - 1))
			return r.y - r.x + 1
	return 1


func _process(delta: float) -> void:
	if is_visible_in_tree() and not item.is_empty():
		_time += delta
		queue_redraw()


## A tap (press and release without moving much) emits `tapped`.
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press_at = event.position
		elif _press_at != Vector2.INF and event.position.distance_to(_press_at) < 6.0:
			_press_at = Vector2.INF
			tapped.emit()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), backdrop)
	if item.is_empty():
		return
	match str(item.kind):
		"sheet":
			_draw_sheet()
		"spot":
			_draw_spot()
		"boat":
			_draw_boat()
		"images":
			var files: Array = item.files
			var tex := _tex(item.path + "/" + str(files[variant]) + ".png")
			if tex != null:
				_blit(tex, _fit(tex.get_size()))


func _draw_sheet() -> void:
	var sheet := Sheet.open(item.path)
	if sheet == null or sheet.frames.is_empty():
		return
	var tag := variant_name()
	var frame := sheet.frame_at(tag, _time) if sheet.has_tag(tag) else int(_time * 8.0) % sheet.frames.size()
	var box := _fit(sheet.size)
	draw_texture_rect_region(sheet.texture, box, sheet.frames[frame], _tint())
	for path in item.get("overlays", []):
		var over := Sheet.open(path)
		if over != null and frame < over.frames.size():
			draw_texture_rect_region(over.texture, Rect2(box.position, over.size * box.size.x / sheet.size.x), over.frames[frame], _tint())


## The whole scene (layers in order, the water looping, clouds drifting), or
## one layer.
func _draw_spot() -> void:
	var data: Dictionary = item.data
	var full := Vector2(float(data.get("size", {}).get("w", 180)), float(data.get("size", {}).get("h", 400)))
	var box := _fit(full)
	var layers: Array = item.layers
	var only := "" if variant == 0 else variant_name()
	for layer in layers:
		if only != "" and layer != only:
			continue
		var path := _spot_layer(str(layer))
		if FileAccess.file_exists(path + ".json"):
			var sheet := Sheet.open(path)
			if sheet != null and not sheet.frames.is_empty():
				var tag: String = sheet.tags.keys()[0] if not sheet.tags.is_empty() else ""
				draw_texture_rect_region(sheet.texture, Rect2(box.position, sheet.size * box.size.x / full.x), sheet.frames[sheet.frame_at(tag, _time)], _tint())
			continue
		var tex := _tex(path + ".png")
		if tex == null:
			continue
		var rect := Rect2(box.position, tex.get_size() * box.size.x / full.x)
		if layer == "clouds":
			# Drift right and wrap, in two pieces so nothing spills past the edge.
			var s := box.size.x / full.x
			var w := float(tex.get_width())
			var h := float(tex.get_height())
			var d := fposmod(_time * 2.5, w)
			draw_texture_rect_region(tex, Rect2(rect.position + Vector2(d * s, 0), Vector2((w - d) * s, h * s)), Rect2(0, 0, w - d, h), _tint())
			draw_texture_rect_region(tex, Rect2(rect.position, Vector2(d * s, h * s)), Rect2(w - d, 0, d, h), _tint())
		else:
			_blit(tex, rect)


func _draw_boat() -> void:
	var data: Dictionary = item.data
	var full := Vector2(float(data.get("size", {}).get("w", 44)), float(data.get("size", {}).get("h", 16)))
	var box := _fit(full)
	var only := "" if variant == 0 else variant_name()
	for part in ["back", "front"]:
		if only != "" and part != only:
			continue
		var tex := _tex("%s_%s.png" % [item.path, part])
		if tex != null:
			_blit(tex, Rect2(box.position, tex.get_size() * box.size.x / full.x))


## A spot layer's file (without extension) for the season: its own if there
## is one, else summer's (the plain one).
func _spot_layer(layer: String) -> String:
	var plain := "%s_%s" % [item.path, layer]
	if season == "" or season == "summer":
		return plain
	var own := "%s_%s_%s" % [item.path, season, layer]
	if FileAccess.file_exists(own + ".json") or ResourceLoader.exists(own + ".png"):
		return own
	return plain


## The colour art is drawn with: white by day, the night tint at night.
func _tint() -> Color:
	return FishingScene.NIGHT_TINT if night else Color.WHITE


## Where art of `art_size` goes: centred, at the biggest whole scale that
## fits, or shrunk to fit when even 1x doesn't.
func _fit(art_size: Vector2) -> Rect2:
	if art_size.x <= 0.0 or art_size.y <= 0.0:
		return Rect2()
	var room := size - Vector2(4, 4)
	var scale_ := minf(room.x / art_size.x, room.y / art_size.y)
	if scale_ >= 1.0:
		scale_ = floorf(scale_)
	var drawn := art_size * scale_
	return Rect2(((size - drawn) / 2.0).floor(), drawn)


func _blit(tex: Texture2D, rect: Rect2) -> void:
	draw_texture_rect(tex, rect, false, _tint())


## Textures are kept here: drawing only queues the work, so a texture loaded
## just for one draw call can be freed before it's drawn (a white box in the
## web build).
static var _textures := {}


func _tex(path: String) -> Texture2D:
	if not _textures.has(path):
		var hers := Art.find(path)   # the illustrator's version first (issue #433)
		_textures[path] = load(hers) as Texture2D if ResourceLoader.exists(hers) else null
	return _textures[path]
