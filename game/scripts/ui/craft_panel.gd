class_name CraftPanel
extends Control
## The craft bench (issue #351): every recipe Sinoi knows, what it takes and
## what it does, and a Craft button that plays its craft game. Opened over
## the screen where he stopped: the inn, a city's place pop-up, a fire on
## the road, a boat (Crafting). Back closes it, except during a craft game.
##
##   var bench := CraftPanel.open(self, tr("At the inn"))
##   bench.closed.connect(func(): ...)

## Closed (by back or its button). `outcome` is what a new day brought
## while he crafted ("threat", "lost": the caller goes on to it; "" else).
signal closed(outcome: String)

## The first tab (ShopFrame, issue #1070); the others are what a recipe is
## for (crafting.json "for": trip, food, sell).
const CLEAN := "clean"

var where := ""
var _save: Dictionary
var _bag: Backpack
var _frame: ShopFrame
var _counter: CounterArt
var _note := ""
var _note_color := Color("ffd166")
var _note_value := 0
var _run: LandGameRun
var _outcome := ""
var at := ""   # where the bench is: "fire", "town", "deck" (issue #753: some recipes only by a fire)
var _spent := 0   # what went into the craft in the game, for its worth (issue #757)


## Opens the bench over the screen `from` is on. `where_text` is its
## first line ("At the inn", "By the fire"). Every recipe shows; the ones he
## can't make are greyed out with why (why_not).
static func open(from: Node, where_text := "", at_place := "") -> CraftPanel:
	var panel := CraftPanel.new()
	panel.where = where_text
	panel.at = at_place
	var host: Node = from.get_tree().current_scene if from.get_tree().current_scene != null else from.get_tree().root
	host.add_child(panel)
	return panel


func _ready() -> void:
	add_to_group("closes_on_back")   # back closes it (BackNav, issue #108)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = UiTheme.build()
	_save = get_node("/root/SaveManager").data
	_bag = Bags.backpack(_save.play)
	Crafting.notice(_save, _bag)
	_frame = ShopFrame.new(tr("Craft"), tr("< Back"), close)
	_frame.fill = _fill
	add_child(_frame)
	_counter = CounterArt.new()
	_frame.picture(_counter)
	move_to_front()
	_build()


## Back: closes the bench, but not in the middle of a craft game.
func close() -> void:
	if _run != null:
		return
	get_node("/root/SaveManager").save_local()
	closed.emit(_outcome)
	queue_free()


func pad_first() -> Control:
	return _frame.first()


func _build() -> void:
	_frame.clear_side()
	var energy := int(_save.play.get("energy", 0))
	if _note != "":
		_frame.say(_note, _note_color)
		if _note_value > 0:
			_frame.side.add_child(Money.text(tr("Worth %s"), [_note_value], 7, Color("ffd166")))
	else:
		var lines := []
		if where != "":
			lines.append(where)
		lines.append(tr("Each craft takes a timehunk of his time and energy. A failed craft loses what went into it."))
		_frame.say(" ".join(lines), Color("c0cbdc"), 7)
	_frame.say(tr_n("%d energy bar left", "%d energy bars left", energy) % energy, Color("63c74d") if energy > 0 else Color("f6757a"), 7)
	var on := _effects_line()
	if on != "":
		_frame.say(on, Color("b5e6ff"), 7)
	var words := {
		CLEAN: [tr("Clean"), FishCatalog.art(str(Crafting.clean_rules().get("meal", "junk_fish_meal")), 16), Color("8fd3ff"), tr("Cut a fish into Fish Meal and its parts, or take a treasure apart.")],
		"trip": [tr("For trips"), HudIcons.icon("hook"), Color("feae34"), tr("Bait, gear and charms that work by themselves on a trip or on the road.")],
		"food": [tr("Food"), HudIcons.icon("eat"), Color("63c74d"), tr("Snacks and drinks that give energy back.")],
		"sell": [tr("To sell"), HudIcons.icon("market"), Color("b55088"), tr("Worth more made than what goes into them.")],
	}
	var list := []
	var start := ""
	for kind in words:
		var ready := _ready_in(kind)
		if start == "" and ready > 0:
			start = kind   # the first tab with something he can make now
		var w: Array = words[kind]
		list.append({"id": kind, "icon": w[1], "text": w[0], "color": w[2], "badge": str(ready) if ready > 0 else "", "about": {"title": w[0], "text": w[3]}})
	_frame.show_tabs(list, start)


## How many things he can make now in a tab.
func _ready_in(kind: String) -> int:
	if kind == CLEAN:
		return (1 if Crafting.can_clean(_save, _bag) else 0) + (0 if Crafting.apartable(_bag).is_empty() else 1)
	return _recipes(kind).filter(func(r): return Crafting.known(_save).has(r) and Crafting.can_make(_save, _bag, r, at)).size()


