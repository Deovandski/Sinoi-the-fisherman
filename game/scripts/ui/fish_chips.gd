class_name FishChips
extends HFlowContainer
## The weather's or the season's effect on the fish, as chips (issue #284;
## Deovandski, 2026-12-05: "Go with C, Chips! Perfect idea!"): the weather or
## season icon, then a small tile per fish with a badge in its corner: a
## green ▲ for more of it, a red ▼ for fewer, a grey ✕ for none; a hook with
## a red ▲ for harder fights or a green ▼ for easier. A fish Sinoi hasn't
## caught yet is a dark silhouette, unless his Fish sense covers it
## (Skills.sensed). Hold the row for the whole sentence (hold to explain,
## issue #247). Tap a fish for its pop-up, Sinoi saying it (FishPopup, issue
## #290; every chip row beside it that names the fish adds its line); tap
## the hook for the row's sentence. Wraps when it's long.
## With `positive_only` (the map's place pop-up and a trip, issue #494;
## Deovandski: "Only do the positive one because there's too many chips on
## screen") it shows only the fish there will be more of: the red ▼ and grey
## ✕ fish are left out, and holding the row still says the whole sentence.
##
##   var chips := FishChips.new(Weather.icon(kind), Weather.changes(kind), save,
##       Weather.label(kind), Weather.describe(kind), true)   # only the ▲ fish
##   chips.place = here        # the market the pop-up prices at (default: where Sinoi is)
##   chips.journal = false     # no Journal button where leaving would lose something
##   box.add_child(chips)

const UP := Color("4fd06b")
const DOWN := Color("ff5a5a")
const NONE := Color("8b9bb4")

var place := ""
var journal := true
var changes := {}
var icon: Texture2D
var title := ""
var _save := {}
var _explain: Explain


func _init(p_icon: Texture2D, p_changes: Dictionary, save: Dictionary, p_title := "", sentence := "", positive_only := false) -> void:
	icon = p_icon
	changes = p_changes
	title = p_title
	_save = save
	add_theme_constant_override("h_separation", 1)
	add_theme_constant_override("v_separation", 1)
	mouse_filter = Control.MOUSE_FILTER_STOP
	if icon != null:
		var pic := TextureRect.new()
		pic.texture = icon
		pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		pic.custom_minimum_size = Vector2(10, 14)
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(pic)
	var fight := int(changes.get("fight", 0))
	if fight != 0:
		var hook := Chip.new(HudIcons.icon("hook"), 1 if fight > 0 else -1, false, true)
		hook.tapped.connect(func():
			if _explain != null:
				_explain.fire())
		add_child(hook)
	for key in (["more"] if positive_only else ["more", "fewer", "none"]):
		var mark: int = {"more": 1, "fewer": -1, "none": 0}[key]
		for id in changes.get(key, []):
			var chip := Chip.new(_art(str(id)), mark, not _known(save, str(id)))
			chip.tapped.connect(open_fish.bind(str(id), mark))
			add_child(chip)
	# Nothing changes: say so beside the icon ("Fish bite as usual."). (Only
	# when nothing changes at all: fewer fish left out isn't "as usual".)
	if get_child_count() <= (1 if icon != null else 0) and sentence != "" and is_plain(changes):
		var plain := UiParts.small_label(Color("c0cbdc"))
		plain.text = sentence
		plain.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(plain)
	if title != "" or sentence != "":
		_explain = Explain.attach(self, title if title != "" else sentence, sentence if title != "" else "", icon)


## True when `p_changes` changes nothing: no fish and no fight.
static func is_plain(p_changes: Dictionary) -> bool:
	for key in ["more", "fewer", "none"]:
		if not (p_changes.get(key, []) as Array).is_empty():
			return false
	return int(p_changes.get("fight", 0)) == 0


## True when the row would show anything with `positive_only`: a fish with
## more of it, or a fight that changes.
static func has_positive(p_changes: Dictionary) -> bool:
	return not (p_changes.get("more", []) as Array).is_empty() or int(p_changes.get("fight", 0)) != 0


