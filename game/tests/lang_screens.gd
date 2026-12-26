extends Node
## Every screen in one language, as pictures, to check translations fit
## (issue #28: "nothing clipped", Arabic mirrored). Like smoke_scenes, but with
## a made-up save (never written) so lists aren't empty, and a screenshot of each.
##   godot --path game --rendering-driver opengl3 res://tests/lang_screens.tscn -- ar /tmp/ar
## (under xvfb-run -a on a machine with no display). Writes <folder>/<scene>.png at 2x.
## Check the long languages (de, fr, pt, es) and the scripts (ar, th, hi, zh, ja, ko).

const SIZE := Vector2i(402, 852)
const FRAMES := 25


func _ready() -> void:
	await get_tree().process_frame
	var args := OS.get_cmdline_user_args()
	var code: String = args[0] if args.size() > 0 else "ar"
	var out: String = args[1] if args.size() > 1 else "user://lang_screens/" + code
	DirAccess.make_dir_recursive_absolute(out)
	get_window().size = SIZE
	var sm := get_node("/root/SaveManager")
	sm.save_path = "user://lang_screens_save.json"   # never touch a real save
	sm.data = sm.default_data()
	var save: Dictionary = sm.data
	save.settings["language"] = code
	Languages.apply()
	save.play.intro_seen = true
	save.pearls = 182
	save.location = "Sanbi"
	save.play.day = 11
	Awake.slept(save)   # rested on that day (#814)
	save.play.energy = 7
	var fish := ["magatum", "sanbi", "karkoi", "bagnazu", "sanbi", "hash_sanbi"]
	var n := 0
	for d in [1, 2, 4, 5, 7, 8, 10]:
		for i in (d % 3) + 1:
			var id: String = fish[n % fish.size()]
			n += 1
			var entry := {"fish": id, "pearls": 6 + (n * 7) % 20, "quality": n % 3, "size_cm": 30.0 + n * 3.0, "streak": 0, "caught_at": "2026-12-%02dT%02d:%02d:00" % [1 + d / 4, 9 + i, (n * 13) % 60], "day": d, "place": "Sanbi", "night": id.begins_with("hash_")}
			save.catches.append(entry)
			Journal.record(save.journal, entry)
	var scenes: Array[String] = []
	for f in ResourceLoader.list_directory("res://scenes"):
		if f.ends_with(".tscn"):
			scenes.append(f.get_basename())
	scenes.sort()
	Trip.start(save, "Sanbi", {"kind": "shore", "spot": "sanbi_docks"})
	for name in scenes:
		var s: Node = load("res://scenes/%s.tscn" % name).instantiate()
		get_tree().root.add_child(s)
		get_tree().current_scene = s
		for i in FRAMES:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_tree().root.get_texture().get_image().save_png(out.path_join(name + ".png"))
		print("SCREEN ", name)
		if name == "main":   # Settings is a panel on the home screen
			var panel := SettingsPanel.show_for(s)
			for i in FRAMES:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_tree().root.get_texture().get_image().save_png(out.path_join("main_settings.png"))
			print("SCREEN main_settings")
			panel.queue_free()
		if name == "play_map":   # the embassy's desks are panels over the town
			for kind in EmbassyDesk.SERVICES:
				var desk := EmbassyDesk.open(s, kind)
				for i in FRAMES:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_tree().root.get_texture().get_image().save_png(out.path_join("embassy_%s.png" % kind))
				print("SCREEN embassy_", kind)
				desk.queue_free()
		if is_instance_valid(s):
			s.queue_free()
		await get_tree().process_frame
		var cur := get_tree().current_scene
		if cur != null and cur != self and is_instance_valid(cur):
			cur.queue_free()
			await get_tree().process_frame
	print("LANG SCREENS OK %s %d" % [code, scenes.size()])
	get_tree().quit()