## A tab's recipes: what he can make now, then the ones he knows, then the
## rest, greyed out with why (Deovandski, on #507).
func _recipes(kind: String) -> Array:
	var known := Crafting.known(_save)
	var all := Crafting.recipes().filter(func(r): return str(r.get("for", "sell")) == kind)
	var can := all.filter(func(r): return known.has(r) and Crafting.can_make(_save, _bag, r, at))
	var out := can.duplicate()
	out.append_array(all.filter(func(r): return known.has(r) and not can.has(r)))
	out.append_array(all.filter(func(r): return not known.has(r)))
	return out


func _fill(kind: String, body: VBoxContainer) -> void:
	if kind == CLEAN:
		var apart := Crafting.apartable(_bag)
		_counter.show_things([FishCatalog.art(str(Crafting.clean_rules().get("meal", "junk_fish_meal")), 16)] + Crafting.cleanable(_bag).map(func(p): return FishCatalog.art(str(p.item), 16)))
		_add_clean(body)
		if not apart.is_empty():   # issue #960: only while he carries one
			body.add_child(ShopFrame.rule())
			_add_apart(apart, body)
		return
	var known := Crafting.known(_save)
	var recipes := _recipes(kind)
	_counter.show_things(recipes.map(func(r): return FishCatalog.art(_picture_of(r), 16)))
	for i in recipes.size():
		if i > 0:
			body.add_child(ShopFrame.rule())
		body.add_child(_card(recipes[i], known.has(recipes[i])))


## What a craft has left on the line: cut bait, the Rakuja gel.
func _effects_line() -> String:
	var parts := []
	var bait := Crafting.bait_left(_save)
	if bait > 0:
		parts.append(tr_n("Cut bait on the hook: %d more bite comes sooner.", "Cut bait on the hook: %d more bites come sooner.", bait) % bait)
	if Crafting.has_gel(_save):
		parts.append(tr("Rakuja gel on the reel: snow doesn't make fights harder until this fishing trip ends."))
	return " ".join(parts)


func _card(r: Dictionary, known: bool) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 1)
	if not known:
		col.modulate = Color(1, 1, 1, 0.6)
	col.add_child(ShopFrame.heading(FishCatalog.art(_picture_of(r), 16), tr(str(r.name))))
	var takes := []
	var from: Dictionary = r.get("from", {})
	for id in from:
		takes.append(tr("%d %s (%d held)") % [int(from[id]), material_name(r, str(id)), Crafting.held_for(_bag, r, str(id))])
	col.add_child(UiParts.paragraph(tr("Takes: %s") % ", ".join(takes), 7, Color("c0cbdc")))
	col.add_child(UiParts.paragraph(tr(str(r.get("what", ""))), 7, Color("9fc3d6")))
	var game: Dictionary = Crafting.game(str(r.game))
	col.add_child(UiParts.paragraph(tr("Craft game: %s") % tr(str(game.get("name", r.game))), 7, Color("b55088")))
	var b := UiParts.button(tr("Craft"), func(): _craft(r), 8)
	b.disabled = not known or not Crafting.can_make(_save, _bag, r, at)
	b.set_meta("recipe", str(r.id))
	col.add_child(b)
	var why := why_not(_save, _bag, r, known, at)
	if why != "":
		var note := UiParts.paragraph(why, 7, Color("f6a66f"))
		note.set_meta("why", str(r.id))
		col.add_child(note)
	return col


## Clean the Catch (issue #745): a fish with parts in, Fish Meal and its
## parts out. One button per kind of fish and quality he holds.
func _add_clean(col: VBoxContainer) -> void:
	var fish := Crafting.cleanable(_bag)
	col.add_child(ShopFrame.heading(FishCatalog.art(str(Crafting.clean_rules().get("meal", "junk_fish_meal")), 16), tr("Clean the Catch")))
	col.add_child(UiParts.paragraph(tr("Takes: one fish with parts (%d held)") % fish.size(), 7, Color("c0cbdc")))
	col.add_child(UiParts.paragraph(tr("Cut a fish into Fish Meal and its parts, worth a bit more than the whole fish between them."), 7, Color("9fc3d6")))
	var game: Dictionary = Crafting.game(Crafting.clean_game())
	col.add_child(UiParts.paragraph(tr("Craft game: %s") % tr(str(game.get("name", Crafting.clean_game()))), 7, Color("b55088")))
	var energy := int(_save.play.get("energy", 0)) >= Crafting.bars()
	var groups := {}
	for p in fish:
		var key := "%s|%d" % [p.item, int(p.get("data", {}).get("quality", 0))]
		if not groups.has(key):
			groups[key] = p
	for key in groups:
		var p: Dictionary = groups[key]
		var name := tr(str(FishCatalog.entry(str(p.item)).get("name", p.item)))
		var quality := tr(Crafting.quality_name(int(p.get("data", {}).get("quality", 0))))
		var b := UiParts.button(tr("Clean: %s (%s)") % [name, quality], func(): _clean(p), 8)
		b.disabled = not energy
		b.set_meta("clean", str(p.item))
		col.add_child(b)
	var why := ""
	if fish.is_empty():
		why = tr("No fish with parts in the backpack.")
	elif not energy:
		why = tr("No energy left.")
	if why != "":
		col.add_child(UiParts.paragraph(why, 7, Color("f6a66f")))


