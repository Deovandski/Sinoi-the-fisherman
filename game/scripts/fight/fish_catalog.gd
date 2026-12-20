class_name FishCatalog
extends RefCounted
## Reads data/fish.json: every fish, its reward and its fight sections.

const PATH := "res://data/fish.json"

static var _entries: Array = []
static var _rules: Dictionary = {}
static var _rewards: Dictionary = {}
## What a catch earns (quality tiers, size and pearl bonuses), from "rewards".
static func rewards() -> Dictionary:
	entries()
	return _rewards


## Rules for every fish fight (start fill, carry-over), from "rules".
static func rules() -> Dictionary:
	entries()
	return _rules


static func entries() -> Array:
	if _entries.is_empty():
		var file := FileAccess.open(PATH, FileAccess.READ)
		if file == null:
			push_error("FishCatalog: can't open %s" % PATH)
			return []
		var parsed: Variant = JSON.parse_string(file.get_as_text())
		if typeof(parsed) == TYPE_DICTIONARY and parsed.has("fish"):
			_entries = parsed.fish
			_rules = parsed.get("rules", {})
			_rewards = parsed.get("rewards", {})
		else:
			push_error("FishCatalog: %s has no 'fish' list" % PATH)
	return _entries


## Whether `fish` lives at the spot for `kind` water at `place` (issues #29,
## #484): a 'places' list keeps it to those places, and a 'habitat' list (the
## World Lore's water regions, waters.json ids) to spots on those waters. At
## sea, `water` is the zone he sailed to and only that zone counts; without
## it, a sea spot counts any zone it reaches. A fish with a habitat lives
## nowhere when the place isn't known.
static func lives_at(fish: Dictionary, place: String, kind: String, water := "") -> bool:
	if place == "" and water == "":   # no place: any water of that kind (#796)
		return true
	var places: Array = fish.get("places", [])
	if not places.is_empty() and not places.has(place):
		return false
	# A spot it lives at whatever the spot's water (End Lake, in no water
	# region: the Bagnazu, #796).
	var spots: Array = fish.get("spots", [])
	if not spots.is_empty() and water == "" and spots.has(str(Waters.spot(place, kind).get("spot", ""))):
		return true
	var habitat: Array = fish.get("habitat", [])
	if habitat.is_empty():
		return true
	if water != "":
		return habitat.has(water)
	for spot in Waters.spots_of(place, kind):   # any of the place's spots of that kind (#993)
		if habitat.has(str(spot.get("water", ""))):
			return true
		for z in spot.get("zones", []):
			if habitat.has(str(z.get("water", ""))):
				return true
	return false


## The fish that live at `place` (issue #664): any of its fishing spots'
## kinds is one of the fish's waters and the fish lives there (lives_at), by
## day or at night. A fish of two places is in both lists.
static func at_place(place: String) -> Array:
	var kinds: Array = []
	for f in Travel.fishing(place):
		kinds.append(str(f.kind))
	var out := []
	for fish in entries():
		var waters: Array = fish.get("waters", [])
		if kinds.any(func(k): return waters.has(k) and lives_at(fish, place, k)):
			out.append(fish)
	return out


static func entry(id: String) -> Dictionary:
	# "<item>_shiny": the shiny version from Fost Run (issue #360), the same fish.
	if id.ends_with(SHINY_SUFFIX):
		var plain := entry(id.trim_suffix(SHINY_SUFFIX))
		return shiny(plain) if not plain.is_empty() else {}
	for e in entries():
		if e.id == id:
			return e
	# "<id>_young": the young one, as a backpack piece names it.
	if id.ends_with(YOUNG_SUFFIX):
		var adult := entry(id.trim_suffix(YOUNG_SUFFIX))
		if not adult.is_empty():
			return young(adult)
	# Junk and treasure (issue #349): not fish, but backpack pieces like them.
	if id.begins_with(Junk.PREFIX):
		return Junk.entry(id)
	# "<id>_legend": a legend (issue #269), at the middle of its scale.
	if id.ends_with(LEGEND_SUFFIX):
		var adult := entry(id.trim_suffix(LEGEND_SUFFIX))
		if not adult.is_empty():
			var r: Array = legend_rules().get("scale", [1.5, 2.0])
			return legend(adult, (float(r[0]) + float(r[1])) / 2.0)
	return {}


