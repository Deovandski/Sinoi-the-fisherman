class_name IntroCard
extends RefCounted
## The intro quest line's cards (issue #887; IntroQuests, data/intro_quests.json):
## Zico Half-Cruro saying hi with his gift for Itanema, Itanema wanting Finger
## Cakes, and "What to do next?" at the end. A CatchDialog with the card's
## animation, its words and its button; the button hands the next stage out
## (IntroQuests.advance). The end card's button opens the Journal, and it
## has an X too.
##
##   IntroCard.show_due(self)   # the card due now, if any; true when one opened

const PLACEHOLDER := "res://assets/placeholder/"
const FRAME_SECONDS := 0.3


## Opens the card due now over `host` (its scene). False when none is due,
## or another card is already up.
static func show_due(host: Node) -> bool:
	var keeper := host.get_node_or_null("/root/SaveManager")
	if keeper == null or not host.is_inside_tree():
		return false
	var id := IntroQuests.due_card(keeper.data)
	if id == "":
		return false
	for c in host.get_children():
		if c is CatchDialog and c.visible:
			return false   # one card at a time
	open(host, id)
	return true


## Opens card `id` over `host`, due or not (the cards' check in text_fit).
## Its button (and the end card's X) is IntroQuests.advance.
static func open(host: Node, id: String) -> CatchDialog:
	var keeper := host.get_node_or_null("/root/SaveManager")
	var c := IntroQuests.card(id)
	var dialog := CatchDialog.new()
	host.add_child(dialog)
	var lines := [art(c)] + (c.get("lines", []) as Array).map(func(l): return TranslationServer.translate(str(l)))
	if c.has("item"):
		var gift := TextureRect.new()
		gift.texture = FishCatalog.art(str(c.item), 32)
		gift.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		gift.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		gift.custom_minimum_size = Vector2(32, 32)
		lines.append(gift)
	var done := func():
		if keeper != null:
			IntroQuests.advance(keeper.data)
			keeper.save_local()
		dialog.queue_free()
	dialog.chosen.connect(func(_i: int):
		done.call()
		if id == "end":
			JournalBack.scene = host.scene_file_path if host.scene_file_path != "" else "res://scenes/play_map.tscn"
			host.get_tree().change_scene_to_file("res://scenes/journal.tscn"), CONNECT_ONE_SHOT)
	dialog.open(null, TranslationServer.translate(str(c.get("title", ""))), lines, [TranslationServer.translate(str(c.get("button", "OK")))])
	if id == "end":
		dialog.closable(done)
	Sound.play("fanfare" if id != "end" else "ui_tap")
	return dialog


## The card's animation: a placeholder sheet's tag (Zico), or pictures in
## turn (Itanema). Still on its first frame with Reduce flashing and motion.
static func art(c: Dictionary) -> Control:
	if c.has("icon"):
		var still := TextureRect.new()
		still.texture = IntroQuests.icon(c.icon)
		still.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		still.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		still.custom_minimum_size = Vector2(16, 16)
		return still
	if c.has("sheet"):
		var r := SinoiReaction.new()
		r.sheet = PLACEHOLDER + str(c.sheet)
		r.tag = str(c.get("tag", "idle"))
		return r
	var pic := TextureRect.new()
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	var frames: Array = (c.get("frames", []) as Array).map(func(p): return Art.tex(PLACEHOLDER + str(p))).filter(func(t): return t != null)
	if frames.is_empty():
		return pic
	pic.texture = frames[0]
	pic.custom_minimum_size = (frames[0] as Texture2D).get_size()
	if frames.size() > 1 and not AccessSettings.calm:
		var timer := Timer.new()
		timer.wait_time = FRAME_SECONDS
		timer.autostart = true
		var at := [0]
		timer.timeout.connect(func():
			at[0] = (at[0] + 1) % frames.size()
			pic.texture = frames[at[0]])
		pic.add_child(timer)
	return pic