## Take a treasure apart (issue #960): free and at once, for the treasures
## it's made of.
func _add_apart(apart: Array, col: VBoxContainer) -> void:
	col.add_child(ShopFrame.heading(FishCatalog.art("junk_loose_pearl", 16), tr("Take It Apart")))
	col.add_child(UiParts.paragraph(tr("Free and at once: a treasure back into what it's made of, for crafting or to sell apart."), 7, Color("9fc3d6")))
	var seen := {}
	for p in apart:
		if seen.has(str(p.item)):
			continue
		seen[str(p.item)] = true
		var parts := []
		var into := Crafting.apart_of(str(p.item))
		for id in into:
			var n := int(into[id])
			parts.append(tr(str(Junk.entry(str(id)).get("name", id))) + ("" if n == 1 else " ×%d" % n))
		var b := UiParts.button(tr("Take apart: %s") % tr(str(Junk.entry(str(p.item)).get("name", p.item))), func(): _take_apart(p), 8)
		b.set_meta("apart", str(p.item))
		col.add_child(b)
		col.add_child(UiParts.paragraph(tr("Into: %s") % ", ".join(parts), 7, Color("c0cbdc")))


func _take_apart(piece: Dictionary) -> void:
	var name := tr(str(Junk.entry(str(piece.item)).get("name", piece.item)))
	var made := Crafting.take_apart(_save, _bag, piece)
	if made.is_empty():
		return
	get_node("/root/SaveManager").save_local()
	Sound.play("pack")
	var names := []
	var value := 0
	var packed := true
	for it in made:
		names.append(tr(str(Junk.entry(str(it.item)).get("name", it.item))))
		value += int(it.value)
		packed = packed and bool(it.packed)
	_note = tr("Sinoi took the %s apart: %s.") % [name, ", ".join(names)]
	if not packed:
		_note += " " + tr("Not all of it fit in the backpack: the rest is in his hands.")
	_note_color = Color("ffd166")
	_note_value = value
	_build()


func _clean(piece: Dictionary) -> void:
	if _run != null or not Crafting.can_clean(_save, _bag):
		return
	var spent := Crafting.start_clean(_save, _bag, piece)
	if spent.is_empty():
		return
	if str(spent.get("outcome", "")) != "" and _outcome == "":
		_outcome = str(spent.outcome)
	var fish_data: Dictionary = spent.fish
	get_node("/root/SaveManager").save_local()
	Sound.play("pack")
	_run = LandGameRun.new()
	_run.stage_top = 18.0
	add_child(_run)
	var id := Crafting.clean_game()
	_run.hold = FightStage.first_time_hold(_save, "land:" + id)
	_run.start(id, tr(str(Crafting.game(id).get("name", id))))
	_run.finished.connect(func(won: bool): _done_clean(fish_data, won), CONNECT_ONE_SHOT)


func _done_clean(fish_data: Dictionary, won: bool) -> void:
	var made := Crafting.clean(_save, _bag, fish_data, won)
	get_node("/root/SaveManager").save_local()
	await get_tree().create_timer(1.0).timeout
	_run.queue_free()
	_run = null
	_note = clean_words(fish_data, made)
	_note_color = Color("ffd166") if won else Color("f6757a")
	_note_value = int(made.value)
	if _outcome == "threat" or _outcome == "lost":
		close()
		return
	_build()


## The line after a cleaning ("Sinoi cleaned the Sanbi: Fish Meal, Sanbi
## Scales.").
static func clean_words(fish_data: Dictionary, made: Dictionary) -> String:
	var fish := TranslationServer.translate(str(FishCatalog.entry(str(fish_data.get("fish", ""))).get("name", "")))
	if not bool(made.won):
		return TranslationServer.translate("The cleaning went wrong: the %s is lost.") % fish
	var names := []
	for it in made.items:
		names.append(TranslationServer.translate(str(Junk.entry(str(it.item)).get("name", it.item))))
	var words := TranslationServer.translate("Sinoi cleaned the %s: %s.") % [fish, ", ".join(names)]
	if not bool(made.packed):
		words += " " + TranslationServer.translate("Not all of it fit in the backpack: the rest is in his hands.")
	return words