# --- Young and adult (Deovandski, 2026-12-04, issue #45) ----------------------------------

const YOUNG_SUFFIX := "_young"


## The age a fish always has in water of `kind` ("young", "adult"), or ""
## when the day's school decides (fish.json "age_by_water", issue #268). A
## water region's id there ("F3") goes before the kind: only young Bagnazu
## live in Fost Run (World Lore, Fauna › Bagnazu; issue #893).
static func age_in(fish: Dictionary, kind: String, water := "") -> String:
	var by: Dictionary = fish.get("age_by_water", {})
	if water != "" and by.has(water):
		return str(by[water])
	return str(by.get(kind, ""))


## The young version of a fish: rules.young.scale (0.5) of everything the
## adult has: size, pearls, fight difficulty and backpack cells, and a weight
## class lighter. It keeps the adult's id (journal, art, achievements) and
## its backpack piece is "<id>_young" ('item').
static func young(fish: Dictionary) -> Dictionary:
	if bool(fish.get("young", false)):
		return fish
	var k := float(rules().get("young", {}).get("scale", 0.5))
	var y := fish.duplicate(true)
	y["young"] = true
	y["item"] = str(fish.id) + YOUNG_SUFFIX
	var s: Array = fish.get("size_cm", [0, 0])
	y["size_cm"] = [snappedf(float(s[0]) * k, 0.1), snappedf(float(s[1]) * k, 0.1)]
	var p: Array = fish.get("pearls", [1, 1])
	y["pearls"] = [maxi(roundi(float(p[0]) * k), 1), maxi(roundi(float(p[1]) * k), 1)]
	for sec in y.get("sections", []):
		var d: Array = sec.get("difficulty", [0.0, 0.0])
		sec["difficulty"] = [float(d[0]) * k, float(d[1]) * k]
	y["shape"] = half_shape(fish.get("shape", ["X"]), k)
	var weights := ["light", "medium", "heavy"]
	y["weight"] = weights[maxi(weights.find(str(fish.get("weight", "light"))) - 1, 0)]
	return y


# --- Legends (Deovandski, 2026-12-04, issue #269) --------------------------------------------

const LEGEND_SUFFIX := "_legend"


## fish.json rules.legend: "scale" [from, to] times the adult, "chance" a bite.
static func legend_rules() -> Dictionary:
	return rules().get("legend", {})


## True if this fish can bite as a legend: any adult (Deovandski, 2026-12-07:
## "any of them can have a legend, but definitely more of the hash variety").
static func can_be_legend(fish: Dictionary) -> bool:
	return not fish.is_empty() and not bool(fish.get("young", false)) and not fish.has("legend_scale")


## How likely a bite of this adult is a legend: rules.legend.chance, "hash"
## for a Hash fish and "plain" for the others, raised by tackle that draws
## rarer fish (1 + rarity: the Curiosity lure doubles it).
static func legend_chance(fish: Dictionary, rarity := 0.0) -> float:
	var c: Variant = legend_rules().get("chance", 0.0)
	var base := float(c.get("hash" if fish.has("hash_of") else "plain", 0.0)) if typeof(c) == TYPE_DICTIONARY else float(c)
	return base * (1.0 + maxf(rarity, 0.0))


