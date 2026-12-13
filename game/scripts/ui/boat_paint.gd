class_name BoatPaint
## Boat paint (#632, a tailor's skin): the boat's wood repainted. Every
## wood-brown pixel takes the paint's hue and some of its saturation, keeping
## its own light and dark, so the planks, rim and grain still show. Made once
## per picture and paint, and kept.
##
##   var front := BoatPaint.paint(Art.tex("…_front.png"), "2f6fb0")   # "" leaves it bare

static var _made := {}


static func paint(tex: Texture2D, hex: String) -> Texture2D:
	if tex == null or hex == "":
		return tex
	var key := "%s|%s" % [tex.resource_path if tex.resource_path != "" else str(tex.get_instance_id()), hex]
	if _made.has(key):
		return _made[key]
	var img := tex.get_image()
	if img == null:
		return tex
	img = img.duplicate()
	if img.is_compressed():
		img.decompress()
	var target := Color(hex)
	# Only where something is drawn: a layer on a big canvas (the home screen's
	# boat, #702) is mostly empty.
	var used := img.get_used_rect()
	for y in range(used.position.y, used.end.y):
		for x in range(used.position.x, used.end.x):
			var c := img.get_pixel(x, y)
			if c.a <= 0.0 or not is_wood(c):
				continue
			img.set_pixel(x, y, Color.from_hsv(target.h, clampf(target.s * 0.9, 0.0, 1.0), clampf(c.v * (0.6 + target.v * 0.5), 0.0, 1.0), c.a))
	var out := ImageTexture.create_from_image(img)
	_made[key] = out
	return out


## Wood: a warm brown, neither grey nor bright.
static func is_wood(c: Color) -> bool:
	return c.s > 0.25 and c.v > 0.15 and c.v < 0.9 and (c.h < 0.12 or c.h > 0.97)
