class_name TownZoom
extends Control
## The way into his town and out of it (white paper chapter 9, "Into the town
## and out"; Deovandski, 2026-12-26: "it makes more sense to do a zoom in
## instead, and then pop in the new image … that navigation into and out that
## could be the zoom in, zoom out"). The world map flies at the town while the
## town's picture comes into view on its spot, and lands exactly where the city
## view (CityView) has it; then the pins and the card show. Out plays backwards.
##
## The curve and the time are The Lenders of Vraki's (its MapView.fly), so both
## games move the same way: a smoothstep over a zoom counted in doublings.
##
## Only a picture on the way: PlayMap is already in the town (or out of it)
## when it starts, so a press ends it early and nothing waits for it. PlayMap's
## _process() puts the map back where it rests with lift(), lays the screen
## out, then calls fly().

const TIME := 0.55
## How wide the town's picture lies on the map at zoom 1: about its marker.
const ON_MAP := 16.0
## The picture's width on the screen as it begins to show, and is there.
const SHOWS := Vector2(28.0, 110.0)
const SLOWEST := 1.0 / 20.0         # a slow frame (the picture loading) doesn't skip the way
const LAND := 0.16                  # the pins and the card, once it's there

var flying := false
var into := true
var _map: MapView
var _city: CityView
var _t := 0.0
var _land := 0.0
var _from := {}                     # going in: where the town was on the screen, and the map's zoom
var _rest := {}                     # the map as it is when nothing flies
var _corner := Vector2.ZERO         # the city view's corner and middle on the screen…
var _middle := Vector2.ZERO
var _aim := Vector2.ZERO            # …and the picture's point in that middle
var _beyond: ColorRect
var _picture: TextureRect
var _filter := CanvasItem.TEXTURE_FILTER_NEAREST   # the city view's own


func _init() -> void:
	clip_contents = true
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_beyond = ColorRect.new()
	_beyond.color = CityView.BEYOND
	_beyond.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_picture = TextureRect.new()
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_SCALE
	for c in [_beyond, _picture]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(c)


## Where the town he's in is on the screen, and how close the map is: what
## going in starts from.
static func seen(map: MapView) -> Dictionary:
	return {"at": map.global_position + map.screen_pos(map.here), "zoom": map.zoom}


func start(map: MapView, city: CityView, inward: bool, from := {}) -> void:
	stop()
	_map = map
	_city = city
	if AccessSettings.calm or city.picture().texture == null:
		return   # Reduce flashing and motion: the one screen, then the other
	into = inward
	_from = from
	_map.settle()
	_t = 0.0
	flying = true
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP   # a finger or a click ends it
	var theirs := city.picture()
	_picture.texture = theirs.texture
	_picture.size = theirs.size
	_picture.material = theirs.material.duplicate()
	_filter = theirs.texture_filter
	_city.modulate.a = 0.0 if into else 1.0
	_look()


## Ends it where it was going.
func stop() -> void:
	if flying:
		lift()
		flying = false
		_t = 0.0
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_city.modulate.a = 1.0
		_land = LAND if into else 0.0
		visible = into
		_stand(1.0)
	else:
		_land = 0.0
		visible = false


## How much of the map's strip is there: it goes as he goes in, and comes back
## with the map.
func strip() -> float:
	var t := smoothstep(0.0, 1.0, _t)
	return 1.0 if not flying else 1.0 - t if into else t


## The map back where it rests, so the screen is laid out and moved from there.
func lift() -> void:
	if _rest.is_empty():
		return
	_map.held = false
	_map.zoom = _rest.zoom
	_map.offset = _rest.offset
	_map.queue_redraw()
	_rest = {}


## The next moment of it.
func fly(delta: float) -> void:
	if flying:
		_t += minf(delta, SLOWEST) / TIME
		if _t >= 1.0:
			stop()
	elif _land > 0.0:
		_land -= delta
		if _land <= 0.0:
			visible = false
	if not visible:
		return
	if into:
		_look()
	if flying:
		_put()
	else:
		_stand(clampf(_land / LAND, 0.0, 1.0))


## Where the picture is in the city view: it may still be moving to the pin.
func _look() -> void:
	_corner = _city.global_position
	_middle = _corner + _city.room().get_center()
	_aim = _city.corner() + _city.room().get_center()


## 0 is the map, 1 the town.
func _put() -> void:
	var q := smoothstep(0.0, 1.0, _t if into else 1.0 - _t)
	var away := _from if into else seen(_map)
	var close := _picture.size.x / ON_MAP   # the picture at its own size
	var zoom := exp(lerpf(log(float(away.zoom)), log(close), q))
	# In the middle early on, while the picture is small: it comes from there,
	# not from the side of the screen the town is on.
	var at := (away.at as Vector2).lerp(_middle, 1.0 - pow(1.0 - q, 3.0))
	_rest = {"zoom": _map.zoom, "offset": _map.offset}
	var spot := _map.map_pos(_map.here)
	_map.zoom = zoom
	var offset := at - _map.global_position - spot * zoom
	# Never past the map's edges, but for what already was as it starts (pulled
	# down from under his cards, MapView.top_room).
	var before := (away.at as Vector2) - _map.global_position - spot * float(away.zoom)
	var past := before - _inside(before, float(away.zoom))
	offset = _inside(offset, zoom) + past * (1.0 - smoothstep(0.0, 0.25, q))
	_map.offset = offset.round()
	at = _map.global_position + offset + spot * zoom
	_map.held = true
	_map.queue_redraw()
	global_position = _map.global_position
	size = _map.size
	var k := zoom / close
	_picture.scale = Vector2(k, k)
	# Its own look once a dot of it is a dot of the screen; smooth while it's smaller.
	_picture.texture_filter = _filter if k * get_viewport_transform().get_scale().x >= 1.0 else CanvasItem.TEXTURE_FILTER_LINEAR
	_picture.global_position = at - _aim * k
	_picture.modulate.a = smoothstep(SHOWS.x, SHOWS.y, _picture.size.x * k)
	(_picture.material as ShaderMaterial).set_shader_parameter("soft", 1.0 - smoothstep(0.55, 1.0, q))
	_beyond.modulate.a = smoothstep(0.75, 1.0, q)
	modulate.a = 1.0


## The map's corner kept where the map fills the view.
func _inside(offset: Vector2, zoom: float) -> Vector2:
	var spare := _map.size - _map.map_size() * zoom
	return offset.clamp(spare.min(Vector2.ZERO), spare.max(Vector2.ZERO))


## Landed: over the city view, exactly on its picture, fading off it.
func _stand(alpha: float) -> void:
	if not visible:
		return
	_look()
	global_position = _corner
	size = _city.size
	_picture.scale = Vector2.ONE
	_picture.texture_filter = _filter
	_picture.position = -_city.corner().round()
	_picture.modulate.a = 1.0
	(_picture.material as ShaderMaterial).set_shader_parameter("soft", 0.0)
	_beyond.modulate.a = 1.0
	modulate.a = alpha


func _gui_input(event: InputEvent) -> void:
	if flying and event is InputEventMouseButton and event.pressed:
		stop()
		accept_event()
