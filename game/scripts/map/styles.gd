class_name Styles
extends RefCounted
## Looks Sinoi buys with balls at a kingdom's tailor shop (issue #576, part 2;
## opened with the button styles in #581). Not backpack items: what he owns
## and what's in use are in the save's `styles`, which a game over keeps (it's
## the player's, like the achievements), and on the device too (DEVICE_PATH;
## Deovandski: "do both. Both save and device."), so a new game, or a save
## from an older version (#514), keeps what was bought. Data: data/styles.json.
##
##   Styles.sold_at("Forway")             # the styles this place sells
##   Styles.buy(save, "sea_glass")        # pays and owns it (false: can't)
##   Styles.use(save, "sea_glass")        # every screen's buttons from now on
##   Styles.button_art()                  # the frames' file name start in use

const PATH := "res://data/styles.json"
const BUTTONS := "buttons"
## The mini-games' looks (issue #576): the fight box's shader.
const MINIGAMES := "minigames"
## The full-colour look, with the seasons (no style shader).
const FULL_COLOUR := "old_as_gabiro"
## The LCD look River Run draws itself (isometric segments over a printed
## backdrop), the default.
const LCD := "lcd"

## A look to show instead of the save's (Debug's look picker); "" for none.
static var preview := ""

## The device's copy, apart from the save (the tests point it elsewhere).
static var device_path := "user://styles.json"

static var _data: Dictionary = {}
static var _device: Dictionary = {}
static var _device_from := ""


static func config() -> Dictionary:
	if _data.is_empty():
		var file := FileAccess.open(PATH, FileAccess.READ)
		var parsed: Variant = JSON.parse_string(file.get_as_text()) if file != null else null
		_data = parsed if typeof(parsed) == TYPE_DICTIONARY else {}
	return _data


static func all() -> Array:
	return config().get("styles", [])


static func find(id: String) -> Dictionary:
	for s in all():
		if str(s.id) == id:
			return s
	return {}


## The tailor's sheet at `place` (issue #658): one animation in the colour
## of the town (Forway's black) or of its region, the illustrator's first
## (Sheet.open asks Art).
static func tailor_sheet(place: String) -> String:
	return "res://assets/placeholder/characters/tailor_" + cloth(place)


## The fishmonger at his stall at `place` (issue #822): the same colouring.
static func fishmonger_sheet(place: String) -> String:
	return "res://assets/placeholder/characters/fishmonger_" + cloth(place)


## The Nari Gel shop's vendor at `place` (issue #1071): the same colouring.
static func gel_vendor_sheet(place: String) -> String:
	return "res://assets/placeholder/characters/gel_vendor_" + cloth(place)


## The goods stall's vendor and the restaurant's cook at `place`: the same colouring.
static func goods_vendor_sheet(place: String) -> String:
	return "res://assets/placeholder/characters/goods_vendor_" + cloth(place)


static func cook_sheet(place: String) -> String:
	return "res://assets/placeholder/characters/cook_" + cloth(place)


## The colouring the town's people wear (#658): its own, else its region's
## (styles.json "tailor", which the fishmonger's stall follows too, #822).
static func cloth(place: String) -> String:
	var t: Dictionary = config().get("tailor", {})
	var colour := str(t.get("by_place", {}).get(place, ""))
	if colour == "":
		colour = str(t.get("by_region", {}).get(Market.region(place), t.get("default", "sanbi")))
	return colour


## The style of `kind` a new game uses.
static func default_of(kind: String) -> String:
	for s in all():
		if str(s.kind) == kind and bool(s.get("default", false)):
			return str(s.id)
	return ""


## What a new save starts with: nothing bought, the defaults in use.
static func new_record() -> Dictionary:
	return {"owned": [], BUTTONS: default_of(BUTTONS)}


## The styles `place` sells, in the data's order.
static func sold_at(place: String) -> Array:
	return all().filter(func(s): return (s.get("sold_at", []) as Array).has(place))


## Whether `place` has a tailor shop (a place button on the map).
static func has_shop(place: String) -> bool:
	return not sold_at(place).is_empty()


## The styles the shop at `place` shows, kind by kind: for each kind it
## sells, that kind's default (always free to pick again), then its stock.
static func shown_at(place: String) -> Array:
	var stock := sold_at(place)
	var out := []
	for kind in kinds():
		if not stock.any(func(s): return str(s.kind) == kind):
			continue
		out.append_array(all().filter(func(s): return str(s.kind) == kind and bool(s.get("default", false))))
		out.append_array(stock.filter(func(s): return str(s.kind) == kind))
	return out


## The kinds of style, in the data's order.
static func kinds() -> Array:
	var out := []
	for s in all():
		if not out.has(str(s.kind)):
			out.append(str(s.kind))
	return out


## The save's record, with what the device remembers added in: anything
## bought on this device is owned, and with nothing picked in the save, the
## device's picks are used.
static func _record(save: Dictionary) -> Dictionary:
	var r: Variant = save.get("styles")
	var fresh := typeof(r) != TYPE_DICTIONARY
	if fresh:
		r = new_record()
		save["styles"] = r
	var dev := device()
	var owned: Array = r.get("owned", [])
	for id in dev.get("owned", []):
		if not owned.has(id):
			owned.append(id)
	r["owned"] = owned
	if fresh:
		for kind in dev:
			if kind != "owned":
				r[kind] = dev[kind]
	return r