## A legend of a fish (Deo: "150-200% size and difficulty. Only the top
## rod/tackle can handle those legends"): `k` (rules.legend.scale) times the
## adult's size, pearls and fight difficulty (the scale stops at 1), one more
## section (its last again, at its hardest), a row more in the backpack (its
## last again; it still fits a tab),
## and only a rod marked "legend" in gear.json lands it. It wears a sapphire
## king's crown on its adult's art (art()). It keeps the adult's
## id (journal, art, achievements); its backpack piece is "<id>_legend".
static func legend(fish: Dictionary, k: float) -> Dictionary:
	if fish.has("legend_scale"):
		return fish
	var l := fish.duplicate(true)
	l["legend_scale"] = k
	l["item"] = str(fish.id) + LEGEND_SUFFIX
	var s: Array = fish.get("size_cm", [0, 0])
	l["size_cm"] = [snappedf(float(s[0]) * k, 0.1), snappedf(float(s[1]) * k, 0.1)]
	var p: Array = fish.get("pearls", [1, 1])
	l["pearls"] = [roundi(float(p[0]) * k), roundi(float(p[1]) * k)]
	var sections: Array = l.get("sections", [])
	for sec in sections:
		var d: Array = sec.get("difficulty", [0.0, 0.0])
		sec["difficulty"] = [minf(float(d[0]) * k, 1.0), minf(float(d[1]) * k, 1.0)]
	if not sections.is_empty():
		var last: Dictionary = (sections[-1] as Dictionary).duplicate(true)
		var top := float((last.difficulty as Array)[1])
		last["difficulty"] = [top, top]
		sections.append(last)
	var rows: Array = (fish.get("shape", ["X"]) as Array).duplicate()
	rows.append(rows[-1])
	l["shape"] = rows
	l["weight"] = "heavy"
	return l


## The backpack piece's suffix for a catch: "_young", "_legend" or "", then
## "_shiny" for a shiny one (issue #360).
static func age_suffix(catch: Dictionary) -> String:
	var age := ""
	if bool(catch.get("young", false)):
		age = YOUNG_SUFFIX
	elif bool(catch.get("legend", false)):
		age = LEGEND_SUFFIX
	return age + (SHINY_SUFFIX if bool(catch.get("shiny", false)) else "")


# --- Shiny fish (Deovandski, 2026-12-06, World Lore Q&A › World Map W4; issue #360) ---------

## "Also have fish there develop a shiner version of themselves... It's just a
## shinier texture but does not affect texture or meat. Some merchants and
## people like it more purely for the looks." A fish caught in Fost Run is the
## shiny version waters.json "shiny" of the time: the same fish in everything
## but its look (brighter, with a sparkle, drawn in code like the legend's
## crown) and its price at the markets that like it (Market.shiny_factor).
## Its backpack piece is "<item>_shiny" and its catch data has "shiny": true.
const SHINY_SUFFIX := "_shiny"


static func shiny(fish: Dictionary) -> Dictionary:
	if bool(fish.get("shiny", false)):
		return fish
	var s := fish.duplicate(true)
	s["shiny"] = true
	s["item"] = str(fish.get("item", fish.get("id", ""))) + SHINY_SUFFIX
	return s


static func is_shiny(fish: Dictionary) -> bool:
	return bool(fish.get("shiny", false))


## The item without "_shiny" (what its art and age go by).
static func plain_item(id: String) -> String:
	return id.trim_suffix(SHINY_SUFFIX)


static var _shiny_art: Dictionary = {}


## The art of `id` (without "_shiny") made shinier: every colour a third of
## the way to white, and a four-point sparkle at its top left.
static func _shined(id: String, px: int) -> Texture2D:
	var key := "%s_%d" % [id, px]
	if _shiny_art.has(key):
		return _shiny_art[key]
	var base := art(id, px)
	if base == null:
		return null
	var img := base.get_image()
	if img == null:
		return base
	img = img.duplicate()
	img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a > 0.0 and c.get_luminance() > 0.12:   # keep the dark outline
				img.set_pixel(x, y, Color(c.r + (1.0 - c.r) * 0.33, c.g + (1.0 - c.g) * 0.33, c.b + (1.0 - c.b) * 0.33, c.a))
	var used := img.get_used_rect()
	var arm := 2 if px >= 32 else 1
	var cx := clampi(used.position.x + arm, arm, img.get_width() - arm - 1)
	var cy := clampi(used.position.y + arm, arm, img.get_height() - arm - 1)
	var spark := Color("fffbe6")
	img.set_pixel(cx, cy, Color.WHITE)
	for d in range(1, arm + 1):
		for v in [Vector2i(d, 0), Vector2i(-d, 0), Vector2i(0, d), Vector2i(0, -d)]:
			img.set_pixel(cx + v.x, cy + v.y, spark)
	var tex := ImageTexture.create_from_image(img)
	_shiny_art[key] = tex
	return tex


