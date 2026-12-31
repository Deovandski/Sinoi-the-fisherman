extends Node
## Screenshots of the game for the website (issue #158), taken from the real
## screens with a made-up save (never written). tools/site_screens.py runs it
## under a virtual display and puts the ACTIVE DEVELOPMENT banner on each:
##   python3 tools/site_screens.py
## By hand: godot --path game --rendering-driver opengl3 res://tests/site_screens.tscn -- <folder>
## writes <folder>/<name>.png at 2x (402 x 852), then quits.

const SIZE := Vector2i(402, 852)

var _out := "user://site_screens"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		_out = args[0]
	DirAccess.make_dir_recursive_absolute(_out)
	get_window().size = SIZE
	await get_tree().process_frame
	# No "the game closed unexpectedly" card from an earlier run, and no
	# achievement toasts over the pictures (#638).
	BugReport.forget_crash()
	get_node("/root/SaveManager").older_dropped = false
	get_node("/root/AchievementToasts").process_mode = Node.PROCESS_MODE_DISABLED
	get_node("/root/AchievementToasts").visible = false
	var sm := get_node("/root/SaveManager")
	sm.save_path = "user://site_screens_save.json"   # never touch a real save
	sm.data = sm.default_data()
	var save: Dictionary = sm.data
	save.play.intro_seen = true
	save.pearls = 182
	save.location = "Sanbi"
	save.play.day = 11   # Adrian 49th, 1015 A.G. (winter; a Gannday, so the embassy is open)
	Awake.slept(save)   # rested on that day (#814)
	save.play.energy = 7
	save.play.progress.skills.sense = 3
	# A few days of catches, for the home screen, the journal and the calendar.
	var fish := ["magatum", "sanbi", "karkoi", "bagnazu", "sanbi", "hash_sanbi"]
	var n := 0
	for d in [1, 2, 4, 5, 7, 8, 10]:
		for i in (d % 3) + 1:
			var id: String = fish[n % fish.size()]
			n += 1
			var entry := {"fish": id, "pearls": 6 + (n * 7) % 20, "quality": n % 3, "size_cm": 30.0 + n * 3.0, "streak": 0, "caught_at": "2026-12-%02dT%02d:%02d:00" % [1 + d / 4, 9 + i, (n * 13) % 60], "day": d, "place": "Sanbi", "night": id.begins_with("hash_")}
			save.catches.append(entry)
			Journal.record(save.journal, entry)

	# A few fish in the backpack, for the market (#638).
	var bag := Bags.backpack(save.play)
	for f in [["sanbi", 1, 52.0], ["magatum", 2, 118.0], ["karkoi", 0, 34.0]]:
		var piece := bag.add_to_hand(f[0], 0, {"fish": f[0], "value": 20, "quality": f[1], "size_cm": f[2], "caught_at": "site"})
		bag.place(piece, bag.first_fit(piece))
	save.play.backpack = bag.to_dict()

	await _shot("home", "res://scenes/main.tscn")
	# The town he's in opens by itself (issue #1103), on the fishmonger's.
	await _shot("town", "res://scenes/play_map.tscn", func(s):
		s._city.pick(s._city.pins.find_custom(func(p): return CityPoints.offers(p, "fishmonger"))), 90)
	# The world map, with Waterfall in the strip: the way to it and its price.
	await _shot("map", "res://scenes/play_map.tscn", func(s):
		s.leave_city()
		s._on_picked("Waterfall"), 60)
	# A fishing trip in winter, mid-fight, then another mini-game on the same
	# trip (#638): always the same two games, not whatever happens to bite.
	Trip.start(save, "Sanbi", {"kind": "shore", "spot": "sanbi_docks"})
	await _shot("fight", "res://scenes/trip.tscn", _fight_with.bind("wake_trail"), 60)
	Trip.start(save, "Sanbi", {"kind": "shore", "spot": "sanbi_docks"})
	await _shot("minigame", "res://scenes/trip.tscn", _fight_with.bind("off_the_rocks"), 60)
	# On the road to Forway by Private Wagon, Sinoi mumbling over his marker
	# (#626, #638).
	save.pearls = 400
	save.play.journey = {"from": "Sanbi", "to": "Forway", "day": 1, "at": 2, "slips": 0, "nights": 0, "back": false, "walked": 0, "sleep": "", "camp": "", "way": "private", "slept": {}}
	await _shot("journey", "res://scenes/journey.tscn", func(s):
		s._line = tr("Big’ci’y’, big’pri’es’")
		s._line_left = 99.0
		s._bubble.queue_redraw())
	save.play.journey = {}
	save.pearls = 182
	save.play.day = 11   # the road may have moved the clock on
	await _shot("market", "res://scenes/market.tscn")
	# The tailor at Forway: the wheel around its pin, a slice for each kind of
	# look (#581, #628, #632; a wheel since #1142). The pop-up about Itanema's
	# handheld, shown once on his first time away, stays out of the picture.
	save.location = "Forway"
	ItanemaCare.intro_seen(save)
	await _shot("tailor", "res://scenes/play_map.tscn", func(s): s.open_service("styles"), 60)
	save.location = "Sanbi"
	await _shot("calendar", "res://scenes/calendar.tscn")
	# Inside the embassy (#1123, #1131), at the loan desk: the floors with the
	# most to do are in the picture.
	await _shot("embassy", "res://scenes/play_map.tscn", func(s):
		s.open_service("embassy")
		s._city.pick(s._city._index("floor-2-embassy-loan"), true), 240)   # he walks up there
	# The Journal opens on its Quests page since #826; the picture is of the fish.
	await _shot("journal", "res://scenes/journal.tscn", func(s):
		s.find_children("*", "SegmentSwitch", true, false)[0].select(1))
	get_tree().quit()


## A fight in the trip screen `s`, with `mode_id` in the box: past the read of
## the water (#740) and the float (#674), which come before every bite.
func _fight_with(s: Node, mode_id: String) -> void:
	s._water_read.visible = false
	s._float_watch.stop()
	s._scene.waiting = false
	s._wait_left = -1.0
	var fish := FishCatalog.entry("sanbi").duplicate(true)
	fish.sections = [{"mode": mode_id, "difficulty": [0.4, 0.5]}]
	s._fight = FishFight.new(fish, s._stage.pad_side())
	s._stage.play(s._fight.make_mode(s._stage.pad_side()))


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