## The device's copy: {"owned": [...], "<kind>": id, ...}.
static func device() -> Dictionary:
	if _device_from != device_path:
		_device_from = device_path
		_device = {}
		if FileAccess.file_exists(device_path):
			var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(device_path))
			if typeof(parsed) == TYPE_DICTIONARY:
				_device = parsed
	return _device


static func _remember(save: Dictionary) -> void:
	_device = _record(save).duplicate(true)
	_device_from = device_path
	SafeFile.write(device_path, JSON.stringify(_device, "  "))


static func owns(save: Dictionary, id: String) -> bool:
	var s := find(id)
	return not s.is_empty() and (bool(s.get("default", false)) or (_record(save).get("owned", []) as Array).has(id))


## The id of the style of `kind` in use (the default if the saved one is gone).
static func active(save: Dictionary, kind: String) -> String:
	var id := str(_record(save).get(kind, ""))
	return id if owns(save, id) and str(find(id).get("kind", "")) == kind else default_of(kind)


## Pays for `id` and owns it. False when it's owned already, unknown, or he
## can't pay.
static func buy(save: Dictionary, id: String) -> bool:
	var s := find(id)
	if s.is_empty() or owns(save, id):
		return false
	var price := int(s.get("price", 0))
	if int(save.get("pearls", 0)) < price:
		return false
	save.pearls = int(save.get("pearls", 0)) - price
	var owned: Array = _record(save).get("owned", [])
	owned.append(id)
	_record(save)["owned"] = owned
	_remember(save)
	return true


## Puts an owned style in use. False when he doesn't own it.
static func use(save: Dictionary, id: String) -> bool:
	if not owns(save, id):
		return false
	_record(save)[str(find(id).kind)] = id
	_remember(save)
	return true


## The styles of `kind` he owns, the free default first (the Wardrobe).
static func owned_of(save: Dictionary, kind: String) -> Array:
	return all().filter(func(s): return str(s.kind) == kind and owns(save, str(s.id)))


## The kinds he can change: those with something besides the default.
static func wardrobe(save: Dictionary) -> Array:
	return kinds().filter(func(k): return owned_of(save, k).size() > 1)


## What draws a skin or a look joins this group and has a restyle().
const WEARS := "wears_styles"


## Dresses what's on the screen in the looks now in use, after a change in the
## Wardrobe (Settings, over any screen): the buttons, then every float, line,
## map, sky, boat and fight box showing.
static func dress(tree: SceneTree) -> void:
	var fresh: Theme = null
	for c in tree.root.find_children("*", "Control", true, false):
		var t: Theme = (c as Control).theme
		if t != null and t.has_meta("follows_style"):
			if fresh == null:
				fresh = UiTheme.build()
			(c as Control).theme = fresh
	tree.call_group(WEARS, "restyle")


## The start of the button frames' file name for the style in use ("button"
## for Driftwood), from the game's save; `save` for another save (the tests).
static func button_art(save: Variant = null) -> String:
	if save == null:
		save = _game_save()
	var s := find(active(save, BUTTONS))
	return str(s.get("art", "button"))


## The mini-games' look in use: Debug's preview, else the game's save.
static func look() -> String:
	if preview != "" and not find(preview).is_empty():
		return preview
	return active(_game_save(), MINIGAMES)


## A look's shader settings (styles.json "look"); {} for the full-colour one.
static func look_settings(id: String) -> Dictionary:
	return find(id).get("look", {})


## The skin of `kind` in use (#632: bobber, line, frame, map_paper, journal,
## sky, boat, egua), from the game's save: its whole entry in styles.json.
static func skin(kind: String) -> Dictionary:
	return find(active(_game_save(), kind))


## A kind's heading in the tailor shop.
static func kind_name(kind: String) -> String:
	match kind:
		BUTTONS: return TranslationServer.translate("Buttons")
		MINIGAMES: return TranslationServer.translate("Mini-games")
		"bobber": return TranslationServer.translate("Floats")
		"line": return TranslationServer.translate("Fishing lines")
		"frame": return TranslationServer.translate("Fight box frames")
		"map_paper": return TranslationServer.translate("Map paper")
		"journal": return TranslationServer.translate("Journal covers")
		"sky": return TranslationServer.translate("Home screen sky")
		"boat": return TranslationServer.translate("Boat paint")
		"egua": return TranslationServer.translate("Egua blankets")
	return kind


## The kind's icon, on its tab at the tailor's (issue #1070).
static func kind_icon(kind: String) -> Texture2D:
	match kind:
		"bobber": return HudIcons.icon("float")
		"line": return HudIcons.icon("hook")
		"frame": return HudIcons.icon("frame")
		"map_paper": return HudIcons.icon("globe")
		"journal": return HudIcons.icon("journal")
		"sky": return HudIcons.icon("day")
		"boat": return HudIcons.icon("deck")
		"egua": return Egua.icon("child")
		MINIGAMES: return HudIcons.icon("gamepad")
	return HudIcons.icon("styles")


static func of_kind(kind: String) -> Array:
	return all().filter(func(s): return str(s.kind) == kind)


static func _game_save() -> Dictionary:
	var tree := Engine.get_main_loop() as SceneTree
	var manager: Node = tree.root.get_node_or_null("SaveManager") if tree != null else null
	return manager.data if manager != null else {}