## A material's name, with what can stand in for it ("Empty Nari Gel Vial
## or Cocona Shell", issue #750).
static func material_name(r: Dictionary, id: String) -> String:
	var names := []
	for o in Crafting.options(r, id):
		var e := Junk.entry(o) if Junk.is_junk(o) else FishCatalog.entry(o)   # Salted Sabala takes a fish (#753)
		names.append(TranslationServer.translate(str(e.get("name", o))))
	var out: String = names[0]
	for i in range(1, names.size()):
		out = TranslationServer.translate("%s or %s") % [out, names[i]]
	return out


## Why `r` can't be made now, in a few words ("" when it can): he has never
## held what it takes, he's missing some of it, or he has no energy left.
static func why_not(save: Dictionary, bag: Backpack, r: Dictionary, known: bool, at := "") -> String:
	var from: Dictionary = r.get("from", {})
	if not known:
		var unseen := []
		for id in from:
			if not Crafting.options(r, str(id)).any(func(o): return Crafting.seen(save).has(o)):
				unseen.append(material_name(r, str(id)))
		return TranslationServer.translate("Not known yet: Sinoi has never held %s.") % ", ".join(unseen)
	var missing := []
	for id in from:
		var short := int(from[id]) - Crafting.held_for(bag, r, str(id))
		if short > 0:
			missing.append("%d %s" % [short, material_name(r, str(id))])
	if not missing.is_empty():
		return TranslationServer.translate("Missing: %s.") % ", ".join(missing)
	if int(save.get("play", {}).get("energy", 0)) < Crafting.bars():
		return TranslationServer.translate("No energy left.")
	if not Crafting.made_here(r, at):
		return TranslationServer.translate("Only by a fire on the road.") if (r.get("where", []) as Array) == ["fire"] else TranslationServer.translate("Only by a fire on the road, or in a town.")
	return ""


## The picture on a recipe's card: what it makes, else its first material.
func _picture_of(r: Dictionary) -> String:
	if str(r.get("makes", "")) != "":
		return str(r.makes)
	return str((r.get("from", {}) as Dictionary).keys()[0])


func _craft(r: Dictionary) -> void:
	if _run != null or not Crafting.can_make(_save, _bag, r, at):
		return
	var spent := Crafting.start(_save, _bag, r, at)
	if spent.is_empty():
		return
	if str(spent.get("outcome", "")) != "" and _outcome == "":
		_outcome = str(spent.outcome)
	_spent = int(spent.get("spent", 0))
	get_node("/root/SaveManager").save_local()
	Sound.play("pack")
	_run = LandGameRun.new()
	_run.stage_top = 18.0
	add_child(_run)
	var id := str(r.game)
	_run.hold = FightStage.first_time_hold(_save, "land:" + id)
	_run.start(id, tr(str(Crafting.game(id).get("name", id))))
	_run.finished.connect(func(won: bool): _done(r, won), CONNECT_ONE_SHOT)


func _done(r: Dictionary, won: bool) -> void:
	var made := Crafting.finish(_save, _bag, r, won, _run.time_share(), _spent)
	get_node("/root/SaveManager").save_local()
	await get_tree().create_timer(1.0).timeout
	_run.queue_free()
	_run = null
	_note = result_words(r, made)
	_note_color = Color("ffd166") if won else Color("f6757a")
	_note_value = int(made.value)
	# A new day came while he crafted, and it brought trouble: on to it.
	if _outcome == "threat" or _outcome == "lost":
		close()
		return
	_build()


## The line after a craft ("Sinoi made a Braided Rope (Great).").
static func result_words(r: Dictionary, made: Dictionary) -> String:
	var name := TranslationServer.translate(str(r.name))
	if not bool(made.won):
		return TranslationServer.translate("The %s didn't come out: what went into it is lost.") % name
	var quality := TranslationServer.translate(Crafting.quality_name(int(made.quality)))
	if str(made.get("item", "")) != "" and (r.has("roll") or r.has("bitter")):   # what came out of it (issue #753)
		name = TranslationServer.translate(str(Junk.entry(str(made.item)).get("name", made.item)))
	var words := TranslationServer.translate("Sinoi made a %s (%s).") % [name, quality]
	if not bool(made.packed):
		words += " " + TranslationServer.translate("No room for it in the backpack: it's in his hands.")
	return words
