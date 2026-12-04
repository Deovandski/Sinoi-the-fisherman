extends Control
## Debug › Inns: where they are (issue #261; Deovandski, 2026-12-04, on #128:
## "have a debug menu that lists all inns and when I click it it shows on the
## world map"). Every town's inns by tier, with the lore's name or {to-do},
## then every road inn by road and circle (RoadNights). Pressing one moves the
## map to it, with a marker (and the road, for a road inn).

var _map: MapView
var _said: Label


func _ready() -> void:
	theme = UiTheme.build()
	var bg := ColorRect.new()
	bg.color = Color("0d1b2a")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var top := HBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 2
	top.offset_right = -2
	top.offset_top = 2
	top.offset_bottom = 15
	top.add_theme_constant_override("separation", 6)
	add_child(top)
	top.add_child(UiParts.back_button(tr("< Back"), func(): get_tree().change_scene_to_file("res://scenes/debug.tscn")))
	var title := Label.new()
	title.text = tr("Inns: where they are")
	title.add_theme_font_size_override("font_size", 9)
	title.add_theme_color_override("font_color", Color("f3e3b3"))
	top.add_child(title)

	_map = MapView.new()
	_map.anchor_right = 1.0
	_map.anchor_bottom = 0.5
	_map.offset_top = 18
	add_child(_map)
	_map.texture = load(MapView.ART)
	_map.here = ""

	_said = UiParts.small_label(Color("ffd166"))
	_said.anchor_top = 0.5
	_said.anchor_right = 1.0
	_said.anchor_bottom = 0.5
	_said.offset_left = 3
	_said.offset_right = -3
	_said.offset_top = 1
	_said.offset_bottom = 11
	_said.clip_text = true
	_said.text = tr("Press an inn to see it on the map.")
	add_child(_said)

	var scroll := ScrollContainer.new()
	scroll.anchor_top = 0.5
	scroll.anchor_right = 1.0
	scroll.anchor_bottom = 1.0
	scroll.offset_top = 12
	scroll.offset_left = 2
	scroll.offset_right = -2
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 1)
	scroll.add_child(list)

	_center_on_home.call_deferred()
	list.add_child(_heading(tr("In town")))
	for p in Travel.places():
		var place := str(p.id)
		for t in Inn.tiers_at(place):
			var lore := Inn.lore_name(place, str(t.id))
			if lore == "":
				continue
			var text := "%s · %s: %s" % [tr(str(p.get("name", place))), tr(str(t.name)), lore if lore == Inn.TODO else tr(lore)]
			list.add_child(_entry(text, lore == Inn.TODO, func(): _show_town(place, text)))
	list.add_child(_heading(tr("On the road")))
	for r in RoadNights.all():
		var road := "%s–%s" % [tr(str(Travel.place(str(r.from)).get("name", r.from))), tr(str(Travel.place(str(r.to)).get("name", r.to)))]
		var text := tr("%s, circle %d: %s") % [road, int(r.k) + 1, tr(str(Inn.tier(str(r.tier)).name))]
		if r.main:
			text += " · " + tr("main road")
		var at: Dictionary = r
		list.add_child(_entry(text, false, func(): _show_road(at, text)))


## Starts over Sanbi (no marker), not the map's corner.
func _center_on_home() -> void:
	var p := Travel.place(Inn.home())
	_map.zoom = 1.0
	_map.offset = (_map.size / 2.0 - Vector2(float(p.get("x", 0.5)), float(p.get("y", 0.5))) * _map.map_size()).round()
	_map._clamp()
	_map.queue_redraw()


func _heading(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 8)
	l.add_theme_color_override("font_color", Color("9fc3d6"))
	return l


func _entry(text: String, todo: bool, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.clip_text = true
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 7)
	b.custom_minimum_size = Vector2(0, 13)
	if todo:
		b.add_theme_color_override("font_color", Color("e4a672"))
	b.pressed.connect(on_press)
	return b


func _show_town(place: String, text: String) -> void:
	var p := Travel.place(place)
	_map.trip = {}
	_focus(Vector2(float(p.get("x", 0)), float(p.get("y", 0))), text)


## A road inn sits at circle k of its road: the road's n circles spread
## evenly between its two towns, as the journey walks them.
func _show_road(r: Dictionary, text: String) -> void:
	var n := int(Travel.find(str(r.from), str(r.to)).get("circles", 0))
	for route in Travel.routes():
		if str(route.from) == str(r.from) and str(route.to) == str(r.to):
			n = int(route.circles)
	_map.trip = {"from": str(r.from), "to": str(r.to), "circles": n, "legs": [{"from": str(r.from), "to": str(r.to), "circles": n}]}
	_focus(where_on_road(str(r.from), str(r.to), int(r.k), n), text)


## Where circle `k` (0-based) of the road from `a` to `b`, `n` circles long,
## is on the map (fractions).
static func where_on_road(a: String, b: String, k: int, n: int) -> Vector2:
	var pts := Travel.path(a, b)
	if pts.size() < 2:
		var pa := Travel.place(a)
		var pb := Travel.place(b)
		pts = [Vector2(float(pa.get("x", 0)), float(pa.get("y", 0))), Vector2(float(pb.get("x", 0)), float(pb.get("y", 0)))]
	var total := 0.0
	for i in range(1, pts.size()):
		total += pts[i - 1].distance_to(pts[i])
	var want := total * float(k + 1) / (n + 1)
	for i in range(1, pts.size()):
		var d := pts[i - 1].distance_to(pts[i])
		if want <= d:
			return pts[i - 1].lerp(pts[i], want / maxf(d, 0.00001))
		want -= d
	return pts[pts.size() - 1]


func _focus(p: Vector2, text: String) -> void:
	_said.text = text
	_map.traveller = p
	_map.zoom = 1.0
	_map.offset = (_map.size / 2.0 - p * _map.map_size()).round()
	_map._clamp()
	_map.queue_redraw()
