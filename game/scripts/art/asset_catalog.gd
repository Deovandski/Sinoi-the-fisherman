class_name AssetCatalog
extends RefCounted
## Every piece of art in the game, by category, for Debug › Assets (issue #56).
## It reads the art folders, so new art shows up without code changes: each
## folder under res://assets/placeholder is a category (spots/ is
## "Backgrounds", fx/ "Effects"...); a folder the illustrator adds later
## (tackle/, intro/) becomes a category by its name.
##
## What an item is, from the files the illustrator brief asks for:
## - "sheet": an Aseprite sheet (name.json with frames + name.png). Its
##   variants are its tags (idle, cast, reel...).
## - "spot": a background (bg_x.json listing its layers + bg_x_<layer>.png,
##   and its seasons' bg_x_<season>_<layer>.png, issue #154). Variants: the
##   whole scene, then each layer; AssetPreview.season picks the season.
## - "boat": a boat (boat_x.json with a stand point + _back and _front PNGs).
##   Variants: the boat, then each layer.
## - "images": still PNGs; ones sharing a name but the last part (fish_karkoi_
##   big32 / icon16 / marker12) are one item whose variants are those parts.
##
##   for item in AssetCatalog.items():
##       print(item.category, " ", item.name, " ", item.variants)

const ROOTS := ["res://assets/placeholder", "res://assets/final"]
## Shown first, in this order; other folders follow A to Z.
const ORDER := ["characters", "fish", "land", "tackle", "boats", "fx", "spots", "map", "intro", "ui"]


static func categories() -> Array[String]:
	var found: Array[String] = []
	for root in ROOTS:
		for entry in _list(root):
			if entry.ends_with("/") and not found.has(entry.trim_suffix("/")):
				found.append(entry.trim_suffix("/"))
	found.sort_custom(func(a: String, b: String) -> bool:
		var ia := ORDER.find(a)
		var ib := ORDER.find(b)
		if ia == -1 and ib == -1:
			return a < b
		if ia == -1 or ib == -1:
			return ib == -1
		return ia < ib)
	return found


## A folder's readable name, in the player's language; a new folder is named
## after itself.
static func category_name(folder: String) -> String:
	match folder:
		"characters":
			return TranslationServer.translate("Characters")
		"fish":
			return TranslationServer.translate("Fish")
		"land":
			return TranslationServer.translate("Land games")
		"boats":
			return TranslationServer.translate("Boats")
		"fx":
			return TranslationServer.translate("Effects")
		"spots":
			return TranslationServer.translate("Backgrounds")
		"city":
			return TranslationServer.translate("In town")
		"map":
			return TranslationServer.translate("Map")
		"tackle":
			return TranslationServer.translate("Tackle")
		"intro":
			return TranslationServer.translate("Intro")
		"ui":
			return TranslationServer.translate("Interface")
		"bedtime":
			return TranslationServer.translate("Bedtime")
		"food":
			return TranslationServer.translate("Food")
		"home":
			return TranslationServer.translate("Home")
		"junk":
			return TranslationServer.translate("Junk")
		"menu":
			return TranslationServer.translate("Menu")
		"sfx":
			return TranslationServer.translate("Sound effects")
		"story":
			return TranslationServer.translate("Story")
		"taken":
			return TranslationServer.translate("Taken")
	return folder.capitalize()


## Every item, category by category.
static func items() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for cat in categories():
		out.append_array(items_in(cat))
	return out


