extends Node
## Pictures for Tight Lines, the magazine guide (issue #1167): every fish game
## and land game as its lesson shows it, played by the CPU, and every
## achievement's medal. Taken from the game's own drawing, so nothing is drawn
## twice. tools/magazine_shots.py runs it under a virtual display:
##   python3 tools/magazine_shots.py
## By hand: godot --path game --rendering-driver opengl3 res://tests/magazine_shots.tscn -- <folder>
## writes <folder>/game_<id>.png (120 x 120), <folder>/land_<id>.png and
## <folder>/medal_<id>.png (32 x 32; a hidden one as its question mark).

const SIDE := 120
const STEP := 1.0 / 60.0
## How far into the lesson to look: past its first moves, before its end.
const MOMENTS := [0.2, 0.35, 0.5, 0.65, 0.8]

var _out := "user://magazine_shots"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		_out = args[0]
	DirAccess.make_dir_recursive_absolute(_out)
	var ids := {}
	for m in FightCatalog.entries():
		if not bool(m.get("land_only", false)) and not bool(m.get("dev", false)):
			ids["game_" + str(m.id)] = FightCatalog.create(str(m.id), SIDE, {}, 0.35)
	for g in LandGames.entries():
		if LandGames.is_craft(str(g.id)):
			continue   # the crafting page shows what's made instead
		ids["land_" + str(g.id)] = LandGames.create(str(g.id), SIDE, {}, 0.35)
	# Nothing is drawn while a lesson is worked out, only the frames that are
	# saved: no GPU in the container that runs this.
	RenderingServer.render_loop_enabled = false
	for key in ids:
		await _shot(key, ids[key])
	for a in Achievements.all():
		AchievementMedals.image(a, "hidden" if bool(a.get("hidden", false)) else "unlocked").save_png(_out.path_join("medal_%s.png" % a.id))
	print("MAGAZINE SHOTS %d" % ids.size())
	get_tree().quit()


func _shot(key: String, mode: FightMode) -> void:
	seed(7)   # the same picture every time
	if mode == null:
		push_error("magazine_shots: no mode for %s" % key)
		return
	var view := SubViewport.new()
	view.size = Vector2i(SIDE, SIDE)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	var preview := ModePreview.new()
	view.add_child(preview)
	preview.size = Vector2(SIDE, SIDE)
	preview.show_mode(mode, SIDE)
	var lesson := preview.lesson
	while not lesson.rehearse(1000000):
		pass
	preview.set_process(false)
	preview._hands.visible = false   # the finger would hide the best part
	# A few moments of the lesson; the busiest one is the picture.
	var best: Image = null
	var most := -1
	var t := 0.0
	for at in MOMENTS:
		while t < lesson.length() * at and not lesson.finished:
			lesson.tick(STEP)
			t += STEP
		if lesson.finished:
			break
		preview._pad.queue_redraw()
		RenderingServer.render_loop_enabled = true
		for i in 3:
			await RenderingServer.frame_post_draw
		RenderingServer.render_loop_enabled = false
		var shot := view.get_texture().get_image()
		var n := _busy(shot)
		if n > most:
			most = n
			best = shot
	best.save_png(_out.path_join(key + ".png"))
	view.queue_free()


## How many pixels aren't the picture's own ground (its commonest colour).
func _busy(img: Image) -> int:
	var seen := {}
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y).to_rgba32()
			seen[c] = int(seen.get(c, 0)) + 1
	return img.get_width() * img.get_height() - int(seen.values().max())
