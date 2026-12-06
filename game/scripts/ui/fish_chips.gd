class_name FishChips
extends HFlowContainer
## The weather's or the season's effect on the fish, as chips (issue #284;
## Deovandski, 2026-12-05: "Go with C, Chips! Perfect idea!"): the weather or
## season icon, then a small tile per fish with a badge in its corner: a
## green ▲ for more of it, a red ▼ for fewer, a grey ✕ for none; a hook with
## a red ▲ for harder fights or a green ▼ for easier. A fish Sinoi hasn't
## caught yet is a dark silhouette, unless his Fish sense covers it
## (Skills.sensed). Hold the row for the whole sentence (hold to explain,
## issue #247). Wraps when it's long.
##
##   box.add_child(FishChips.new(Weather.icon(kind), Weather.changes(kind), save,
##       Weather.label(kind), Weather.describe(kind)))

const UP := Color("4fd06b")
const DOWN := Color("ff5a5a")
const NONE := Color("8b9bb4")


func _init(icon: Texture2D, changes: Dictionary, save: Dictionary, title := "", sentence := "") -> void:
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
		add_child(Chip.new(HudIcons.icon("hook"), 1 if fight > 0 else -1, false, true))
	for key in ["more", "fewer", "none"]:
		var mark: int = {"more": 1, "fewer": -1, "none": 0}[key]
		for id in changes.get(key, []):
			add_child(Chip.new(_art(str(id)), mark, not _known(save, str(id))))
	# Nothing changes: say so beside the icon ("Fish bite as usual.").
	if get_child_count() <= (1 if icon != null else 0) and sentence != "":
		var plain := UiParts.small_label(Color("c0cbdc"))
		plain.text = sentence
		plain.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(plain)
	if title != "" or sentence != "":
		Explain.attach(self, title if title != "" else sentence, sentence if title != "" else "", icon)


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


## One tile: a 12 px picture and a badge.
class Chip extends Control:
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
		mouse_filter = Control.MOUSE_FILTER_IGNORE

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
