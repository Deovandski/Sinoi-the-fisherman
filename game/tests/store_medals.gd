extends SceneTree
## Writes every achievement's medal for the stores (issue #517), from the same
## code the game draws them with, so they're never drawn twice. Run by
## tools/achievement_store.py, which adds Play's import files around them:
##
##   godot --headless --path game -s res://tests/store_medals.gd -- <folder> [<sheet.png>]
##
## Into <folder>:
##   play/<id>.png         512 x 512 (x16), transparent corners, for Google Play
##   game-center/<id>.png  1024 x 1024 (x32), RGB, for Game Center
##   achievements.json     what Play's import needs: name, description, points,
##                         hidden, and the steps of the ones that take many
## <sheet.png> (optional): every medal on one sheet at 2x, earned and not, for
## docs/art/mock/achievements.png.

const COLUMNS := 9


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		push_error("store_medals: give the folder to write into")
		quit(1)
		return
	var out: String = args[0]
	DirAccess.make_dir_recursive_absolute(out.path_join("play"))
	DirAccess.make_dir_recursive_absolute(out.path_join("game-center"))
	var meta: Array = []
	var bad := 0
	for a in Achievements.all():
		var id := str(a.id)
		if AchievementMedals.glyph(str(a.get("icon", ""))) == null:
			push_error("store_medals: %s has no picture (icon %s)" % [id, a.get("icon", "")])
			bad += 1
		var img := AchievementMedals.image(a)
		var play := img.duplicate()
		play.resize(AchievementMedals.SIZE * 16, AchievementMedals.SIZE * 16, Image.INTERPOLATE_NEAREST)
		play.save_png(out.path_join("play/%s.png" % id))
		# Game Center wants RGB: the corners Apple's circle hides take the outline colour.
		var apple := Image.create(AchievementMedals.SIZE, AchievementMedals.SIZE, false, Image.FORMAT_RGBA8)
		apple.fill(AchievementMedals.OUTLINE)
		apple.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i.ZERO)
		apple.convert(Image.FORMAT_RGB8)
		apple.resize(AchievementMedals.SIZE * 32, AchievementMedals.SIZE * 32, Image.INTERPOLATE_NEAREST)
		apple.save_png(out.path_join("game-center/%s.png" % id))
		meta.append({
			"id": id,
			"name": str(a.get("name", id)),
			"about": str(a.get("about", "")),
			"points": int(a.get("points", 5)),
			"hidden": bool(a.get("hidden", false)),
			"incremental": Achievements.incremental(a),
			"steps": Achievements.goal(a),
		})
	var f := FileAccess.open(out.path_join("achievements.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(meta, "\t") + "\n")
	f.close()
	if args.size() > 1:
		_sheet(args[1])
	print("STORE MEDALS %d written to %s" % [meta.size(), out])
	quit(1 if bad > 0 else 0)


## Every medal at 2x, earned on the left of each pair, not yet earned on the right.
func _sheet(path: String) -> void:
	var all := Achievements.all()
	var cell := AchievementMedals.SIZE * 2 + 4
	var rows := ceili(all.size() / float(COLUMNS))
	var sheet := Image.create(COLUMNS * cell * 2 + 4, rows * cell + 4, false, Image.FORMAT_RGBA8)
	sheet.fill(Color("10243a"))
	for i in all.size():
		var x := 4 + (i % COLUMNS) * cell * 2
		var y := 4 + (i / COLUMNS) * cell
		var states := ["unlocked", "hidden" if bool(all[i].get("hidden", false)) else "locked"]
		for s in states.size():
			var img := AchievementMedals.image(all[i], states[s])
			img.resize(AchievementMedals.SIZE * 2, AchievementMedals.SIZE * 2, Image.INTERPOLATE_NEAREST)
			sheet.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i(x + s * (AchievementMedals.SIZE * 2 + 2), y))
	sheet.save_png(path)
