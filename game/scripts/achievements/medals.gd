class_name AchievementMedals
extends RefCounted
## Each achievement's round medal (issue #517): 32 x 32 pixel art, drawn at
## 1x like the rest of the game, so it grows by whole numbers to the stores
## (x16 = 512 for Google Play, x32 = 1024 for Game Center) with no blur.
##
##   rect.texture = AchievementMedals.texture(a)              # earned
##   rect.texture = AchievementMedals.texture(a, "locked")    # grey and dim
##   rect.texture = AchievementMedals.texture(a, "hidden")    # a ? until earned
##
## The rim is the points tier in the series' balls (Deo, 2026-12-11): 5 Pearl,
## 10 Amethyst, 15 Aquamarine, 25 Sapphire, and 40 gold with four sparkles.
## The middle is a picture the game already has, named by "icon" in
## data/achievements.json:
##   hud:<name>      HudIcons (the map's and menus' icons)
##   weather:<kind>  Weather.icon
##   season:<name>   Seasons.icon
##   fish:<id>       the fish's 16 px icon
##   junk:<id>       the junk's 16 px icon
##   gear:<id>       the gear's 16 px icon (tackle/)
##   ball:<name>     the money ball's 16 px icon
## "sparkle": true adds two white sparkles (the shiny fish).
## So when the illustrator's fish or gear arrives, the medal shows it too.
## And when she draws a whole medal (assets/illustrations/achievements/
## ach_<id>_32.png), hers is used instead of this one.

const SIZE := 32
const TIERS := {
	5: [Color("ece4d2"), Color("b8ab92")],    # Pearl
	10: [Color("b55dcf"), Color("7a3a96")],   # Amethyst
	15: [Color("4fd6c8"), Color("2a8f8c")],   # Aquamarine
	25: [Color("3d7be0"), Color("22479a")],   # Sapphire
	40: [Color("fee761"), Color("feae34")],   # gold
}
const OUTLINE := Color("181425")
const SPARK := Color("ffffff")
## The ? on a hidden achievement, at 1x (drawn at 2x).
const QUESTION := [
	"..WWW..",
	".WW.WW.",
	".....WW",
	"....WW.",
	"...WW..",
	"...WW..",
	".......",
	"...WW..",
]
## A middle picture is doubled when it still fits inside the rim at 2x.
const MAX_GLYPH := 22

static var _cache := {}


## The medal's texture: state is "unlocked", "locked" or "hidden".
static func texture(a: Dictionary, state := "unlocked") -> Texture2D:
	var key := "%s/%s" % [str(a.get("id", "")), state]
	if not _cache.has(key):
		_cache[key] = ImageTexture.create_from_image(image(a, state))
	return _cache[key]


## Where the illustrator's version of a medal would be (Art.find looks for hers).
static func art_path(id: String) -> String:
	return Art.PLACEHOLDER + "achievements/ach_%s_32.png" % id


## The medal as a 32 x 32 image.
static func image(a: Dictionary, state := "unlocked") -> Image:
	var img: Image = null
	var hers := Art.find(art_path(str(a.get("id", ""))))
	if state != "hidden" and Art.is_hers(art_path(str(a.get("id", "")))):
		img = _rgba(load(hers).get_image())
	else:
		img = _draw(a, state == "hidden")
	if state != "unlocked":
		_grey(img)
	return img


static func tier(points: int) -> Array:
	return TIERS.get(points, TIERS[5])


static func _draw(a: Dictionary, hidden: bool) -> Image:
	var img := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	var colours := tier(int(a.get("points", 5)))
	var hi: Color = colours[0]
	var lo: Color = colours[1]
	var disk := Color(lo.r * 0.22 + 0.055, lo.g * 0.22 + 0.055, lo.b * 0.22 + 0.055)
	var c := SIZE / 2.0
	for y in SIZE:
		for x in SIZE:
			var d := Vector2(x + 0.5 - c, y + 0.5 - c).length()
			if d > 15.5:
				continue
			var col := disk
			if d > 14.5:
				col = OUTLINE
			elif d > 12.5:
				col = hi if (y < 16 and x < 20) or d < 13.5 else lo
			elif d > 11.6:
				col = OUTLINE
			img.set_pixel(x, y, col)
	if int(a.get("points", 5)) == 40:
		for p in [Vector2i(16, 1), Vector2i(16, 30), Vector2i(1, 16), Vector2i(30, 16)]:
			img.set_pixelv(p, SPARK)
	var g := _question() if hidden else glyph(str(a.get("icon", "")))
	if g != null:
		img.blend_rect(g, Rect2i(Vector2i.ZERO, g.get_size()), Vector2i((SIZE - g.get_width()) / 2, (SIZE - g.get_height()) / 2))
	if bool(a.get("sparkle", false)) and not hidden:
		for centre in [Vector2i(9, 9), Vector2i(23, 22)]:
			for o in [Vector2i.ZERO, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				img.set_pixelv(centre + o, SPARK)
	return img


## The middle picture for an "icon" value, doubled if it still fits; null if
## the value names nothing.
static func glyph(spec: String) -> Image:
	var parts := spec.split(":", true, 1)
	if parts.size() < 2:
		return null
	var name := parts[1]
	var tex: Texture2D = null
	match parts[0]:
		"hud":
			tex = HudIcons.icon(name)
		"weather":
			tex = Weather.icon(name)
		"season":
			tex = Seasons.icon(name)
		"fish":
			tex = Art.tex(Art.PLACEHOLDER + "fish/fish_%s_icon16.png" % name)
		"junk":
			tex = Art.tex(Art.PLACEHOLDER + "junk/%s_icon16.png" % name)
		"gear":
			tex = Art.tex(Art.PLACEHOLDER + "tackle/%s_icon16.png" % name)
		"ball":
			tex = Art.tex(Art.PLACEHOLDER + "ui/ball_%s_16.png" % name)
	if tex == null:
		return null
	var g := _rgba(tex.get_image())
	if g == null or g.is_empty():
		return null
	if maxi(g.get_width(), g.get_height()) * 2 <= MAX_GLYPH:
		g.resize(g.get_width() * 2, g.get_height() * 2, Image.INTERPOLATE_NEAREST)
	return g


static func _question() -> Image:
	var img := Image.create(QUESTION[0].length(), QUESTION.size(), false, Image.FORMAT_RGBA8)
	for y in QUESTION.size():
		for x in QUESTION[y].length():
			if QUESTION[y][x] == "W":
				img.set_pixel(x, y, Color("c0cbdc"))
	img.resize(img.get_width() * 2, img.get_height() * 2, Image.INTERPOLATE_NEAREST)
	return img


## Not earned yet: grey and dim, as Google Play shows it.
static func _grey(img: Image) -> void:
	for y in img.get_height():
		for x in img.get_width():
			var p := img.get_pixel(x, y)
			if p.a == 0.0:
				continue
			var v := (0.299 * p.r + 0.587 * p.g + 0.114 * p.b) * 0.6
			img.set_pixel(x, y, Color(v, v, v, p.a))


static func _rgba(img: Image) -> Image:
	if img == null:
		return null
	img = img.duplicate()
	if img.is_compressed():
		img.decompress()
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	return img
