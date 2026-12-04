class_name HudIcons
extends RefCounted
## The small icons on the map's top bar (issue #186): the backpack, and
## Sinoi's level with its "a skill point is waiting" version. Drawn here at
## 9 x 9 from rows of letters, like the season and weather icons, until the
## illustrator's versions arrive.
##
##   button.icon = HudIcons.backpack()
##   button.icon = HudIcons.level(points > 0)
##
## The level icon was a proposal with two alternatives (STYLES): "hook" (a
## silver hook on a blue badge; gold with a spark when there are points),
## "star" (silver, then gold and sparkling) and "chevrons" (rank stripes,
## then gold with an arrow up). STYLE picks the one in use: Deo chose the
## chevrons.

const STYLE := "chevrons"   # Deo's pick, 2026-12-03: "Chevrons are perfect!"
const STYLES := ["hook", "star", "chevrons"]

const COLOURS := {
	"K": Color("3f2832"),   # strap, dark
	"B": Color("733e39"),   # pack outline
	"b": Color("b86f50"),   # pack body
	"T": Color("e4a672"),   # pack flap
	"Y": Color("fee761"),   # gold
	"O": Color("feae34"),   # deep gold
	"N": Color("124e89"),   # badge blue
	"n": Color("0099db"),   # badge edge
	"W": Color("eef6fa"),   # white
	"S": Color("c0cbdc"),   # silver
	"D": Color("3a4466"),   # dark blue-grey
}

const ROWS := {
	"backpack": [
		"...KKK...",
		"..K...K..",
		".BBBBBBB.",
		".BTTTTTB.",
		".BBBYBBB.",
		".BbbbbbB.",
		".BbbbbbB.",
		".BbbbbbB.",
		".BBBBBBB.",
	],
	"hook": [
		"..nnnnn..",
		".nNNNSSn.",
		"nNNNNSNNn",
		"nNSNNSNNn",
		"nNSSNSNNn",
		"nNSNNSNNn",
		"nNNSSNNNn",
		".nNNNNNn.",
		"..nnnnn..",
	],
	"hook_points": [
		"..OOOOWYW",
		".OYYYDDWY",
		"OYYYYDYYW",
		"OYDYYDYYO",
		"OYDDYDYYO",
		"OYDYYDYYO",
		"OYYDDYYYO",
		".OYYYYYO.",
		"..OOOOO..",
	],
	"star": [
		"....S....",
		"....S....",
		"...SSS...",
		"SSSSSSSSS",
		".SSSSSSS.",
		"..SSSSS..",
		"..SS.SS..",
		".SS...SS.",
		".S.....S.",
	],
	"star_points": [
		"W...Y...W",
		"....Y....",
		"...YOY...",
		"YYYYOYYYY",
		".YYOOOYY.",
		"..YYYYY..",
		"..YY.YY..",
		".YY...YY.",
		"WY.....YW",
	],
	"chevrons": [
		"....S....",
		"...S.S...",
		"..S...S..",
		".S..S..S.",
		"S..S.S..S",
		"..S...S..",
		".S..S..S.",
		"S..S.S..S",
		"..S...S..",
	],
	"chevrons_points": [
		"....W....",
		"...WWW...",
		"..W.W.W..",
		".Y..W..Y.",
		"Y..YWY..Y",
		"..Y.W.Y..",
		".Y..Y..Y.",
		"Y..Y.Y..Y",
		"..Y...Y..",
	],
}

static var _cache := {}


static func backpack() -> Texture2D:
	return icon("backpack")


## Sinoi's level icon; the gold version when a skill point is waiting.
static func level(has_points: bool, style := STYLE) -> Texture2D:
	return icon(style + ("_points" if has_points else ""))


static func icon(name: String) -> Texture2D:
	if _cache.has(name):
		return _cache[name]
	var rows: Array = ROWS.get(name, [])
	var img := Image.create(9, 9, false, Image.FORMAT_RGBA8)
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			if COLOURS.has(row[x]):
				img.set_pixel(x, y, COLOURS[row[x]])
	var tex := ImageTexture.create_from_image(img)
	_cache[name] = tex
	return tex
