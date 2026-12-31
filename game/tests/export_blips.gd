extends SceneTree
## Writes the fight box's sounds, which the game makes in code as it starts
## (scripts/fight/blip.gd), as .wav files for use outside the game (Vraki
## Atlas shares the game's sound effects; Deovandski, 2026-12-31):
##
##   godot --headless --path game -s res://tests/export_blips.gd -- /tmp/blips
##
## The list of every sound and where it came from is
## assets/placeholder/sfx/README.md.


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or DirAccess.make_dir_recursive_absolute(args[0]) != OK:
		printerr("Say which folder to write to: -- /some/folder")
		quit(1)
		return
	var failed := 0
	var blips := Blip.build_all()
	for name: String in blips:
		var stream: AudioStreamWAV = blips[name]
		var ok := stream.save_to_wav(args[0].path_join(name + ".wav")) == OK
		failed += 0 if ok else 1
		print("%s %s.wav (%.2f s)" % ["wrote" if ok else "COULDN'T WRITE", name, stream.get_length()])
	quit(1 if failed > 0 else 0)