# A sapphire king's crown, drawn on a legend's head in code (Deovandski,
# 2026-12-07, #269: "re-use it but add a sapphire king crown to its head.
# That way we have the variant display through code instead"). One per art
# size; D outline, S sapphire, L light, W sparkle.
const CROWNS := {
	32: ["L..L..L", "S.SSS.S", "SSSSSSS", "SWSWSWS", "DDDDDDD"],
	16: ["L.L.L", "SSSSS", "DDDDD"],
	12: ["L.L", "SSS"],
}
const CROWN_COLORS := {"D": Color("1a2b6b"), "S": Color("2f5bd3"), "L": Color("7fb2ff"), "W": Color("eef6fa")}
static var _crowned_art: Dictionary = {}


## The fish's art with the crown sitting on its head. The fish face right, so
## the head is the right quarter of the body; the crown sits on the top of
## the head there, lower when the picture has no room above it.
static func _crowned(id: String, px: int) -> Texture2D:
	var key := "%s_%d" % [id, px]
	if _crowned_art.has(key):
		return _crowned_art[key]
	var base := art(id, px)
	if base == null:
		return null
	var img := base.get_image()
	if img == null:
		return base
	img = img.duplicate()
	img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	var used := img.get_used_rect()
	var crown: Array = CROWNS.get(px, CROWNS[32])
	var w := str(crown[0]).length()
	var h := crown.size()
	var cx := clampi(used.end.x - maxi(used.size.x / 4, w / 2 + 1) - w / 2, 0, img.get_width() - w)
	var top := img.get_height()
	for y in img.get_height():   # the head's top, under the crown's middle
		if img.get_pixel(cx + w / 2, y).a > 0.5:
			top = y
			break
	var y0 := maxi(top - h + 1, 0)   # the crown's base sits on the head's top row
	for row in h:
		for col in w:
			var c := str(crown[row])[col]
			if CROWN_COLORS.has(c):
				img.set_pixel(cx + col, y0 + row, CROWN_COLORS[c])
	var tex := ImageTexture.create_from_image(img)
	_crowned_art[key] = tex
	return tex


# The Hash filter (Deovandski, 2026-12-10, #484: "have a filter placed on the
# base fish, like the shiny version and the legend version that has a crown
# on it. The goal is to reduce how much busy work the illustrator has to
# do"). A Hash fish is a creature that lived too long in Hifuna's poison
# (World Lore, Beasts › Hash {X}): the same fish in sickly purples and
# greens by how light each part is, a few dark blotches, a glowing pink eye
# and a green glow around it. Works on any picture, the illustrator's too.
# tools/field_guide.py draws the same filter for the website (change both).
const HASH_RAMP := [[0.0, Color("3e2731")], [0.35, Color("68386c")], [0.6, Color("3e8948")], [0.85, Color("63c74d")], [1.0, Color("c0cbdc")]]
const HASH_MIX := 0.75
const HASH_BLOTCH := Color("3e2731")
const HASH_EYE := Color("ff0044")
const HASH_GLOW := Color(0.388, 0.78, 0.302, 0.55)
static var _hashed_art: Dictionary = {}


static func _hash_ramp(l: float) -> Color:
	for i in range(1, HASH_RAMP.size()):
		var a: Array = HASH_RAMP[i - 1]
		var b: Array = HASH_RAMP[i]
		if l <= float(b[0]):
			return (a[1] as Color).lerp(b[1], (l - float(a[0])) / maxf(float(b[0]) - float(a[0]), 0.001))
	return HASH_RAMP[-1][1]


