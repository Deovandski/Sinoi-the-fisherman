class_name Styles
extends RefCounted
## Looks Sinoi buys with balls at a kingdom's style shop (issue #576, part 2;
## opened with the button styles in #581). Not backpack items: what he owns
## and what's in use are in the save's `styles`, which a game over keeps (it's
## the player's, like the achievements). Data: data/styles.json.
##
##   Styles.sold_at("Forway")             # the styles this place sells
##   Styles.buy(save, "sea_glass")        # pays and owns it (false: can't)
##   Styles.use(save, "sea_glass")        # every screen's buttons from now on
##   Styles.button_art()                  # the frames' file name start in use

const PATH := "res://data/styles.json"
const BUTTONS := "buttons"

static var _data: Dictionary = {}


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


## Whether `place` has a style shop (a place button on the map).
static func has_shop(place: String) -> bool:
	return not sold_at(place).is_empty()


## The styles the shop at `place` shows: the defaults (always free to pick
## again) and its own stock.
static func shown_at(place: String) -> Array:
	var out := all().filter(func(s): return bool(s.get("default", false)))
	out.append_array(sold_at(place))
	return out


static func _record(save: Dictionary) -> Dictionary:
	var r: Variant = save.get("styles")
	if typeof(r) != TYPE_DICTIONARY:
		r = new_record()
		save["styles"] = r
	return r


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
	return true


## Puts an owned style in use. False when he doesn't own it.
static func use(save: Dictionary, id: String) -> bool:
	if not owns(save, id):
		return false
	_record(save)[str(find(id).kind)] = id
	return true


## The start of the button frames' file name for the style in use ("button"
## for Driftwood), from the game's save; `save` for another save (the tests).
static func button_art(save: Variant = null) -> String:
	if save == null:
		var tree := Engine.get_main_loop() as SceneTree
		var manager: Node = tree.root.get_node_or_null("SaveManager") if tree != null else null
		save = manager.data if manager != null else {}
	var s := find(active(save, BUTTONS))
	return str(s.get("art", "button"))
