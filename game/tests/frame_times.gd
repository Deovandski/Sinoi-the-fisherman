extends Node
## Frame times while the CPU plays a mini-game in the real trip screen (issue
## #447): finds the frames that freeze, and so make the notes "skip". Not run in
## CI (it needs a display). Clear the graphics driver's shader cache first, or a
## hitch that happens only once per session won't show:
##   rm -rf ~/.cache/mesa_shader_cache* "$HOME/.local/share/godot/app_userdata/Sinoi the Fisherman/shader_cache"
##   xvfb-run -a godot --path game --rendering-driver opengl3 res://tests/frame_times.tscn -- tap_tempo 10
## Prints the frame times (median, 95th and 99th percentile, worst) and each
## frame over 2.5 times the median, with the fight's clock and the pop-ups on
## screen then.

func _ready() -> void:
	await get_tree().process_frame
	var args := OS.get_cmdline_user_args()
	var mode_id: String = args[0] if args.size() > 0 else "tap_tempo"
	var seconds: float = float(args[1]) if args.size() > 1 else 10.0
	get_window().size = Vector2i(360, 640)
	var sm := get_node("/root/SaveManager")
	sm.save_path = "user://frame_times_save.json"   # never touch a real save
	sm.data = sm.default_data()
	var save: Dictionary = sm.data
	save.play.intro_seen = true
	save.play.energy = 99
	save.seen_modes = FightCatalog.entries().map(func(e): return str(e.id))
	Trip.start(save, "Sanbi", {"kind": "shore", "spot": "sanbi_docks"}, false)
	var trip: Node = load("res://scenes/trip.tscn").instantiate()
	get_tree().root.add_child(trip)
	for i in 30:
		await get_tree().process_frame
	var stage: FightStage = trip._stage
	var fish := FishCatalog.entry("sanbi").duplicate(true)
	fish.sections = [{"mode": mode_id, "difficulty": [0.6, 0.8]}]
	trip._fight = FishFight.new(fish, stage.pad_side())
	trip._fight.time_limit = 999.0
	stage.play(trip._fight.make_mode(stage.pad_side()), {"title": "", "body": "", "hold": false})
	stage.demo = true
	var start := Time.get_ticks_usec()
	var last := start
	var frames: Array = []
	while Time.get_ticks_usec() - start < int(seconds * 1e6):
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		var m: FightMode = stage.mode
		var pops := ",".join(m._pops.map(func(p): return str(p[1]))) if m != null else ""
		frames.append([(now - start) / 1e6, (now - last) / 1000.0, m.time if m != null else 0.0, pops])
		last = now
	var times: Array = frames.map(func(f): return f[1])
	times.sort()
	var n := times.size()
	print("%s: %d frames, median %.1f ms, p95 %.1f ms, p99 %.1f ms, worst %.1f ms" % [mode_id, n, times[n / 2], times[int(n * 0.95)], times[int(n * 0.99)], times[n - 1]])
	for f in frames:
		if f[1] > times[n / 2] * 2.5:
			print("  slow frame at %.2f s: %.1f ms, fight clock %.2f s, pop-ups [%s]" % f)
	get_tree().quit()
