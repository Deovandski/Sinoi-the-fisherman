extends Node
## Screenshots of the game as of pull request #124, for the website's History page
## (issue #234). Runs inside a checkout of that commit, never on today's code:
##   python3 tools/history_screens.py 0.2
## copies it there as res://tests/_history_screens.gd and passes the output folder.
## Each picture is saved under its file name in tools/site_parts/history.json.
const SIZE := Vector2i(402, 852)
var _out := "user://history_screens"

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		_out = args[0]
	DirAccess.make_dir_recursive_absolute(_out)
	get_window().size = SIZE
	await get_tree().process_frame
	var sm := get_node("/root/SaveManager")
	sm.save_path = "user://cap_save.json"
	sm.data = sm.default_data()
	var save: Dictionary = sm.data
	save.play.intro_seen = true
	save.pearls = 182
	save.location = "Sanbi"
	save.play.day = 6
	save.play.energy = 7
	var fish := ["magatum", "sanbi", "karkoi", "bagnazu", "sanbi", "hash_sanbi"]
	var n := 0
	for d in [1, 2, 3, 4, 5]:
		for i in (d % 3) + 1:
			var id: String = fish[n % fish.size()]
			n += 1
			var entry := {"fish": id, "pearls": 6 + (n * 7) % 20, "quality": n % 3, "size_cm": 30.0 + n * 3.0, "streak": 0, "caught_at": "2026-12-03T%02d:%02d:00" % [9 + i, (n * 13) % 60], "day": d, "place": "Sanbi", "night": id.begins_with("hash_")}
			save.catches.append(entry)
			Journal.record(save.journal, entry)
	# A few fish in the backpack, for the market.
	var bag := Backpack.from_dict({}, Trip.backpack_size())
	for id in ["sanbi", "magatum", "karkoi", "sanbi"]:
		var p := bag.add_to_hand(id, 0, {"fish": id, "pearls": 12, "quality": 1, "size_cm": 40.0})
		bag.place(p, bag.first_fit(p))
	save.play.backpack = bag.to_dict()

	await _shot("home", "res://scenes/main.tscn")
	# The intro's last panel is in at 6.4 s and it moves on at 9 s.
	await _shot("intro", "res://scenes/intro.tscn", func(s): s._time = 7.4, 20)
	await _shot("map", "res://scenes/play_map.tscn", func(s): s._on_picked("Sanbi"))
	await _shot("market", "res://scenes/market.tscn")
	await _shot("embassy", "res://scenes/embassy.tscn")
	await _shot("shark", "res://scenes/shark.tscn")
	await _shot("journal", "res://scenes/journal.tscn")
	# A fishing trip off Sanbi's docks, mid-fight.
	Trip.start(save, "Sanbi", {"kind": "shore", "spot": "sanbi_docks"}, false)
	await _shot("fight", "res://scenes/trip.tscn", func(s): s._stage._intro_left = 0.0, 40)
	get_tree().quit()

func _shot(name: String, scene: String, setup := Callable(), frames := 20) -> void:
	var s: Node = load(scene).instantiate()
	get_tree().root.add_child(s)
	get_tree().current_scene = s
	for i in 10:
		await get_tree().process_frame
	if setup.is_valid():
		setup.call(s)
	for i in frames:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_tree().root.get_texture().get_image().save_png(_out.path_join(name + ".png"))
	print("SCREEN ", name)
	s.queue_free()
	await get_tree().process_frame