static func items_in(category: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for root in ROOTS:
		_scan(root + "/" + category, category, out)
	return out


## The item's key in data/asset_status.json: its path under the art folder,
## without extension ("characters/sinoi", "fish/fish_karkoi").
static func key_of(item: Dictionary) -> String:
	var path := str(item.get("path", ""))
	if item.get("kind") == "images":
		var files: Array = item.files
		var first := str(files[0])
		var group := first if files.size() == 1 else first.substr(0, first.rfind("_"))
		path += "/" + group
	for root in ROOTS:
		if path.begins_with(root + "/"):
			return path.substr(root.length() + 1)
	return path


static func _scan(dir: String, category: String, out: Array[Dictionary]) -> void:
	var entries := _list(dir)
	if entries.is_empty():
		return
	var pngs: Array[String] = []
	var jsons: Array[String] = []
	for e in entries:
		if e.ends_with("/"):
			_scan(dir + "/" + e.trim_suffix("/"), category, out)
		elif e.ends_with(".png"):
			pngs.append(e.get_basename())
		elif e.ends_with(".json"):
			jsons.append(e.get_basename())
	pngs.sort()
	jsons.sort()
	var used := {}
	# Backgrounds and boats first: they own their layers' files.
	for stem in jsons:
		var data := _read(dir + "/" + stem + ".json")
		if data.has("layers") and typeof(data.layers) == TYPE_ARRAY:
			var layers: Array[String] = []
			for layer in data.layers:
				if pngs.has("%s_%s" % [stem, layer]):
					layers.append(str(layer))
					used["%s_%s" % [stem, layer]] = true
			# The seasons' versions of the layers (issue #154) belong to the spot too.
			for season in data.get("seasons", []):
				for layer in data.layers:
					used["%s_%s_%s" % [stem, season, layer]] = true
			var variants: Array[String] = ["scene"]
			variants.append_array(layers)
			out.append({"category": category, "kind": "spot", "name": _pretty(stem), "path": dir + "/" + stem, "variants": variants, "layers": layers, "data": data})
			used[stem] = true
		elif data.has("stand"):
			var variants: Array[String] = ["boat"]
			for part in ["back", "front"]:
				if pngs.has("%s_%s" % [stem, part]):
					variants.append(part)
					used["%s_%s" % [stem, part]] = true
			out.append({"category": category, "kind": "boat", "name": _pretty(stem), "path": dir + "/" + stem, "variants": variants, "data": data})
			used[stem] = true
	for stem in jsons:
		if used.has(stem) or not pngs.has(stem):
			continue
		var data := _read(dir + "/" + stem + ".json")
		if (data.get("frames", []) as Array).is_empty():
			continue
		var tags: Array[String] = []
		for t in data.get("meta", {}).get("frameTags", []):
			tags.append(str(t.name))
		if tags.is_empty():
			tags.append("all")
		out.append({"category": category, "kind": "sheet", "name": _pretty(stem), "path": dir + "/" + stem, "variants": tags, "overlays": []})
		used[stem] = true
	# A sheet drawn over another with the same animations (sinoi_rod over
	# sinoi) is shown on it too, as the game draws them.
	for item in out:
		if item.get("kind") != "sheet" or item.category != category:
			continue
		for other in out:
			if other != item and other.get("kind") == "sheet" and str(other.path).begins_with(str(item.path) + "_") and other.variants == item.variants:
				item.overlays.append(other.path)
	# Still images, grouped by their name without the last part.
	var groups := {}
	var group_order: Array[String] = []
	for stem in pngs:
		if used.has(stem):
			continue
		var cut := stem.rfind("_")
		var key := stem.substr(0, cut) if cut > 0 else stem
		if not groups.has(key):
			groups[key] = []
			group_order.append(key)
		groups[key].append(stem)
	for key in group_order:
		var stems: Array = groups[key]
		if stems.size() == 1:
			out.append({"category": category, "kind": "images", "name": _pretty(stems[0]), "path": dir, "files": [stems[0]], "variants": ["still"] as Array[String]})
		else:
			var variants: Array[String] = []
			for s in stems:
				variants.append(str(s).substr(key.length() + 1))
			out.append({"category": category, "kind": "images", "name": _pretty(key), "path": dir, "files": stems, "variants": variants})


## Folder entries, with subfolders ending in "/". Works in exported builds
## too, where the PNGs are imported (ResourceLoader knows their real names).
static func _list(dir: String) -> PackedStringArray:
	if not DirAccess.dir_exists_absolute(dir):
		return PackedStringArray()
	var found := ResourceLoader.list_directory(dir)
	# JSON files aren't resources in every Godot version: add any it missed.
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".json") and not found.has(f):
			found.append(f)
	return found


static func _read(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var data: Variant = JSON.parse_string(file.get_as_text())
	return data if typeof(data) == TYPE_DICTIONARY else {}


## "bg_sanbi_docks" -> "Sanbi docks", "fish_karkoi" -> "Karkoi".
static func _pretty(stem: String) -> String:
	for prefix in ["bg_", "boat_", "fish_"]:
		if stem.begins_with(prefix):
			stem = stem.substr(prefix.length())
			break
	var words := stem.replace("_", " ")
	return words.substr(0, 1).to_upper() + words.substr(1)
