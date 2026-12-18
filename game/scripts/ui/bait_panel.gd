class_name BaitPanel
extends OverlayPanel
## Pick the bait for the hook on a trip (issue #938): every kind of bait in
## the backpack, how many, and what it draws (Bait.draws). Hooking one spends
## what was on the hook before; it lasts Bait.bites() bites and goes on by
## itself after that while he carries more (Crafting.hook_bait).
##
##   var panel := BaitPanel.make(save, bag, here)   # here: the fish ids that bite here now
##   panel.hooked.connect(func(item): ...)
##   OverlayPanel.open(panel, self)

signal hooked(item: String)

var _save: Dictionary
var _bag: Backpack
var _here: Array = []


static func make(save: Dictionary, bag: Backpack, here: Array) -> BaitPanel:
	var p := BaitPanel.new()
	p._save = save
	p._bag = bag
	p._here = here
	return p


func build() -> void:
	super.build()
	var on := Crafting.bait_item(_save)
	box.add_child(label(tr("Bait"), 10, Color("ffd166")))
	if on != "":
		var left := Crafting.bait_left(_save)
		box.add_child(label(tr_n("On the hook: %s, for %d more bite.", "On the hook: %s, for %d more bites.", left) % [Bait.tr_name(on), left], 8, Color("eef6fa"), true))
	else:
		box.add_child(label(tr("Nothing on the hook."), 8, Color("eef6fa"), true))
	var first: Control = null
	for b in Bait.carried(_bag):
		var item := str(b.item)
		box.add_child(HSeparator.new())
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		var icon := TextureRect.new()
		icon.texture = FishCatalog.art(item, 16)
		icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		icon.custom_minimum_size = Vector2(16, 16)
		row.add_child(icon)
		var words := tr("%s ×%d") % [Bait.tr_name(item), int(b.count)]
		var name_label := label(words, 9, Color("f3e3b3"))
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(name_label)
		box.add_child(row)
		box.add_child(label(_draws_text(item), 7, Color("9fc3d6"), true))
		var here := _draws_here(item)
		if not here.is_empty():
			box.add_child(label(tr("Biting here now: %s.") % ", ".join(here), 7, Color("63c74d"), true))
		var button := UiParts.button(tr("Put it on the hook"), func(): _hook(item))
		button.disabled = item == on
		box.add_child(button)
		if first == null and not button.disabled:
			first = button
	box.add_child(HSeparator.new())
	box.add_child(UiParts.button(tr("Close"), close))
	if first != null and PadInput.uses_buttons():
		first.grab_focus.call_deferred()


## What a bait draws, in words.
func _draws_text(item: String) -> String:
	if not Bait.picks_fish(item):
		return tr("Bites come sooner.")
	return tr("Draws %s. Bites come sooner.") % ", ".join(_names(Bait.draws(item)))


## The fish it draws that bite here now.
func _draws_here(item: String) -> Array:
	return _names(Bait.draws(item).filter(func(id): return _here.has(id)))


func _names(ids: Array) -> Array:
	var out := []
	for id in ids:
		out.append(tr(str(FishCatalog.entry(str(id)).get("name", id))))
	return out


func _hook(item: String) -> void:
	if Crafting.hook_bait(_save, _bag, item):
		hooked.emit(item)
	close()