## `plain`'s art (its id, not the Hash fish's) under the Hash filter.
static func _hashed(plain: String, px: int) -> Texture2D:
	var key := "%s_%d" % [plain, px]
	if _hashed_art.has(key):
		return _hashed_art[key]
	var base := art(plain, px)
	if base == null:
		return null
	var src := base.get_image()
	if src == null:
		return base
	src = src.duplicate()
	src.decompress()
	src.convert(Image.FORMAT_RGBA8)
	var img := hash_image(src, plain)
	var tex := ImageTexture.create_from_image(img)
	_hashed_art[key] = tex
	return tex


## The Hash filter on an RGBA8 image (`seed_text` places the blotches).
static func hash_image(src: Image, seed_text: String) -> Image:
	var w := src.get_width()
	var h := src.get_height()
	var img := src.duplicate()
	var dark := func(c: Color) -> bool: return c.get_luminance() <= 0.12
	for y in h:
		for x in w:
			var c := src.get_pixel(x, y)
			if c.a > 0.0 and not dark.call(c):
				var r := c.lerp(_hash_ramp(c.get_luminance()), HASH_MIX)
				img.set_pixel(x, y, Color(r.r, r.g, r.b, c.a))
	var used := src.get_used_rect()
	# The eye: a dark pixel well inside the body, in the head's end.
	for y in range(1, h - 1):
		for x in range(maxi(1, used.position.x + used.size.x * 6 / 10), w - 1):
			var c := src.get_pixel(x, y)
			if c.a > 0.5 and dark.call(c):
				var ok := true
				for v: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var n := src.get_pixel(x + v.x, y + v.y)
					if n.a < 0.5 or dark.call(n):
						ok = false
				if ok:
					img.set_pixel(x, y, HASH_EYE)
	# Blotches: the same few pixels each time for the same fish.
	var state := 0
	for ch in seed_text.to_utf8_buffer():
		state = (state * 31 + ch) % 2147483647
	for i in maxi(1, w / 6):
		state = (state * 1103515245 + 12345) % 2147483648
		var bx := state % w
		state = (state * 1103515245 + 12345) % 2147483648
		var by := state % h
		var c := src.get_pixel(bx, by)
		if c.a > 0.5 and not dark.call(c):
			img.set_pixel(bx, by, HASH_BLOTCH)
	# The glow around it, every other pixel.
	if w >= 16:
		for y in h:
			for x in w:
				if src.get_pixel(x, y).a > 0.0 or (x + y) % 2 != 0:
					continue
				for v: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var nx: int = x + v.x
					var ny: int = y + v.y
					if nx >= 0 and ny >= 0 and nx < w and ny < h and src.get_pixel(nx, ny).a > 0.0:
						img.set_pixel(x, y, HASH_GLOW)
						break
	return img


## True for a legend (from legend()).
static func is_legend(fish: Dictionary) -> bool:
	return fish.has("legend_scale")


## A shape cut down to about `k` of its cells: its rows or its columns,
## whichever lands nearer, never empty.
static func half_shape(rows: Array, k := 0.5) -> Array:
	var cells := 0
	for r in rows:
		cells += str(r).count("X")
	var target := maxf(cells * k, 1.0)
	var by_rows := rows.slice(0, maxi(ceili(rows.size() * k), 1))
	var width := 0
	for r in rows:
		width = maxi(width, str(r).length())
	var keep := maxi(ceili(width * k), 1)
	var by_cols := []
	for r in rows:
		by_cols.append(str(r).substr(0, keep))
	var best := by_rows
	if absf(_count(by_cols) - target) < absf(_count(by_rows) - target):
		best = by_cols
	best = best.filter(func(r): return str(r).contains("X"))
	return best if not best.is_empty() else ["X"]


static func _count(rows: Array) -> int:
	var n := 0
	for r in rows:
		n += str(r).count("X")
	return n


