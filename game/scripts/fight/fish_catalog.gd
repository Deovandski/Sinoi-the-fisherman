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


static func entry(id: String) -> Dictionary:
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
## when the day's school decides (fish.json "age_by_water", issue #268).
static func age_in(fish: Dictionary, kind: String) -> String:
	return str(fish.get("age_by_water", {}).get(kind, ""))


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


## The backpack piece's suffix for a catch: "_young", "_legend" or "".
static func age_suffix(catch: Dictionary) -> String:
	if bool(catch.get("young", false)):
		return YOUNG_SUFFIX
	return LEGEND_SUFFIX if bool(catch.get("legend", false)) else ""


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
		return TranslationServer.translate("Legendary %s") % name
	return TranslationServer.translate("Young %s") % name if bool(fish.get("young", false)) else name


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
	var fish := entry(str(data.get("fish", piece.get("item", ""))))
	if bool(data.get("young", false)) or str(piece.get("item", "")).ends_with(YOUNG_SUFFIX):
		fish = young(fish)
	elif bool(data.get("legend", false)) or str(piece.get("item", "")).ends_with(LEGEND_SUFFIX):
		fish = entry(str(fish.get("id", "")) + LEGEND_SUFFIX)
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
	id = id.trim_suffix(YOUNG_SUFFIX)   # a young one looks like its adult
	if id.ends_with(LEGEND_SUFFIX):   # a legend too, with a sapphire king's crown (issue #269)
		return _crowned(id.trim_suffix(LEGEND_SUFFIX), px)
	var label: String = {12: "marker12", 16: "icon16", 32: "big32"}.get(px, "big32")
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
