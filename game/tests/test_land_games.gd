extends SceneTree
## Land games (issue #257): each runs on a real fish-game engine with its
## own words and tuning, the road plays only land games, and tuning a land
## game never touches the fish game it runs on.


var _failures := 0


func _init() -> void:
	var games := LandGames.entries()
	_check(games.size() >= 6, "there are land games (%d)" % games.size())
	var ids := {}
	for g in games:
		var id := str(g.get("id", ""))
		_check(id != "" and not ids.has(id), "%s: a unique id" % id)
		ids[id] = true
		_check(str(g.get("name", "")) != "" and str(g.get("hint", "")) != "", "%s: a name and a hint" % id)
		_check(not FightCatalog.entry(str(g.get("engine", ""))).is_empty(), "%s: runs on a real fish game ('%s')" % [id, g.get("engine", "")])
		_check(FightCatalog.entry(id).is_empty(), "%s: not also a fish game's id" % id)
		_check(not str(g.hint).to_lower().contains("fish") and not str(g.hint).to_lower().contains("lure"), "%s: its hint is about Sinoi, not a fish" % id)
		var mode := LandGames.create(id, 120.0)
		_check(mode != null, "%s: builds" % id)
		var r := LandGames.rules(id)
		_check(r.start > 0.0 and r.start < 1.0 and r.time > 0.0 and r.difficulty >= 0.0 and r.difficulty <= 1.0, "%s: sane rules %s" % [id, r])

	# What they draw (issue #262): Sinoi, his boat or a beast, not a fish.
	for g in games:
		var hero := str(g.get("hero", ""))
		_check(hero in ["", "sinoi", "boat", "beast"] and (hero == "" or LandGames.hero_art(hero) != null), "%s draws %s" % [g.id, hero if hero != "" else "its engine's own picture"])
	_check(LandGames.create("run_for_it", 120.0).hero != null and FightCatalog.create("leap_hold", 120.0).hero == null, "a land game draws Sinoi; its fish game still draws the fish")
	_check(LandGames.create("sneak_across", 120.0, {}, -1.0, "boat").hero == LandGames.hero_art("boat"), "the sea fog's Sneak Across draws the boat")

	# The road plays land games only.
	for e in RoadEvents.config().get("events", []):
		for c in e.get("choices", []):
			if c.has("play"):
				_check(ids.has(str(c.play)), "%s: '%s' plays a land game, not a fish game ('%s')" % [e.id, c.text, c.play])

	# A land game's own tuning replaces its engine's, and only for it.
	var before: Dictionary = (FightCatalog.entry("leap_hold").get("tuning", {}) as Dictionary).duplicate(true)
	var mode := LandGames.create("run_for_it", 120.0, {"speed": 1.0})
	_check(mode != null and FightCatalog.entry("leap_hold").get("tuning", {}) == before, "tuning a land game leaves the fish game alone")

	# Debug › Land games lists the events that use each game.
	_check(not LandTestScript.used_by("run_for_it").is_empty(), "the test screen names the events that play Run for It")

	if _failures == 0:
		print("All land game tests passed.")
	quit(1 if _failures > 0 else 0)


const LandTestScript := preload("res://scripts/land_test.gd")


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: " + what)