## The fish's name as shown: "Young Sanbi" for a young one.
static func display_name(fish: Dictionary) -> String:
	var name := TranslationServer.translate(str(fish.get("name", "")))
	if is_legend(fish):
		name = TranslationServer.translate("Legendary %s") % name
	elif bool(fish.get("young", false)):
		name = TranslationServer.translate("Young %s") % name
	return TranslationServer.translate("Shiny %s") % name if is_shiny(fish) else name


## How much of the school biting at `place` on `day` (by day or at night) is
## young, 0..1: the same all day (or night), different from day to day and
## between day and night (rules.young.share is the range). Fish sense reads it.
static func young_share(place: String, day: int, night: bool) -> float:
	var r: Array = rules().get("young", {}).get("share", [0.15, 0.85])
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s|%d|%s|young" % [place, day, "night" if night else "day"])
	return lerpf(float(r[0]), float(r[1]), rng.randf())


## The name of a backpack piece's fish: "Young Sanbi" for a young one.
static func piece_name(piece: Dictionary) -> String:
	var data: Dictionary = piece.get("data", {})
	var item := str(piece.get("item", ""))
	var fish := entry(str(data.get("fish", item)))
	if bool(data.get("young", false)) or plain_item(item).ends_with(YOUNG_SUFFIX):
		fish = young(fish)
	elif bool(data.get("legend", false)) or plain_item(item).ends_with(LEGEND_SUFFIX):
		fish = entry(str(fish.get("id", "")) + LEGEND_SUFFIX)
	if bool(data.get("shiny", false)) or item.ends_with(SHINY_SUFFIX):
		fish = shiny(fish)
	return display_name(fish)


## "young", "mixed" or "adult": what the school at `place` mostly is then.
static func school(place: String, day: int, night: bool) -> String:
	var share := young_share(place, day, night)
	if share >= 0.6:
		return "young"
	if share <= 0.4:
		return "adult"
	return "mixed"


## A fish's art at 12 (fight-box marker), 16 (icon) or 32 (catch pop-up and
## journal) pixels: the illustrator's file when it exists, else the
## placeholder from tools/mock_art.py; null if neither does.
static func art(id: String, px := 32) -> Texture2D:
	if id.ends_with(SHINY_SUFFIX):   # shinier, with a sparkle (issue #360)
		return _shined(id.trim_suffix(SHINY_SUFFIX), px)
	id = id.trim_suffix(YOUNG_SUFFIX)   # a young one looks like its adult
	if id.ends_with(LEGEND_SUFFIX):   # a legend too, with a sapphire king's crown (issue #269)
		return _crowned(id.trim_suffix(LEGEND_SUFFIX), px)
	var label: String = {12: "marker12", 16: "icon16", 32: "big32"}.get(px, "big32")
	# A Hash fish (issue #484) is its plain fish under the Hash filter, unless
	# the illustrator drew one of her own.
	var plain := str(entry(id).get("hash_of", "")) if id.begins_with("hash_") else ""
	if plain != "":
		for folder in ["res://assets/illustrations/fish/", "res://assets/fish/"]:
			var path := "%sfish_%s_%s.png" % [folder, id, label]
			if ResourceLoader.exists(path):
				return load(path)
		return _hashed(plain, px)
	# Junk and treasure (issue #349): their own folder, 16 and 32 px only.
	if id.begins_with(Junk.PREFIX):
		for folder in ["res://assets/illustrations/junk/", "res://assets/junk/", "res://assets/placeholder/junk/"]:
			var path := "%s%s_%s.png" % [folder, id, "icon16" if px <= 16 else "big32"]
			if ResourceLoader.exists(path):
				return load(path)
		return null
	for folder in ["res://assets/illustrations/fish/", "res://assets/fish/", "res://assets/placeholder/fish/"]:
		var path := "%sfish_%s_%s.png" % [folder, id, label]
		if ResourceLoader.exists(path):
			return load(path)
	return null
