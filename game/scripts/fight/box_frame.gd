class_name BoxFrame
## A frame round the fight box (#632, a tailor's skin; Deovandski picked "a
## frame round the fight box" from #628's proposals), matching the button
## styles: driftwood planks, a twisted rope with brass knots, pink coral, or
## riveted steel. Drawn just outside the box, so the box's look never tints
## it and no mini-game plays any differently.
##
##   BoxFrame.draw(canvas, box_rect, "rope")   # "" draws nothing

const WIDTH := 2.0   # with its outline, 3 px: clear of the arrows under the box (3 px down)


static func draw(canvas: CanvasItem, box: Rect2, style: String) -> void:
	if style == "":
		return
	var r := box.grow(WIDTH)
	var edge := Color("181425")
	match style:
		"wood":
			_band(canvas, box, Color("8a563a"), edge)
			var grain := Color("6a3e2a")
			var x := r.position.x + 4.0
			while x < r.end.x - 4.0:
				canvas.draw_line(Vector2(x, r.position.y + 1), Vector2(x + 3, r.position.y + 1), grain, 1.0)
				canvas.draw_line(Vector2(x + 5, r.end.y - 2), Vector2(x + 8, r.end.y - 2), grain, 1.0)
				x += 11.0
			_corners(canvas, r, Color("3a2e2e"))
		"rope":
			_band(canvas, box, Color("182e48"), edge)
			var a := Color("d6b070")
			var b := Color("8a6a40")
			var i := 0
			var x := r.position.x + 1.0
			while x < r.end.x - 1.0:
				canvas.draw_rect(Rect2(x, r.position.y + 1, 1, 1), a if i % 2 else b)
				canvas.draw_rect(Rect2(x, r.end.y - 2, 1, 1), a if i % 2 else b)
				x += 1.0
				i += 1
			var y := r.position.y + 1.0
			i = 0
			while y < r.end.y - 1.0:
				canvas.draw_rect(Rect2(r.position.x + 1, y, 1, 1), b if i % 2 else a)
				canvas.draw_rect(Rect2(r.end.x - 2, y, 1, 1), b if i % 2 else a)
				y += 1.0
				i += 1
			_corners(canvas, r, Color("ffd166"))
		"coral":
			_band(canvas, box, Color("d66e78"), edge)
			var light := Color("f6aaaa")
			var x := r.position.x + 3.0
			while x < r.end.x - 3.0:
				canvas.draw_rect(Rect2(x, r.position.y + 1, 1, 1), light)
				canvas.draw_rect(Rect2(x + 2, r.end.y - 2, 1, 1), light)
				x += 5.0
			var y := r.position.y + 3.0
			while y < r.end.y - 3.0:
				canvas.draw_rect(Rect2(r.position.x + 1, y, 1, 1), light)
				canvas.draw_rect(Rect2(r.end.x - 2, y + 2, 1, 1), light)
				y += 5.0
			_corners(canvas, r, Color("e8d096"))
		"steel":
			_band(canvas, box, Color("46505a"), edge)
			canvas.draw_line(Vector2(r.position.x + 1, r.position.y + 1), Vector2(r.end.x - 1, r.position.y + 1), Color("808a96"), 1.0)
			var x := r.position.x + 8.0
			while x < r.end.x - 8.0:
				canvas.draw_rect(Rect2(x, r.position.y + 1, 1, 1), Color("c4ccd6"))
				canvas.draw_rect(Rect2(x, r.end.y - 2, 1, 1), Color("c4ccd6"))
				x += 16.0
			_corners(canvas, r, Color("c4ccd6"))


## The band round the box: its colour, an outline outside and in.
static func _band(canvas: CanvasItem, box: Rect2, fill: Color, edge: Color) -> void:
	var r := box.grow(WIDTH)
	canvas.draw_rect(Rect2(r.position, Vector2(r.size.x, WIDTH)), fill)
	canvas.draw_rect(Rect2(Vector2(r.position.x, box.end.y), Vector2(r.size.x, WIDTH)), fill)
	canvas.draw_rect(Rect2(Vector2(r.position.x, box.position.y), Vector2(WIDTH, box.size.y)), fill)
	canvas.draw_rect(Rect2(Vector2(box.end.x, box.position.y), Vector2(WIDTH, box.size.y)), fill)
	canvas.draw_rect(r.grow(1.0), edge, false, 1.0)


static func _corners(canvas: CanvasItem, r: Rect2, col: Color) -> void:
	for p in [r.position + Vector2(1, 1), Vector2(r.end.x - 2, r.position.y + 1), Vector2(r.position.x + 1, r.end.y - 2), r.end - Vector2(2, 2)]:
		canvas.draw_rect(Rect2(p, Vector2(1, 1)), col)


## The land games' wide frame (#733, behind Dev Mode's Wide frame switch):
## a patch of trodden ground that breaks out past the fight box on both
## sides and takes in the meter above it, with grass along its top, pebbles
## along its bottom and a stake at each corner, so a land game reads at a
## glance as not fishing. Drawn behind the meter and the box; `area` is the
## patch (FightStage.land_frame_rect()).
static func draw_land(canvas: CanvasItem, area: Rect2) -> void:
	var r := Rect2(area.position.round(), area.size.round())
	canvas.draw_rect(r, Color("2a2016"))
	canvas.draw_rect(r.grow(-1.0), Color("6b4a2e"), false, 1.0)
	canvas.draw_rect(r.grow(1.0), Color("181425"), false, 1.0)
	# Grass tufts along the top edge, pebbles along the bottom.
	var x := r.position.x + 5.0
	var i := 0
	while x < r.end.x - 5.0:
		var green := Color("63c74d") if i % 2 == 0 else Color("3e8948")
		canvas.draw_rect(Rect2(x, r.position.y - 2.0, 1, 2), green)
		canvas.draw_rect(Rect2(x + 2.0, r.position.y - 3.0, 1, 3), green)
		canvas.draw_rect(Rect2(x + 4.0, r.position.y - 1.0, 1, 1), green)
		canvas.draw_rect(Rect2(x + 3.0, r.end.y - 3.0, 2, 1), Color("8b9bb4") if i % 3 else Color("5a6988"))
		x += 11.0
		i += 1
	# Wooden stakes at the corners.
	for p in [r.position, Vector2(r.end.x - 3.0, r.position.y), Vector2(r.position.x, r.end.y - 5.0), r.end - Vector2(3.0, 5.0)]:
		canvas.draw_rect(Rect2(p + Vector2(0, -2), Vector2(3, 7)), Color("8f563b"))
		canvas.draw_rect(Rect2(p + Vector2(0, -2), Vector2(3, 1)), Color("c28569"))