## What this row does to `id`: 1 more, -1 fewer, 0 none, null if nothing.
func mark_of(id: String) -> Variant:
	for key in ["more", "fewer", "none"]:
		if id in changes.get(key, []):
			return {"more": 1, "fewer": -1, "none": 0}[key]
	return null


## Opens the fish's pop-up (FishPopup): `mark` is what the tapped row does
## to it; every chip row beside this one that names the fish adds its line.
func open_fish(id: String, mark: int) -> FishPopup:
	var reasons := []
	var rows: Array = get_parent().get_children() if get_parent() != null else [self]
	for row in rows:
		if row is FishChips:
			var m: Variant = row.mark_of(id)
			if m != null:
				reasons.append({"icon": row.icon, "title": row.title, "mark": int(m)})
	return FishPopup.show_for(self, id, {
		"save": _save,
		"place": place if place != "" else str(_save.get("location", "")),
		"mark": mark,
		"reasons": reasons,
		"journal": journal,
	})


## True if Sinoi has caught this fish (any Hash fish, for "hash"), or his
## Fish sense covers it.
static func _known(save: Dictionary, id: String) -> bool:
	var journal: Dictionary = save.get("journal", {})
	var sensed := Skills.sensed(save)
	if id == "hash":
		for f in FishCatalog.entries():
			if f.has("hash_of") and (int(journal.get(f.id, {}).get("caught", 0)) > 0 or sensed.has(f.id)):
				return true
		return false
	return int(journal.get(id, {}).get("caught", 0)) > 0 or sensed.has(id)


static func _art(id: String) -> Texture2D:
	if id == "hash":   # every Hash fish: the Hash Sanbi's marker stands for them
		return FishCatalog.art("hash_sanbi", 12)
	return FishCatalog.art(id, 12)


## One tile: a 12 px picture and a badge. A quick tap (shorter than a hold,
## without sliding) sends `tapped`; the press still reaches the row, so
## holding explains the row as before.
class Chip extends Control:
	signal tapped

	var art: Texture2D
	var mark := 0          # 1 more, -1 fewer, 0 none
	var dark := false      # not caught yet: a silhouette
	var fight := false     # the hook: up is red (harder), down green (easier)

	func _init(p_art: Texture2D, p_mark: int, p_dark := false, p_fight := false) -> void:
		art = p_art
		mark = p_mark
		dark = p_dark
		fight = p_fight
		custom_minimum_size = Vector2(16, 14)
		mouse_filter = Control.MOUSE_FILTER_PASS
		set_meta("pad_focus", true)   # a controller can focus it and press A (PadInput, #520)

	var _down := -1
	var _at := Vector2.ZERO

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_down = Time.get_ticks_msec()
				_at = event.position
			elif _down >= 0:
				var quick := Time.get_ticks_msec() - _down < int(Explain.HOLD * 1000.0)
				_down = -1
				if quick:
					tapped.emit()
		elif event is InputEventMouseMotion and _down >= 0 and event.position.distance_to(_at) > Explain.SLOP:
			_down = -1

	func _draw() -> void:
		draw_rect(Rect2(0, 1, 15, 13), Color("22305a"))
		draw_rect(Rect2(0, 1, 15, 13), Color("3d5596"), false, 1.0)
		if art != null:
			var at := (Vector2(15, 13) - art.get_size()) / 2.0 + Vector2(0, 1)
			draw_texture(art, at.round(), Color(0.16, 0.18, 0.3) if dark else Color.WHITE)
		var x := 11.0
		match mark:
			1:   # ▲
				var c := DOWN if fight else UP
				draw_rect(Rect2(x + 2, 0, 1, 1), c)
				draw_rect(Rect2(x + 1, 1, 3, 1), c)
				draw_rect(Rect2(x, 2, 5, 1), c)
			-1:  # ▼
				var c := UP if fight else DOWN
				draw_rect(Rect2(x, 0, 5, 1), c)
				draw_rect(Rect2(x + 1, 1, 3, 1), c)
				draw_rect(Rect2(x + 2, 2, 1, 1), c)
			_:   # ✕
				for k in 4:
					draw_rect(Rect2(x + k, k, 1, 1), NONE)
					draw_rect(Rect2(x + 3 - k, k, 1, 1), NONE)
