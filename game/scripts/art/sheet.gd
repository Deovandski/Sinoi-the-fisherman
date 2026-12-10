class_name Sheet
extends RefCounted
## A sprite sheet exported the way docs/art/illustrator-brief.md asks: a PNG
## with one row per Aseprite tag, plus Aseprite's JSON (Array) data. Gives
## the frames, their timings, the tags and the slices (1 x 1 slices mark points
## the game needs per frame, such as Sinoi's rod tip).
##
##   var sinoi := Sheet.open("res://assets/placeholder/characters/sinoi")
##   var frame := sinoi.frame_at("reel", seconds)          # loops
##   sinoi.draw(canvas, frame, Vector2(10, 20))
##   var tip := sinoi.slice("rod_tip", frame)              # Vector2, or (-1, -1)
##
## The placeholders from tools/mock_art.py and the illustrator's exports have
## the same shape, so final art drops in with no code changes.

static var _cache := {}

var texture: Texture2D
var frames: Array[Rect2] = []
var durations: Array[float] = []      # seconds
var tags := {}                        # name -> Vector2i(from, to)
var slices := {}                      # name -> {frame: Vector2}
var meta := {}
var size := Vector2.ZERO              # one frame


## `path` without extension: reads path.json and path.png. Cached.
static func open(path: String) -> Sheet:
	path = Art.find(path)   # the illustrator's sheet first (issue #433)
	if _cache.has(path):
		return _cache[path]
	var sheet := Sheet.new()
	var file := FileAccess.open(path + ".json", FileAccess.READ)
	if file == null:
		push_error("Sheet: can't open %s.json" % path)
		return null
	var data: Variant = JSON.parse_string(file.get_as_text())
	if typeof(data) != TYPE_DICTIONARY:
		push_error("Sheet: %s.json isn't Aseprite JSON" % path)
		return null
	sheet.texture = load(path + ".png")
	for f in data.get("frames", []):
		var r: Dictionary = f.frame
		sheet.frames.append(Rect2(r.x, r.y, r.w, r.h))
		sheet.durations.append(maxf(float(f.get("duration", 100)), 1.0) / 1000.0)
	sheet.meta = data.get("meta", {})
	for t in sheet.meta.get("frameTags", []):
		sheet.tags[str(t.name)] = Vector2i(int(t.from), int(t.to))
	for s in sheet.meta.get("slices", []):
		var keys := {}
		for k in s.get("keys", []):
			keys[int(k.frame)] = Vector2(float(k.bounds.x), float(k.bounds.y))
		sheet.slices[str(s.name)] = keys
	if not sheet.frames.is_empty():
		sheet.size = sheet.frames[0].size
	_cache[path] = sheet
	return sheet


func has_tag(tag: String) -> bool:
	return tags.has(tag)


## How long one pass of `tag` takes, in seconds.
func length(tag: String) -> float:
	var range_: Vector2i = tags.get(tag, Vector2i(0, 0))
	var total := 0.0
	for i in range(range_.x, range_.y + 1):
		total += durations[i]
	return total


## The frame of `tag` at `t` seconds since it started: looping, or holding the
## last frame when `loop` is false.
func frame_at(tag: String, t: float, loop := true) -> int:
	var range_: Vector2i = tags.get(tag, Vector2i(0, 0))
	var total := length(tag)
	if total <= 0.0:
		return range_.x
	t = fposmod(t, total) if loop else minf(t, total - 0.0001)
	for i in range(range_.x, range_.y + 1):
		t -= durations[i]
		if t < 0.0:
			return i
	return range_.y


## The point a slice marks on `frame` (the latest key at or before it), in
## frame coordinates; (-1, -1) if the slice has no key yet.
func slice(slice_name: String, frame: int) -> Vector2:
	var keys: Dictionary = slices.get(slice_name, {})
	var best := -1
	for k in keys:
		if k <= frame and k > best:
			best = k
	return keys[best] if best >= 0 else Vector2(-1, -1)


func draw(canvas: CanvasItem, frame: int, at: Vector2, tint := Color.WHITE) -> void:
	if texture == null or frame < 0 or frame >= frames.size():
		return
	canvas.draw_texture_rect_region(texture, Rect2(at.round(), size), frames[frame], tint)


## Like draw(), but only the part of the frame inside `clip` (canvas pixels):
## a sprite in a small card without spilling over its edge (issue #216).
func draw_clipped(canvas: CanvasItem, frame: int, at: Vector2, clip: Rect2) -> void:
	if texture == null or frame < 0 or frame >= frames.size():
		return
	var dest := Rect2(at.round(), size).intersection(clip)
	if dest.size.x <= 0 or dest.size.y <= 0:
		return
	var src: Rect2 = frames[frame]
	src = Rect2(src.position + dest.position - at.round(), dest.size)
	canvas.draw_texture_rect_region(texture, dest, src)
