class_name WaterChips
extends HFlowContainer
## A fish's waters as chips (issue #923; Deovandski: "List the water zones as
## chips instead"): one HintChip per World Lore water region the fish lives in
## (fish.json "habitat", waters.json ids), the ones Sinoi has caught it in
## first and in gold. A fish kept to named places ("places": the Dock Sanbi)
## gets a chip per place, and one that lives in any water of its kind (the
## Ptaina) a chip per kind ("Any ocean"). A water it is only also found in,
## fewer (#996), shows only once he has caught it there. Hold a chip (or Y on
## it) for its sentence: caught there or not, where Sinoi fishes it from, its
## Hash band.
##
## Only the first `limit` show, then a "+N" button that opens the rest
## (Deovandski picked "First 3 and a +N chip").
##
##   column.add_child(WaterChips.make(fish, Journal.entry_waters(entry)))
##
## The water and place names are the game's own (already translated: data in
## the POT); a fish with nothing to show gets an empty row.

const LIMIT := 3
const FRESH := Color("9fc3d6")
const SALT := Color("2ce8f5")
const GOLD := Color("ffd166")

var _all: Array = []   # [{icon, text, color, title, sentence}]
var _limit := LIMIT


static func make(fish: Dictionary, caught_waters: Array, limit := LIMIT) -> WaterChips:
	var row := WaterChips.new()
	row._all = chips_for(fish, caught_waters)
	row._limit = limit
	row._fill(false)
	return row


func _init() -> void:
	add_theme_constant_override("h_separation", 2)
	add_theme_constant_override("v_separation", 2)


func count() -> int:
	return _all.size()


func _fill(everything: bool) -> void:
	for c in get_children():
		c.queue_free()
	var shown := _all.size() if everything or _all.size() <= _limit + 1 else _limit
	for i in shown:
		var c: Dictionary = _all[i]
		add_child(HintChip.new(c.icon, c.text, c.color, c.title, c.sentence))
	if shown < _all.size():
		var more := UiParts.small_button("\u2066+%d\u2069" % (_all.size() - shown), func(): _open_all())   # kept as "+5" in Arabic too
		more.add_to_group("water_chips_more")
		add_child(more)


func _open_all() -> void:
	var had_focus := get_viewport() != null and get_viewport().gui_get_focus_owner() != null
	_fill(true)
	# A controller's focus was on "+N", which is gone: take it to the first chip.
	if had_focus and get_child_count() > 0:
		(get_child(0) as Control).grab_focus.call_deferred()


## The chips, as data (tests read it too).
static func chips_for(fish: Dictionary, caught_waters: Array) -> Array:
	var habitat: Array = fish.get("habitat", [])
	if not habitat.is_empty():
		var got := []
		var rest := []
		for w in habitat:
			(got if caught_waters.has(str(w)) else rest).append(str(w))
		# A water it is only also found in shows once he has caught it there (#996).
		for w in fish.get("also", []):
			if caught_waters.has(str(w)):
				got.append(str(w))
		var out := []
		for w in got + rest:
			out.append(_water_chip(w, got.has(w)))
		return out
	var places: Array = fish.get("places", [])
	if not places.is_empty():
		var got := []
		var rest := []
		for p in places:
			var here := false
			for f in Travel.fishing(str(p)):
				if caught_waters.has(str(f.get("water", ""))):
					here = true
			(got if here else rest).append(str(p))
		var out := []
		for p in got + rest:
			out.append(_place_chip(p, got.has(p)))
		return out
	var out := []
	for k in fish.get("waters", []):
		out.append(_kind_chip(str(k), fish))
	return out


static func _water_chip(id: String, got: bool) -> Dictionary:
	var w := Waters.entry(id)
	var salt := str(w.get("group", "")) == "salt"
	var name := TranslationServer.translate(str(w.get("name", id)))
	var lines := [TranslationServer.translate("You've caught it here.") if got else TranslationServer.translate("Not caught here yet.")]
	var from := fished_from(id)
	if not from.fish.is_empty():
		lines.append(TranslationServer.translate("Fished from %s.") % ", ".join(from.fish))
	if not from.sail.is_empty():
		lines.append(TranslationServer.translate("Sailed to from %s.") % ", ".join(from.sail))
	if from.fish.is_empty() and from.sail.is_empty():
		lines.append(TranslationServer.translate("Sinoi doesn't fish here."))
	if w.has("band"):
		lines.append(TranslationServer.translate("Hash band %d.") % int(w.band))
	return {"icon": HudIcons.icon("ocean" if salt else "lake"), "text": name, "color": GOLD if got else (SALT if salt else FRESH),
		"title": name, "sentence": " ".join(lines), "water": id, "got": got}


static func _place_chip(id: String, got: bool) -> Dictionary:
	var name := TranslationServer.translate(str(Travel.place(id).get("name", id)))
	var line := TranslationServer.translate("You've caught it here.") if got else TranslationServer.translate("Not caught here yet.")
	return {"icon": HudIcons.icon("pin"), "text": name, "color": GOLD if got else FRESH, "title": name, "sentence": line, "place": id, "got": got}


static func _kind_chip(kind: String, fish: Dictionary) -> Dictionary:
	var text := kind
	match kind:
		"ocean": text = TranslationServer.translate("Any ocean")
		"shore": text = TranslationServer.translate("Any shore")
		"lake": text = TranslationServer.translate("Any lake")
		"river": text = TranslationServer.translate("Any river")
	var region := TranslationServer.translate(str(fish.get("region", "")))
	return {"icon": HudIcons.icon(kind), "text": text, "color": SALT if kind in ["ocean", "shore"] else FRESH,
		"title": text, "sentence": region, "kind": kind, "got": false}


## Where Sinoi fishes water `id` from (places he goes to, by name): from the
## shore or a boat ("fish"), and sailing out to it as a sea zone ("sail").
static func fished_from(id: String) -> Dictionary:
	var fish := []
	var sail := []
	for p in Travel.places():
		var pid := str(p.id)
		if Travel.off_limits(pid):
			continue
		var name := TranslationServer.translate(str(p.get("name", pid)))
		for f in Travel.fishing(pid):
			if str(f.get("water", "")) == id and not fish.has(name):
				fish.append(name)
			for z in f.get("zones", []):
				if str(z.get("water", "")) == id and str(z.get("water", "")) != str(f.get("water", "")) and not sail.has(name):
					sail.append(name)
	return {"fish": fish, "sail": sail}
