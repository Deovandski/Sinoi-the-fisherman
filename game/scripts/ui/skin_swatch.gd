class_name SkinSwatch
extends Control
## A little picture of a tailor's skin (#632), beside its button in the shop,
## so the player sees it before paying: the float on the water, the line, the
## frame round a little box, the map's paper, the journal's cover, the home
## sky, the painted boat, the Egua's blanket. Each drawn the way the game
## draws it.
##
##   row.add_child(SkinSwatch.new(style))   # a styles.json entry

const SIZE := Vector2(40, 30)

var _style: Dictionary
var _sheet: Sheet
var _tex: Texture2D


func _init(style := {}) -> void:
	_style = style
	custom_minimum_size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	match str(style.get("kind", "")):
		"bobber", "sky":
			_sheet = Sheet.open("res://assets/placeholder/" + str(style.get("art", "")))
		"boat":
			_tex = BoatPaint.paint(Art.tex("res://assets/placeholder/boats/boat_rowboat_front.png"), str(style.get("paint", "")))
		"map_paper":
			_tex = Art.tex(MapView.ART)
			var modes := {"parchment": 1, "night": 2, "blueprint": 3}
			if modes.has(str(style.get("paper", ""))):
				var m := ShaderMaterial.new()
				m.shader = load("res://shaders/map_paper.gdshader")
				m.set_shader_parameter("paper", modes[str(style.paper)])
				material = m


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, SIZE)
	match str(_style.get("kind", "")):
		"bobber":
			draw_rect(r, FightStage.BOX_WATER)
			if _sheet != null:
				draw_set_transform(Vector2(12, 7), 0.0, Vector2(2, 2))
				_sheet.draw(self, 0, Vector2.ZERO)
				draw_set_transform(Vector2.ZERO)
		"line":
			draw_rect(r, FightStage.BOX_WATER)
			draw_line(Vector2(2, 2), Vector2(24, 18), Color(str(_style.get("color", "c0cbdc"))), 1.0)
			draw_circle(Vector2(24, 19), 2.0, Color("e43b44"))
		"frame":
			var box := Rect2(Vector2(6, 5), SIZE - Vector2(12, 10))
			draw_rect(box, FightStage.BOX_WATER)
			BoxFrame.draw(self, box, str(_style.get("frame", "")))
			if str(_style.get("frame", "")) == "":
				draw_rect(box, Color("6fa3c0"), false, 1.0)
		"map_paper":
			if _tex != null:
				var src := Rect2(_tex.get_size() * Vector2(0.55, 0.42), Vector2(160, 120))
				draw_texture_rect_region(_tex, r, src)
		"journal":
			draw_rect(r, Color(str(_style.get("cover", "0d1b2a"))))
			draw_rect(r.grow(-1), Color(str(_style.get("trim", "3a4466"))), false, 1.0)
			for k in 4:
				draw_line(Vector2(8, 8 + k * 5), Vector2(32, 8 + k * 5), Color(1, 1, 1, 0.35), 1.0)
		"sky":
			if _sheet != null:
				var src := _sheet.frames[0]
				draw_texture_rect_region(_sheet.texture, r, Rect2(src.position + Vector2(60, 170), Vector2(160, 120)))
		"boat":
			draw_rect(r, FightStage.BOX_WATER)
			if _tex != null:
				var s := _tex.get_size()
				var k := minf(36.0 / s.x, 22.0 / s.y)
				draw_texture_rect(_tex, Rect2((SIZE - s * k) / 2.0, s * k), false)
		"egua":
			draw_rect(r, Color("3e8948"))
			var x := 10.0
			var ground := 26.0
			var body := Color("8f8a82")
			draw_rect(Rect2(x, ground - 12, 16, 7), body)
			for lx in [x + 1, x + 4, x + 11, x + 14]:
				draw_rect(Rect2(lx, ground - 5, 2, 5), Color("5f5a52"))
			draw_rect(Rect2(x + 15, ground - 15, 7, 5), body)
			draw_rect(Rect2(x + 19, ground - 14, 1, 1), Color("1b1b1b"))
			var blanket := str(_style.get("blanket", ""))
			if blanket != "":
				draw_rect(Rect2(x + 2, ground - 12, 10, 5), Color(blanket))
				draw_rect(Rect2(x + 2, ground - 8, 10, 1), Color(str(_style.get("trim", "ffffff"))))
	draw_rect(r, Color("3a4466"), false, 1.0)
