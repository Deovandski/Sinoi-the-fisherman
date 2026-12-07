class_name WingaMailArt
extends RefCounted
## The Winga mail's pieces, drawn the same wherever it flies (one source):
## the sharks' threat (itanema.gd, issue #274) and Sinoi's plea for more time
## and the shark's answer (winga_mail_screen.gd, issue #399). World Lore:
## Winga are Forway's courier birds; the mail is a blue envelope with a black
## Forway seal.
##
##   WingaMailArt.envelope(self, rect, 0.5, 1.0)       # half open
##   WingaMailArt.bird(self, at, t, 1.0, true)          # with the letter in its claws
##   WingaMailArt.paper(self, centre, 1.0, letter_tex)  # the unfolded letter

const ART := "res://assets/placeholder/taken/"
const PAPER := Vector2(152, 112)
const PAPER_COLOR := Color(0.92, 0.83, 0.67)
const PAPER_EDGE := Color("733e39")
## Where the envelope sits in the bird's claws, from its top-left.
const CLAWS := Vector2(11, 20)


## A blue Winga mail with its black Forway seal; `open` 0..1 lifts the flap
## and slides the letter out (or, run backwards, in).
static func envelope(canvas: CanvasItem, r: Rect2, open: float, alpha: float) -> void:
	r = Rect2(r.position.round(), r.size.round())
	if open > 0.0:
		var paper_h := r.size.y * 0.9 * open
		canvas.draw_rect(Rect2(r.position.x + 3, r.position.y - paper_h + 4, r.size.x - 6, paper_h), Color(PAPER_COLOR, alpha))
	canvas.draw_rect(r, Color("0099db", alpha))
	canvas.draw_rect(r, Color("124e89", alpha), false, 1.0)
	var a := r.position
	var b := r.position + Vector2(r.size.x, 0)
	var tip := r.position + Vector2(r.size.x / 2.0, r.size.y * (0.55 - 1.1 * open))
	canvas.draw_colored_polygon(PackedVector2Array([a, b, tip]), Color("124e89", alpha))
	if open < 0.3:
		canvas.draw_circle(r.position + Vector2(r.size.x / 2.0, r.size.y * 0.55), maxf(r.size.y * 0.12, 1.0), Color("181425", alpha))


## The Winga at `at` (its frame's top-left), flapping by `t`; with its
## letter in its claws, or without (`carrying` false). `flip` faces it the
## other way.
static func bird(canvas: CanvasItem, at: Vector2, t: float, alpha: float, carrying: bool, flip := false) -> void:
	var winga := Sheet.open(ART + "winga_mail")
	if winga == null:
		return
	var frame: Rect2 = winga.frames[winga.frame_at("fly", t)]
	var size := winga.size
	if not carrying:   # the letter hangs below row 19 of the frame
		size.y = 19
		frame.size.y = 19
	var dest := Rect2(at.round(), size)
	if flip:
		dest = Rect2(dest.position + Vector2(size.x, 0), Vector2(-size.x, size.y))
	canvas.draw_texture_rect_region(winga.texture, dest, frame, Color(1, 1, 1, alpha))


## The letter, unfolded around `centre`: `grow` 0..1 from half size to full,
## with `drawing` on it once it's full, and the sender's mark when `mark`.
static func paper(canvas: CanvasItem, centre: Vector2, grow: float, drawing: Texture2D, alpha := 1.0, mark := true) -> Rect2:
	var k := clampf(grow, 0.0, 1.0)
	var r := Rect2(centre - PAPER / 2.0 * (0.5 + 0.5 * k), PAPER * (0.5 + 0.5 * k))
	canvas.draw_rect(r, Color(PAPER_COLOR, alpha))
	canvas.draw_rect(r, Color(PAPER_EDGE, alpha), false, 1.0)
	if k >= 1.0 and drawing != null:
		var at := (r.position + (r.size - drawing.get_size()) / 2.0 - Vector2(0, 2)).round()
		canvas.draw_texture(drawing, at, Color(1, 1, 1, alpha))
		if mark:
			canvas.draw_circle(r.end - Vector2(9, 9), 4, Color("181425", alpha))
	return r


## A drawing from the Winga mail's art folder, or null.
static func drawing(name: String) -> Texture2D:
	return load(ART + name + ".png") if ResourceLoader.exists(ART + name + ".png") else null
