extends SceneTree
## Art and sound status lights (issue #75).

var _failures := 0


func _init() -> void:
	var missing := []
	for item in AssetCatalog.items():
		if not AssetStatus.has(AssetCatalog.key_of(item)):
			missing.append(AssetCatalog.key_of(item))
	for kind in ["music", "sfx"]:
		for name in Sound.names(kind):
			if not AssetStatus.has(kind + "/" + name):
				missing.append(kind + "/" + name)
	for name in Blip.SOUNDS:
		if not AssetStatus.has("blip/" + name):
			missing.append("blip/" + name)
	_check(missing.is_empty(), "every asset has a light in data/asset_status.json (add: %s)" % [missing])
	for key in AssetStatus.all():
		_check(AssetStatus.STATES.has(str(AssetStatus.all()[key])), "%s's state is ai, wip or done" % key)
	_check(AssetStatus.state("characters/sinoi") == "ai", "Sinoi is still AI")
	_check(AssetStatus.state("not/listed") == "ai", "anything unlisted counts as AI")
	var c := AssetStatus.counts(["characters/sinoi", "fish/fish_karkoi"])
	_check(c.ai == 2 and c.wip == 0 and c.done == 0, "counts by state")
	var lights := StatusLights.new("wip")
	_check(lights.state == "wip" and lights.get_combined_minimum_size().y >= 27.0, "the lights show three rows")
	lights.state = "nonsense"
	_check(lights.state == "ai", "an unknown state shows as AI")
	lights.free()
	_check(StatusLights.label_of("ai") == "AI" and StatusLights.label_of("wip") == "Illustrator WIP" and StatusLights.label_of("done") == "Done!", "the rows say AI, Illustrator WIP and Done!")
	# Music and sound effects name the rows their own way (issue #249).
	var music := StatusLights.new("done")
	music.labels = StatusLights.music_labels()
	_check(music.name_of("ai") == "AI" and music.name_of("wip") == "Deo Review" and music.name_of("done") == "Suno (AI)", "music's rows say AI, Deo Review and Suno (AI)")
	music.labels = StatusLights.sfx_labels()
	_check(music.name_of("wip") == "Deo Review" and music.name_of("done") == "TBD", "sound effects' say AI, Deo Review and TBD")
	music.labels = {}
	_check(music.name_of("wip") == "Illustrator WIP", "the art keeps its own")
	music.free()
	var music_rows := SoundsScreen.sounds_of("music", Blip.SOUNDS.keys())
	var sfx_rows := SoundsScreen.sounds_of("sfx", Blip.SOUNDS.keys())
	_check(not music_rows.is_empty() and music_rows.all(func(r): return r[0] == "music"), "the music view lists only the tracks")
	_check(not sfx_rows.is_empty() and sfx_rows.all(func(r): return r[0] != "music") and sfx_rows.any(func(r): return r[0] == "blip"), "the sound effects view lists the effects and the fight box's blips")
	_test_background_lights()
	if _failures == 0:
		print("All status light tests passed.")
	quit(1 if _failures > 0 else 0)


## The background picker's lights (issue #838): yellow while a spot is a
## placeholder, green once the illustrator's is done.
func _test_background_lights() -> void:
	var docks := SpotCatalog.spot("sanbi_docks")
	_check(AssetStatus.spot_key(docks) == "spots/sanbi_docks/bg_sanbi_docks", "a spot's light reads its background's key")
	for sp in SpotCatalog.spots():
		_check(AssetStatus.has(AssetStatus.spot_key(sp)), "%s: its background has a light" % sp.id)
	_check(AssetStatus.light("spots/sanbi_docks/bg_sanbi_docks") == GameStatus.icon("testing"), "a placeholder background is yellow")
	AssetStatus.all()["spots/sanbi_docks/bg_sanbi_docks"] = "done"
	_check(AssetStatus.light("spots/sanbi_docks/bg_sanbi_docks") == GameStatus.icon("ready"), "the illustrator's, done, is green")
	AssetStatus.all()["spots/sanbi_docks/bg_sanbi_docks"] = "ai"


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		print("  FAIL ", label)
