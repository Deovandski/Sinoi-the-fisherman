extends SceneTree
## Debug › Assets (issue #56): the catalogue finds every piece of art.

var _failures := 0


func _init() -> void:
	var cats := AssetCatalog.categories()
	_check(cats.slice(0, 2) == ["characters", "fish"], "characters and fish come first")
	for want in ["boats", "fx", "spots", "map"]:
		_check(cats.has(want), "category %s is found" % want)
	_check(AssetCatalog.category_name("spots") == "Backgrounds" and AssetCatalog.category_name("fx") == "Effects", "folders get readable names")
	_check(AssetCatalog.category_name("weird_stuff") == "Weird Stuff", "a new folder is named after itself")

	var sinoi := _find("characters", "Sinoi")
	_check(sinoi.get("kind") == "sheet" and (sinoi.variants as Array).has("reel") and (sinoi.variants as Array).size() >= 10, "Sinoi is a sheet with his animations as variants")
	_check((sinoi.get("overlays", []) as Array).size() == 1, "Sinoi's rod is drawn over him")
	var karkoi := _find("fish", "Karkoi")
	_check(karkoi.get("kind") == "images" and (karkoi.variants as Array).size() == 3, "a fish's three sizes are one item")
	var docks := _find("spots", "Sanbi docks")
	_check(docks.get("kind") == "spot" and (docks.variants as Array)[0] == "scene" and (docks.variants as Array).has("water"), "a background is the scene plus its layers")
	var rowboat := _find("boats", "Rowboat")
	_check(rowboat.get("kind") == "boat" and (rowboat.variants as Array) == ["boat", "back", "front"], "a boat is the boat plus its two layers")
	# Layer files don't show up again as items of their own.
	for item in AssetCatalog.items_in("spots"):
		_check(not str(item.name).ends_with("water"), "spot layers aren't separate items (%s)" % item.name)
	for item in AssetCatalog.items_in("boats"):
		_check(item.kind == "boat", "boat layers aren't separate items (%s)" % item.name)
	_check(AssetCatalog.items().size() >= 15, "every item is listed (%d)" % AssetCatalog.items().size())

	# The preview cycles variants and wraps around.
	var preview := AssetPreview.new()
	preview.item = sinoi
	_check(preview.variant_name() == "idle" and preview.frame_count() > 1, "the preview starts on the first animation")
	preview.variant += 1
	_check(preview.variant_name() == "cast", "the next variant is the next animation")
	preview.variant = (sinoi.variants as Array).size()
	_check(preview.variant == 0, "cycling past the last wraps to the first")
	preview.free()

	# The game's website, opened from the game, says so (issue #354).
	var site := Credits.link("website")
	_check(Credits.from_app(site) == site + "?src=inAppInfo", "the website link says it's from the game")
	_check(Credits.from_app(site + "#docs") == site + "?src=inAppInfo#docs", "before a #part")
	_check(Credits.from_app("https://husbandoutworld.com/") == "https://husbandoutworld.com/", "other sites' links are left alone")

	_test_texture_sizes("res://assets")

	if _failures == 0:
		print("All asset tests passed.")
	quit(1 if _failures > 0 else 0)


## No picture is wider or taller than 4096: plenty of phones and browsers take
## no bigger texture and draw it as solid black (the home screen went black for
## the 6 seconds its 9600-wide bottle bobbed past).
func _test_texture_sizes(dir: String) -> void:
	for f in DirAccess.get_files_at(dir):
		if f.get_extension() in ["png", "webp", "jpg", "svg"]:
			var tex := load(dir.path_join(f)) as Texture2D
			if tex != null:
				_check(maxi(tex.get_width(), tex.get_height()) <= 4096, "%s fits a 4096 texture (%d x %d)" % [f, tex.get_width(), tex.get_height()])
	for d in DirAccess.get_directories_at(dir):
		_test_texture_sizes(dir.path_join(d))


func _find(category: String, item_name: String) -> Dictionary:
	for item in AssetCatalog.items_in(category):
		if item.name == item_name:
			return item
	return {}


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		print("  FAIL ", label)
