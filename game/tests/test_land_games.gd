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
		_check(hero in ["", "sinoi", "boat", "beast", "soreno", "bandit"] and (hero == "" or LandGames.hero_art(hero) != null), "%s draws %s" % [g.id, hero if hero != "" else "its engine's own picture"])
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

	_grill()
	_grill_rhythm()
	_ride_the_swell()
	_land_engines()
	_wide_frame()
	_shoo_the_soreno()
	_prayer_call()
	_prayer_beats()
	_prayer_listening()
	_prayer_beat_of_the_day()
	_prayer_day()
	_greenbread_catch()
	_night_watch()
	_wood_hammering()
	_tavern()
	_bone_sack()
	_stealball()
	_patch_the_boat()
	_read_the_smoke()
	_territory_snipping()
	_forage_the_wilds()
	_lighthouse_shift()
	_fog_navigation()
	_ride_for_it()
	_wood_people_herding()
	_roundie_trade()
	_fish_ball_stall()
	_festival_day()

	if _failures == 0:
		print("All land game tests passed.")
	quit(1 if _failures > 0 else 0)


const LandTestScript := preload("res://scripts/land_test.gd")
const SaveManagerScript := preload("res://scripts/autoload/save_manager.gd")


## Grill the Fish's rhythm (#602): Perfects in a row build the rhythm and
## the sizzle; steam at the top; a beat let go scorches; a tap off the beat
## breaks it. Not a fish game.
func _grill_rhythm() -> void:
	_check(FightCatalog.entry("grill_spit").get("land_only", false) and not FightCatalog.entries().any(func(e): return e.id == "grill_spit"), "the Grill Spit is a land game's engine, not a fish game")
	var m := LandGames.create(Grill.GAME, 120.0, {}, 0.3)
	var dt := 1.0 / 60.0
	var meter := 0.0
	var heard := {}
	for f in int(8.0 / dt):
		var a: Dictionary = m.autoplay(dt)
		for t in a.get("touches", []):
			meter += m.touch(t[0], t[1], t[2])
		meter += m.step(dt, {})
		for snd in m.sounds:
			heard[snd] = true
		m.sounds.clear()
	_check(m.level == m.MAX_LEVEL and meter > 0.3, "on the beat: the rhythm builds to the top (level %d, meter %.2f)" % [m.level, meter])
	_check(heard.has("sizzle1") and heard.has("sizzle3") and heard.has("steam"), "the sizzle grows, and steam at the top (%s)" % [heard.keys()])
	# A beat let go by.
	var lost := 0.0
	for f in int(2.0 / dt):
		lost += m.step(dt, {})
	_check(m.level == 0 and lost < 0.0, "beats let go scorch and break the rhythm")
	# A tap between beats.
	var off: float = 0.0
	while absf(m.time - m._next_beat) < m.num("good", 0.1) * 2.0:
		m.step(dt, {})
	off = m.touch(0, m.handle(), true)
	_check(off < 0.0, "a tap off the beat drains")


## Grill the Fish (issue #430): by a fire only, small or medium fish only,
## never a Hash one; grilled well he wakes with more energy, burnt it's lost.
func _grill() -> void:
	_check(LandGames.entry(Grill.GAME).get("engine", "") == "grill_spit", "Grill the Fish turns the spit on its own rhythm game (#602)")
	_check(Grill.is_fire(Inn.CAMPFIRE) and Grill.is_fire(Inn.MERCHANTS) and Grill.is_fire(Inn.CAMP + "camp_tent" + Inn.FIRE), "a campfire, the merchants' fire and a camp by the fire are fires")
	_check(not Grill.is_fire(RoadNights.ROUGH) and not Grill.is_fire(Inn.DECK) and not Grill.is_fire(Inn.WAGON) and not Grill.is_fire(Inn.CAMP + "camp_tent"), "rough, on deck, a bunk and a camp away from the fire are not")
	_check(Grill.grillable(FishCatalog.entry("karkoi")) and Grill.grillable(FishCatalog.entry("sanbi")), "small and medium fish can be grilled")
	_check(not Grill.grillable(FishCatalog.entry("fihi")), "a heavy fish can't")
	_check(Grill.grillable(FishCatalog.entry("fihi" + FishCatalog.YOUNG_SUFFIX)), "a young heavy fish is medium: it can")
	_check(not Grill.grillable(FishCatalog.entry("hash_karkoi")), "a Hash fish is never eaten")
	_check(Grill.energy_of(FishCatalog.entry("sanbi")) > Grill.energy_of(FishCatalog.entry("karkoi")) and Grill.energy_of(FishCatalog.entry("karkoi")) > 0, "a medium fish fills him more than a small one")

	var save: Dictionary = SaveManagerScript.default_data()
	var bag := Bags.backpack(save.play)
	for id in ["karkoi", "sanbi", "sanbi", "fihi", "hash_karkoi"]:
		bag.add_to_hand(id, 0, {"fish": id, "size_cm": 30.0 if id != "sanbi" or bag.fish().size() < 2 else 20.0})
	save.play.backpack = bag.to_dict()
	var picks: Array = Grill.choices(save)
	var items := picks.map(func(c): return str(c.item))
	_check(items == ["sanbi", "karkoi"], "he can grill a Sanbi or a Karkoi, best first, one of each (%s)" % [items])
	var full := Skills.max_energy(save)
	save.play.energy = 2
	var bars := Grill.eat(save, "sanbi", true)
	_check(bars == Grill.energy_of(FishCatalog.entry("sanbi")), "grilled well, a Sanbi gives its bars (%d)" % bars)
	var left := Bags.backpack(save.play).fish().filter(func(p): return str(p.item) == "sanbi")
	_check(left.size() == 1 and float(left[0].data.size_cm) == 30.0, "the smaller Sanbi was eaten, the bigger one kept")
	Grill.wake_fed(save, bars)
	_check(int(save.play.energy) == mini(2 + bars, full), "he wakes with the meal's bars on top")
	save.play.energy = full
	Grill.wake_fed(save, bars)
	_check(int(save.play.energy) == full, "never more than full")
	_check(Grill.eat(save, "karkoi", false) == 0 and Grill.choices(save).map(func(c): return str(c.item)) == ["sanbi"], "burnt, the Karkoi is gone and gives nothing")
	_check(Grill.eat(save, "karkoi", true) == -1, "no Karkoi left to grill")


## Ride the Swell (issue #403): its own 25 s clock and its own copy of Wave
## Ride's tuning, so a middling player wins most rides and tuning the fish
## game leaves the escape alone.
func _ride_the_swell() -> void:
	_check(is_equal_approx(float(LandGames.rules("ride_the_swell").time), 25.0) and is_equal_approx(float(LandGames.rules("run_for_it").time), 20.0), "Ride the Swell has its own 25 s clock; the others keep 20 s")
	var own: Dictionary = LandGames.entry("ride_the_swell").get("tuning", {})
	for key in (FightCatalog.entry("wave_ride").get("tuning", {}) as Dictionary):
		_check(own.has(key), "Ride the Swell sets its own '%s', not Wave Ride's" % key)
	# The CPU at the road's difficulty: a middling player wins most rides, a
	# beginner doesn't (BotStress, issue #403's table).
	var mid := 0
	var low := 0
	for i in 10:
		mid += int(BotStress.fight({"id": "ride_the_swell", "land": true}, 3, 5, 500 + i).caught)
		low += int(BotStress.fight({"id": "ride_the_swell", "land": true}, 3, 0, 500 + i).caught)
	_check(mid >= 6, "skill 5 wins most rides (%d of 10)" % mid)
	# The swell can be seen coming, so the CPU plays ahead (issue #942): a
	# beginner of skill 3 now wins most rides too, and only skill 0 mostly loses.
	_check(low <= 3, "skill 0 mostly loses (%d of 10)" % low)


## Land games stop borrowing fish games (#733): seven fish games moved to
## land, and every land game runs on a land_only engine; the four that ran on
## a fish game now run on a copy of it with its own ground colour.
func _land_engines() -> void:
	var moved := ["crab_thieves", "current_crossing", "tap_tempo", "river_run", "beat_notes", "reef_slide", "spinning_snag"]
	moved += ["coral_spiral", "scale_colours", "line_guard"]   # the review of 2026-12-22 (#1029)
	var fish_games := FightCatalog.entries().map(func(e): return str(e.id))
	var fish: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/fish.json")).fish
	for id in moved:
		_check(FightCatalog.land_only(id) and not fish_games.has(id), "%s is land only" % id)
		var on: Array = fish.filter(func(f): return (f.sections as Array).any(func(s): return str(s.mode) == id))
		_check(on.is_empty(), "no fish plays %s (%s)" % [id, ", ".join(on.map(func(f): return str(f.id)))])
	for f in fish:
		for s in f.sections:
			_check(fish_games.has(str(s.mode)), "%s's sections are fish games (%s)" % [f.id, s.mode])
	for g in LandGames.data().get("games", []):
		_check(FightCatalog.land_only(str(g.engine)), "%s runs on a land engine (%s)" % [g.id, g.engine])
	# The craft games on moved engines still build (Braid the Rope on Tap Tempo).
	for g in Crafting.games():
		_check(LandGames.create(str(g.id), 120.0) != null, "%s still builds on %s" % [g.id, g.engine])
	for pair in [["trail_climb", "leap_hold"], ["net_haul", "net_sweep"], ["swell_ride", "wave_ride"]]:
		var copy := FightCatalog.entry(pair[0])
		var orig := FightCatalog.entry(pair[1])
		_check(FightCatalog.base(pair[0]) == pair[1] and copy.script == orig.script and copy.tuning == orig.tuning, "%s is a copy of %s" % pair)
		_check(FightCatalog.ground(pair[0]).a > 0.0 and FightCatalog.ground(pair[1]).a == 0.0, "%s has its own ground, %s keeps the water" % pair)
		_check(PadPlay.no_mouse_ring(pair[0]) == PadPlay.no_mouse_ring(pair[1]) and PadPlay.no_helper(pair[0]) == PadPlay.no_helper(pair[1]), "%s plays a controller and a mouse like %s" % pair)
	_check(FightCatalog.base("leap_hold") == "leap_hold", "a fish game is its own base")


## The wide frame (#733): off by default, a Dev Mode switch on this device,
## and wider than the box on both sides.
func _wide_frame() -> void:
	var had := DevFlags.on("land_frame")
	var perf := DevFlags.on("fps_graph")
	DevFlags.set_on("land_frame", true)
	_check(LandGames.wide_frame() and DevFlags.on("fps_graph") == perf, "the switch turns it on and leaves Show performance as it was")
	DevFlags.set_on("land_frame", false)
	_check(not LandGames.wide_frame(), "and off")
	DevFlags.set_on("land_frame", had)
	var stage := FightStage.new()
	stage.size = Vector2(180, 280)
	var box := stage.box_rect()
	var frame := stage.land_frame_rect()
	_check(frame.position.x < box.position.x and frame.end.x > box.end.x and frame.position.x >= 0.0 and frame.end.x <= 180.0, "the frame breaks out past the box, inside the screen (%s, box %s)" % [frame, box])
	_check(frame.position.y < box.position.y and frame.end.y > box.end.y, "and takes in the meter above it")
	stage.free()


## Shoo the Soreno (#752): Crab Thieves' code with Sorenos round a grain
## sack, played from the road.
func _shoo_the_soreno() -> void:
	var e := LandGames.entry("shoo_the_soreno")
	_check(str(e.engine) == "crab_thieves", "Shoo the Soreno runs on Crab Thieves")
	var mode := LandGames.create("shoo_the_soreno", 120.0)
	_check(mode != null and mode.hero != null and mode.prize != null, "it draws Sorenos and a grain sack")
	_check(FightCatalog.create("crab_thieves", 120.0).prize == null, "the engine alone keeps its own middle")
	var events: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/road_events.json")).events
	var plays := events.filter(func(ev): return (ev.choices as Array).any(func(c): return str(c.get("play", "")) == "shoo_the_soreno"))
	_check(plays.size() == 1 and str(plays[0].id) == "soreno_sacks", "the road plays it (Sorenos in the sacks)")
	var won := 0
	for i in 10:
		won += int(BotStress.fight({"id": "shoo_the_soreno", "land": true}, 3, 5, 300 + i).caught)
	_check(won >= 6, "a middling player shoos them off most nights (%d of 10)" % won)


## The prayer's call and response (#752): the village's notes play
## themselves and count nothing; the same notes come again for Sinoi.
func _prayer_call() -> void:
	var mode := LandGames.create("safe_fishing_prayer", 120.0, {"seed": 5, "phrase": 2}, 0.3)
	var calls: Array = mode.notes.filter(func(n): return n.get("call", false))
	var answers: Array = mode.notes.filter(func(n): return not n.get("call", false))
	_check(not calls.is_empty() and calls.size() == answers.size(), "every village note has an answer (%d, %d)" % [calls.size(), answers.size()])
	var bars: float = 2 * 4 * mode._beat
	var same := true
	for i in calls.size():
		same = same and calls[i].kind == answers[i].kind and is_equal_approx(float(answers[i].t) - float(calls[i].t), bars)
	_check(same, "the answer is the village's phrase again, two bars later")
	# Through the village's first phrase with no touch: nothing lost or won.
	var change := 0.0
	var t := 0.0
	while t < float(answers[0].t) - 0.3:
		change += mode.step(1.0 / 60.0, {})
		t += 1.0 / 60.0
	_check(is_equal_approx(change, 0.0) and calls.all(func(n): return n.done), "the village plays its own notes; listening costs nothing")
	_check(mode._next_note() == answers[0], "the next note to hit is Sinoi's")
	# A good player wins the prayer in every season's length.
	for phrase in [1, 2, 3]:
		var won := 0
		for i in 6:
			var rules := LandGames.rules("safe_fishing_prayer")
			var m := LandGames.create("safe_fishing_prayer", 120.0, {"seed": 900 + i, "phrase": phrase}, 0.3)
			var cpu := CpuPlayer.new(m, 7.0, 900 + i)
			var meter := float(rules.start)
			var clock := 0.0
			while clock < float(rules.time) and meter > 0.0 and meter < 1.0:
				meter = clampf(meter + cpu.play(1.0 / 60.0 * FightCatalog.speed()) + m.step(1.0 / 60.0 * FightCatalog.speed(), cpu.fingers), 0.0, 1.0)
				m.sounds.clear()
				clock += 1.0 / 60.0
			won += int(meter >= 1.0)
		_check(won >= 4, "a good player wins a %d-bar prayer (%d of 6)" % [phrase, won])


## The prayer's three beats (#1063): every circle is a hit of the beat's own
## bars, on its steps; a bar of the groove alone counts him in, then it comes
## round every bar; the village's drums sound apart from Sinoi's.
func _prayer_beats() -> void:
	_check(PrayerBeats.ids().size() == 3, "three beats")
	for b in PrayerBeats.all():
		var id := str(b.id)
		var bars: Array = b.easy + b.hard + b.end
		_check(bars.all(func(s): return str(s).length() == 16 and str(s).lstrip("LRB.") == ""), "%s: every bar is 16 steps of L, R, B and rests" % id)
		_check(b.easy.size() > 1 and b.hard.size() > 1 and b.end.size() > 1, "%s: enough bars never to repeat one" % id)
		var stream := Sound.effect(str(b.groove))
		_check(stream != null and absf(stream.get_length() - 240.0 / float(b.bpm)) < 0.02, "%s: its groove is one bar long at its %d bpm" % [id, int(b.bpm)])
		var mode := LandGames.create("safe_fishing_prayer", 120.0, {"seed": 5, "phrase": 2, "beat": id}, 0.5)
		var bar: float = mode._beat * 4.0
		_check(is_equal_approx(bar / FightCatalog.speed(), 240.0 / float(b.bpm)) and is_equal_approx(mode.notes[0].t, bar), "%s: heard at its own tempo, after a bar to count him in" % id)
		var written := []
		for i in 2:
			var line := "................"
			for n in mode.notes:
				var step: float = (float(n.t) - bar * (i + 1)) / mode._beat * 4.0
				if n.get("call", false) and step > -0.01 and step < 15.99:
					_check(absf(step - roundf(step)) < 0.001, "%s: a circle sits on a step" % id)
					line[roundi(step)] = ["L", "R", "B"][n.kind]
			written.append(line)
		_check((b.easy + b.hard).has(written[0]) and (b.end as Array).has(written[1]), "%s: the call is the beat's bars, the last one closing it (%s)" % [id, written])
		var starts := []
		var village := 0
		while mode.time < bar * 3.0 - 0.1:
			mode.step(1.0 / 60.0, {})
			if mode.groove != "":
				starts.append(mode.time - mode.groove_at)
				mode.groove = ""
			village += mode.sounds.filter(func(s): return str(s).begins_with("village_")).size()
			mode.sounds.clear()
		_check(starts.size() == 3 and absf(starts[1] - bar) < 0.02 and absf(starts[2] - bar * 2.0) < 0.02, "%s: the groove comes round every bar %s" % [id, starts])
		var hits := 0
		for line in written:
			hits += str(line).replace(".", "").length() + str(line).count("B")
		_check(village == hits, "%s: the village's drums sound once a hit (%d, %d)" % [id, village, hits])
		mode.touch(0, mode.spot(mode.Kind.CENTER), true)
		mode.touch(1, mode.spot(mode.Kind.EDGE), true)
		_check(mode.sounds == ["drum_low", "drum_high"], "%s: Sinoi's drum has a sound of its own" % id)
	_check(FightCatalog.create("tap_tempo", 120.0, {"seed": 1}, 0.5).beat.is_empty(), "Tap Tempo itself keeps its own notes")


## Listen or pray (#1063): the box is shaded while the village drums, from the
## count-in on, counts his turn down over the last bar, and wakes in time for
## an early tap and never before the village's last hit.
func _prayer_listening() -> void:
	for id in PrayerBeats.ids():
		for phrase in [1, 2, 3]:
			var mode := LandGames.create("safe_fishing_prayer", 120.0, {"seed": 11, "phrase": phrase, "beat": id}, 0.8)
			var bar: float = mode._beat * 4.0
			var length: float = bar * phrase
			var good: float = mode.num("good", 0.12)
			var marks := []
			var right := true
			var quiet := true
			while mode.time < bar + length * 3.0 - 0.1:
				mode.step(1.0 / 120.0, {})
				var at: float = mode.time - bar   # into the first round; the next one follows at two lengths
				var into := fposmod(at, length * 2.0)
				var early: float = minf(good, mode._beat * 0.25) - 0.02
				if at < 0.0 or into < length - 0.18 * mode._beat * 4.0:
					right = right and mode.listening()
				elif into > length - early and into < length * 2.0 - good - 0.02:
					right = right and not mode.listening()
				if mode.listening():
					quiet = quiet and mode.targets().is_empty()
				if at < length and (marks.is_empty() or marks[-1] != mode.countdown()):
					marks.append(mode.countdown())
				for n in mode.notes:   # the drum never wakes on the village's own hit
					if n.get("call", false) and absf(mode.time - float(n.t)) < 0.02:
						right = right and mode.listening()
			_check(right, "%s, %d bars: shaded while the village drums, awake on his turn" % [id, phrase])
			_check(quiet, "%s, %d bars: nothing lights up to be hit while he listens" % [id, phrase])
			_check(marks == [-1, 4, 3, 2, 1, -1], "%s, %d bars: four marks count him in %s" % [id, phrase, marks])
	var plain := FightCatalog.create("tap_tempo", 120.0, {"seed": 1}, 0.5)
	_check(not plain.listening() and plain.rounds.is_empty(), "Tap Tempo itself has nothing to listen to")


## The day's beat (#1063): all three in every three days, the same for
## everyone, and so is what the village calls.
func _prayer_beat_of_the_day() -> void:
	var seen := {}
	for block in 6:
		var three := {}
		for i in 3:
			three[Prayer.beat({"play": {"day": block * 3 + i + 1}})] = true
		_check(three.size() == 3, "days %d to %d hear all three beats" % [block * 3 + 1, block * 3 + 3])
		seen[Prayer.beat({"play": {"day": block * 3 + 1}})] = true
	_check(seen.size() > 1, "not always in the same order")
	var a := LandGames.create(Prayer.game(), 120.0, Prayer.overrides({"play": {"day": 7}}))
	var b := LandGames.create(Prayer.game(), 120.0, Prayer.overrides({"play": {"day": 7}}))
	_check(a.beat == b.beat and str(a.notes) == str(b.notes), "the same day, the same call in every game")


## The prayer's day (#752): once a day at the Sanbi docks, the phrase longer
## as the year goes on, and a won prayer's head start until he sleeps.
func _prayer_day() -> void:
	_check(Prayer.here("Sanbi") and not Prayer.here("Forway"), "the Sanbi docks pray")
	_check(LandGames.entry(Prayer.game()).engine == "tap_tempo", "on Tap Tempo's code")
	var lengths := []
	for season in Seasons.ALL:
		for day in range(1, 400):
			if Seasons.of(day) == season:
				lengths.append(Prayer.phrase({"play": {"day": day}}))
				break
	_check(lengths.size() == 4 and lengths[0] <= lengths[1] and lengths[1] <= lengths[2] and lengths[2] <= lengths[3] and lengths[3] > lengths[0], "the call grows longer through the seasons %s" % [lengths])
	var save := {"play": {"day": 10}}
	_check(not Prayer.done_today(save) and Prayer.head_start(save) == 0.0, "no prayer yet: no blessing")
	Prayer.record(save, false)
	_check(Prayer.done_today(save) and not Prayer.blessed(save) and Prayer.head_start(save) == 0.0, "lost: prayed, no blessing")
	Prayer.record(save, true)
	_check(Prayer.blessed(save) and Prayer.head_start(save) > 0.0, "won: the sea listened")
	save.play.day = 11
	_check(not Prayer.done_today(save) and Prayer.head_start(save) == 0.0, "the next day it's gone, and he may pray again")
## Greenbread Catch (#761): a basket for the beans under a bursting
## Greenbread, in Duck and Dodge's place on the road, and its beans.
func _greenbread_catch() -> void:
	_check(FightCatalog.land_only("greenbread_catch") and LandGames.entry("catch_the_greenbread").engine == "greenbread_catch", "Greenbread Catch is a land game on its own engine")
	_check(LandGames.entry("duck_and_dodge").is_empty() and FightCatalog.entry("side_step").is_empty(), "Duck and Dodge went, with its Deep Drop copy")
	var events: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/road_events.json")).events
	var fall: Dictionary = events.filter(func(e): return str(e.id) == "falling_greenbread")[0]
	var choice: Dictionary = fall.choices[0]
	_check(str(choice.play) == "catch_the_greenbread", "a falling Greenbread plays it")
	var beans: Array = (choice.win.loot as Array).filter(func(l): return str(l.item) == "junk_greenbread_beans")
	_check(beans.size() == 1 and float(beans[0].chance) >= 1.0, "a won catch always gives beans")
	# Beans caught fill the meter, fruit in the basket drains it.
	var mode := FightCatalog.create("greenbread_catch", 120.0, {"seed": 3}, 0.5)
	mode.drops = [{"x": mode.basket_x, "y": mode.basket_y() - 1.0, "vy": 60.0, "fruit": false, "r": 1.5, "sway": 0.0}]
	var got := mode.step(0.05, {})
	_check(got > 0.0, "a bean in the basket fills the meter (%.3f)" % got)
	mode.drops = [{"x": mode.basket_x, "y": mode.basket_y() - 1.0, "vy": 60.0, "fruit": true, "r": 5.0, "sway": 0.0}]
	_check(mode.step(0.05, {}) < 0.0, "fruit in the basket drains it")
	var won := 0
	var hard := 0
	for i in 10:
		won += int(BotStress.fight({"id": "catch_the_greenbread", "land": true}, 3, 5, 400 + i).caught)
		hard += int(BotStress.fight({"id": "catch_the_greenbread", "land": true}, 10, 2, 400 + i).caught)
	_check(won >= 6, "a middling player catches enough most times (%d of 10)" % won)
	_check(hard <= 5, "a beginner on the hardest often doesn't (%d of 10)" % hard)


## Night Watch (#754): Wozens as patches darker than the dark, Sinoi's light
## sends them off; it plays round the camp in Scare Them Off's place, and for
## the Blue Wozens at night, with an outline in high contrast.
func _night_watch() -> void:
	_check(FightCatalog.land_only("night_watch") and LandGames.entry("keep_watch").engine == "night_watch", "Night Watch is a land game on its own engine")
	_check(LandGames.entry("scare_them_off").is_empty(), "Scare Them Off went")
	_check(LandGames.hero_art("bandit") != null, "the bandit marker exists")
	var events: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/road_events.json")).events
	var plays := {}
	for e in events:
		for c in e.choices:
			if str(c.get("play", "")) == "keep_watch":
				plays[str(e.id)] = str(c.get("hero", ""))
	_check(plays.has("wozen_pack") and plays.get("blue_wozens_night", "") == "bandit", "the Wozen pack and the Blue Wozens at night play it (%s)" % [plays])
	# A prowler in the light runs; one in the dark creeps on to the camp.
	var mode := FightCatalog.create("night_watch", 120.0, {"seed": 2}, 0.5)
	var lit := {"a": mode.aim, "d": 40.0, "lit": 0.0, "fled": false, "snatched": false}
	mode.prowlers = [lit]
	var got := 0.0
	for i in 60:
		got += mode.step(1.0 / 60.0, {})
	_check(got > 0.0 and lit.fled, "held in the light, it runs (%.3f)" % got)
	mode = FightCatalog.create("night_watch", 120.0, {"seed": 2}, 0.5)
	mode.prowlers = [{"a": mode.aim + PI, "d": 20.0, "lit": 0.0, "fled": false, "snatched": false}]
	got = 0.0
	for i in 120:
		got += mode.step(1.0 / 60.0, {})
	_check(got < 0.0, "out of the light, it reaches the camp (%.3f)" % got)
	# The finger points the light; a stick does too.
	mode.touch(0, mode.camp() + Vector2(0, 30), true)
	_check(is_equal_approx(mode.aim, PI / 2.0), "a finger under the fire points the light down")
	_check(mode.pad_direct() and mode.pad_spot(Vector2.RIGHT, 0.0).x > mode.camp().x, "the stick points it too")
	var won := 0
	for i in 10:
		won += int(BotStress.fight({"id": "keep_watch", "land": true}, 3, 5, 500 + i).caught)
	_check(won >= 6, "a middling player keeps the camp most nights (%d of 10)" % won)


## Wood Hammering (#744): hold, let go as the head lines up; a clean hit
## sinks the nail, a glancing one bends it; a rival who sinks first wins.
func _wood_hammering() -> void:
	_check(FightCatalog.land_only("wood_hammer") and LandGames.entry("wood_hammering").engine == "wood_hammer", "Wood Hammering is a land game on its own engine")
	_check(float(LandGames.rules("wood_hammering").start) < 0.1, "its meter is his nail, so it starts nearly empty")
	var mode := FightCatalog.create("wood_hammer", 120.0, {"seed": 4}, 0.3)
	_check(mode.rivals.size() == 2, "two rivals")
	# A clean, full swing.
	mode.holding = true
	mode.power = 1.0
	mode.time = 0.0   # the head's on the mark at the start
	var got := mode.touch(0, mode.fixed_spot(), false)
	_check(got > 0.1 and mode.depth > 0.1 and mode.turn == mode.Turn.RIVALS, "a clean hit drives the nail in, then the rivals swing (%.2f)" % got)
	# Off the mark: bent.
	mode.turn = mode.Turn.SINOI
	mode.holding = true
	mode.power = 1.0
	mode.time = mode.num("sway", 1.6) / 4.0   # the head at its widest
	var before: float = mode.depth
	mode.touch(0, mode.fixed_spot(), false)
	_check(mode.bent == 1 and is_equal_approx(mode.depth, before), "a glancing hit bends the nail and sinks nothing")
	# A rival sinking first empties the meter.
	mode = FightCatalog.create("wood_hammer", 120.0, {"seed": 4, "rival_skill": 1.0}, 0.3)
	mode.turn = mode.Turn.RIVALS
	mode._rival_index = 0
	mode._rival_next = 0.0
	mode.rivals[0].depth = 0.99
	var lost := 0.0
	for i in 200:
		lost += mode.step(1.0 / 60.0, {})
		if mode.turn == mode.Turn.DONE:
			break
	_check(mode.turn == mode.Turn.DONE and lost <= -1.0, "a rival who sinks first wins (%.2f)" % lost)
	var won := 0
	var beginner := 0
	for i in 10:
		won += int(BotStress.fight({"id": "wood_hammering", "land": true}, 3, 8, 600 + i).caught)
		beginner += int(BotStress.fight({"id": "wood_hammering", "land": true}, 3, 2, 600 + i).caught)
	_check(won >= 7, "a good player sinks his nail first most nights (%d of 10)" % won)
	_check(beginner <= 3, "a beginner mostly doesn't (%d of 10)" % beginner)


## The tavern (#744): wherever there's an inn to pay for; each game once a
## night, won or lost; won, its prize.
func _tavern() -> void:
	_check(Tavern.games().any(func(g): return str(g.game) == "wood_hammering"), "Wood Hammering is played in the tavern")
	for g in Tavern.games():
		_check(not LandGames.entry(str(g.game)).is_empty() and (int(g.get("prize", 0)) > 0 or int(g.get("stake", 0)) > 0), "%s is a land game with a prize or a stake" % g.game)
	var town := ""
	for p in JSON.parse_string(FileAccess.get_file_as_string("res://data/places.json")).places:
		if not Inn.tiers_at(str(p.name)).is_empty():
			town = str(p.name)
			break
	_check(town != "" and Tavern.here({"location": town, "play": {"day": 1}}), "a place with an inn has a tavern (%s)" % town)
	var save := {"location": town, "pearls": 10, "play": {"day": 5}}
	_check(not Tavern.played(save, "wood_hammering"), "not played yet tonight")
	Tavern.start(save, "wood_hammering")
	_check(Tavern.finish(save, "wood_hammering", false) == 0 and Tavern.played(save, "wood_hammering") and int(save.pearls) == 10, "lost: played, no prize")
	var paid := Tavern.finish(save, "wood_hammering", true)
	_check(paid == Tavern.prize("wood_hammering") and int(save.pearls) == 10 + paid, "won: the prize")
	save.play.day = 6
	_check(not Tavern.played(save, "wood_hammering"), "the next night he may play again")


## Bone Sack (#743): bones into swinging sacks, in the tavern; every miss a
## gulp that sways the aim a little more, and none with Generous timing.
func _bone_sack() -> void:
	_check(FightCatalog.land_only("bone_sack") and LandGames.entry("bone_sack_game").engine == "bone_sack", "Bone Sack is a land game on its own engine")
	_check(Tavern.games().any(func(g): return str(g.game) == "bone_sack_game"), "it's played in the tavern")
	var mode := FightCatalog.create("bone_sack", 120.0, {"seed": 6}, 0.3)
	_check(mode.sacks.size() == 3, "three sacks")
	# A bone falling into a sack's mouth.
	var m: Vector2 = mode.sack_at(mode.sacks[0])
	mode.bones = [{"at": m + Vector2(0, -2), "v": Vector2(0, 60), "done": false}]
	_check(mode.step(0.05, {}) > 0.0, "a bone in a sack fills the meter")
	# A bone off the box: a miss, a gulp.
	mode.bones = [{"at": Vector2(2, 119), "v": Vector2(0, 200), "done": false}]
	var got := mode.step(0.05, {})
	_check(got < 0.0 and mode.misses == 1, "a miss drains it and counts a gulp")
	mode.misses = 5
	mode.time = 0.7
	var was := AccessSettings.generous
	AccessSettings.generous = false
	_check(absf(mode.sway()) > 0.0, "gulps sway the aim")
	AccessSettings.generous = true
	_check(mode.sway() == 0.0, "never with Generous timing on")
	AccessSettings.generous = was
	_check(mode.pad_direct() and mode.pad_spot(Vector2.UP, 0.0).y < mode.hand().y, "the stick aims the throw")
	var won := 0
	for i in 10:
		won += int(BotStress.fight({"id": "bone_sack_game", "land": true}, 3, 8, 700 + i).caught)
	_check(won >= 7, "a good player sinks enough bones most nights (%d of 10)" % won)


## Stealball and Flat Steel (#742): knock the middle balls out of the
## square in turns with a rival; Flat Steel only in Forway, on the night's
## table, for a bigger stake; a stake is put up and a win pays it back twice.
func _stealball() -> void:
	for pair in [["stealball_game", "stealball"], ["flat_steel_game", "flat_steel"]]:
		_check(FightCatalog.land_only(pair[1]) and LandGames.entry(pair[0]).engine == pair[1], "%s is a land game on its own engine" % pair[0])
	var forway := {"location": "Forway", "pearls": 100, "play": {"day": 3}}
	var other := {"location": "Sanbi", "pearls": 100, "play": {"day": 3}}
	var names := func(s): return Tavern.games_here(s).map(func(g): return str(g.game))
	_check(names.call(forway).has("flat_steel_game") and not names.call(other).has("flat_steel_game"), "Flat Steel only in Forway's tavern")
	_check(names.call(other).has("stealball_game"), "Stealball in any tavern")
	# The stake.
	var stake := Tavern.stake("stealball_game")
	_check(stake > 0 and Tavern.can_play(forway, "stealball_game"), "Stealball has a stake, and he can put it up")
	Tavern.start(forway, "stealball_game")
	_check(int(forway.pearls) == 100 - stake, "playing puts the stake up")
	_check(Tavern.finish(forway, "stealball_game", true) == stake * 2 and int(forway.pearls) == 100 + stake, "a win pays it back twice")
	var poor := {"location": "Forway", "pearls": Tavern.stake("flat_steel_game") - 1, "play": {"day": 3}}
	_check(not Tavern.can_play(poor, "flat_steel_game"), "no stake, no game")
	# The night's table: the same for everyone that night, and not always the same.
	var t1: Dictionary = Tavern.overrides(forway, "flat_steel_game")
	_check(t1.has("table") and t1 == Tavern.overrides(forway.duplicate(true), "flat_steel_game"), "the night's table is the same roll")
	var seen := {}
	for day in range(1, 15):
		seen[Tavern.overrides({"location": "Forway", "play": {"day": day}}, "flat_steel_game").table] = true
	_check(seen.size() > 1, "the table changes from night to night")
	_check(Tavern.overrides(forway, "stealball_game").is_empty(), "Stealball has no tables")
	# A ball knocked out of the square by Sinoi is his; the count is odd.
	var mode := FightCatalog.create("stealball", 120.0, {"seed": 1}, 0.3)
	_check(mode._total % 2 == 1, "an odd number of balls: no ties (%d)" % mode._total)
	mode.balls = [{"at": Vector2(60, 30), "v": Vector2(0, -150), "kind": "gem", "out": false}, {"at": Vector2(60, 60), "v": Vector2.ZERO, "kind": "gem", "out": false}]
	mode.turn = mode.Turn.ROLLING
	mode._shooter_of = "sinoi"
	var got := 0.0
	for i in 240:
		got += mode.step(1.0 / 60.0, {})
		if mode.turn != mode.Turn.ROLLING:
			break
	_check(mode.mine == 1 and got > 0.0, "a ball he knocks out is his (%.2f)" % got)
	# Flat Steel: a sink zone takes a ball for the table.
	var flat := FightCatalog.create("flat_steel", 120.0, {"seed": 1, "table": 0}, 0.3)
	var sink: Rect2 = flat._zones().filter(func(z): return z.kind == "sink")[0].rect
	flat.balls = [{"at": sink.get_center() - Vector2(8, 0), "v": Vector2(80, 0), "kind": "gem", "out": false}, {"at": Vector2(60, 60), "v": Vector2.ZERO, "kind": "gem", "out": false}]
	flat.turn = flat.Turn.ROLLING
	flat._shooter_of = "sinoi"
	for i in 240:
		flat.step(1.0 / 60.0, {})
		if flat.turn != flat.Turn.ROLLING:
			break
	_check(flat.balls[0].out and flat.mine == 0, "a sink zone takes the ball for the table")


## Patch the Boat (#767): trace a crack to seal it; open ones let water in,
## spread and split; played when a wave cracks the hull at sea.
func _patch_the_boat() -> void:
	_check(FightCatalog.land_only("patch_boat") and LandGames.entry("patch_the_boat").engine == "patch_boat", "Patch the Boat is a land game on its own engine")
	_check(str(LandGames.entry("patch_the_boat").hero) == "boat", "with the boat's marker")
	var events: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/road_events.json")).events
	var storm: Array = events.filter(func(e): return str(e.id) == "storm_leak")
	_check(storm.size() == 1 and (RoadEvents.event(str(storm[0].id)).get("regions", []) as Array).has("Sea & Islands") and (storm[0].choices as Array).any(func(c): return str(c.get("play", "")) == "patch_the_boat"), "a wave cracking the hull at sea plays it")
	var mode := FightCatalog.create("patch_boat", 120.0, {"seed": 7}, 0.3)
	_check(mode.open_cracks() >= 2, "it starts with cracks open (%d)" % mode.open_cracks())
	# No hand on the hull: the water comes in.
	var idle := 0.0
	for i in 60:
		idle += mode.step(1.0 / 60.0, {})
	_check(idle < 0.0 and mode.water > 0.0, "open cracks let the water in (%.3f)" % idle)
	# Tracing one crack all the way seals it.
	var c: Dictionary = mode.cracks[0]
	var got := 0.0
	for i in 600:
		if c.sealed:
			break
		got += mode.step(1.0 / 60.0, {0: mode.point_at(c.points, c.done + 2.0)})
	_check(c.sealed, "tracing a crack from its dot to its tip seals it")
	# An untraced crack spreads.
	var open: Dictionary = mode.cracks.filter(func(k): return not k.sealed)[0]
	var before: float = mode.length_of(open.points)
	for i in 180:
		mode.step(1.0 / 60.0, {})
	_check(mode.length_of(open.points) > before, "an open crack spreads")
	_check(PadPlay.no_hold("patch_boat"), "a controller's brush is always down")
	var won := 0
	for i in 10:
		won += int(BotStress.fight({"id": "patch_the_boat", "land": true}, 3, 5, 900 + i).caught)
	_check(won >= 7, "a middling player keeps the boat afloat most times (%d of 10)" % won)


## Read the Smoke (#766): a Nari signal or a bandit fake; right fills, wrong
## drains, too slow drains a little; played on the road before bandits.
func _read_the_smoke() -> void:
	_check(FightCatalog.land_only("smoke_read") and LandGames.entry("read_the_smoke").engine == "smoke_read", "Read the Smoke is a land game on its own engine")
	var events: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/road_events.json")).events
	var smoke: Array = events.filter(func(e): return str(e.id) == "nari_smoke")
	_check(smoke.size() == 1 and (smoke[0].choices as Array).any(func(c): return str(c.get("play", "")) == "read_the_smoke"), "smoke over the road plays it")
	var mode := FightCatalog.create("smoke_read", 120.0, {"seed": 8}, 0.3)
	_check(mode.contrast_match() != Color(0, 0, 0, 0), "its colours carry meaning, so it says which counts")
	_check(mode.pad_buttons().size() == 2, "L1 and R1 answer on a controller")
	var right: float = mode.touch(0, mode.answer_rect(not mode.fake).get_center(), true)
	_check(right > 0.0, "the right answer fills the meter")
	mode.step(1.0, {})   # the pause, then the next smoke
	mode.step(0.1, {})
	var wrong: float = mode.touch(0, mode.answer_rect(mode.fake).get_center(), true)
	_check(wrong < 0.0, "the wrong one drains it")
	mode.step(1.0, {})
	var late := 0.0
	for i in 600:
		late += mode.step(1.0 / 60.0, {})
		if mode.answered:
			break
	_check(late < 0.0, "not deciding in time drains a little")
	# Over many smokes, the easy fakes show their tells.
	var tells := 0
	var fakes := 0
	var easy := FightCatalog.create("smoke_read", 120.0, {"seed": 9}, 0.0)
	for r in 20:
		easy._new_round()
		for i in 180:
			easy.step(1.0 / 60.0, {})
		if easy.fake:
			fakes += 1
			var lumpy: bool = easy.puffs.any(func(p): return p.lumpy)
			var uneven := false
			for k in range(1, easy._puff_times.size()):
				uneven = uneven or absf(float(easy._puff_times[k]) - float(easy._puff_times[k - 1]) - easy.num("beat", 0.7)) > 0.05
			tells += int(lumpy or uneven)
	_check(fakes > 0 and tells == fakes, "an easy fake always shows a tell (%d of %d)" % [tells, fakes])
	var won := 0
	for i in 10:
		won += int(BotStress.fight({"id": "read_the_smoke", "land": true}, 3, 5, 950 + i).caught)
	_check(won >= 8, "a careful reader gets through on the road's difficulty (%d of 10)" % won)


## Territory Snipping (#746): the World Lore's dart game in the tavern, on
## the Playground's board: a dart claims, a dart on the other's cancels both,
## smaller is worth more, more points when the 25-second clock runs out wins.
func _territory_snipping() -> void:
	_check(FightCatalog.land_only("territory_snip") and LandGames.entry("territory_snipping").engine == "territory_snip", "Territory Snipping is a land game on its own engine")
	_check(Tavern.games().any(func(g): return str(g.game) == "territory_snipping"), "it's played in the tavern")
	_check(is_equal_approx(float(LandGames.rules("territory_snipping").time), 25.0), "on the lore's 25-second clock")
	var mode: FightMode = FightCatalog.create("territory_snip", 120.0, {"seed": 4, "scatter": 0.0, "rival_saves": 0}, 0.3)
	_check(int(mode.left.you) == 10 and int(mode.left.rival) == 10, "10 darts each")
	var c: Vector2 = mode.center()
	_check(int(mode.zone_at(c).value) == 10 and int(mode.zone_at(c + Vector2(mode.radius() * 0.8, 0)).value) == 1, "the tiny centre is worth the most, the big outer ground the least")
	_check(mode.zone_at(c + Vector2(mode.radius() * 1.2, 0)).is_empty(), "off the board is nothing")
	mode.touch(0, c, true)
	_check(int(mode.scores().you) == 10, "a dart claims its territory")
	mode._land("rival", c)
	_check(int(mode.scores().you) == 0 and int(mode.scores().rival) == 0, "a dart where the other's is cancels both")
	# Each town's regular has his own habit, the same every night.
	var save := {"location": "Forway", "play": {"day": 3}}
	var later := {"location": "Forway", "play": {"day": 9}}
	_check(Tavern.overrides(save, "territory_snipping").has("habit") and Tavern.regular(save, "territory_snipping") == Tavern.regular(later, "territory_snipping"), "a town's regular keeps his habit night after night")
	var habits := {}
	for town in ["Forway", "Sanbi", "Gandew", "Freeish", "Waterfall", "Cruro"]:
		habits[Tavern.regular({"location": town}, "territory_snipping")] = true
	_check(habits.size() >= 2, "towns have different regulars")
	# The habits show where he throws.
	var outer := 0
	var centre := 0
	var other_outer := 0
	var other_centre := 0
	for i in 5:
		var a: FightMode = FightCatalog.create("territory_snip", 120.0, {"seed": 40 + i, "habit": 0, "rival_saves": 0}, 0.3)
		var b: FightMode = FightCatalog.create("territory_snip", 120.0, {"seed": 40 + i, "habit": 1, "rival_saves": 0}, 0.3)
		for k in 8:
			a._rival_throw()
			b._rival_throw()
		centre += a.darts.filter(func(d): return int(a.zones[int(d.zone)].value) >= 5).size()
		other_centre += b.darts.filter(func(d): return int(b.zones[int(d.zone)].value) >= 5).size()
		outer += b.darts.filter(func(d): return int(b.zones[int(d.zone)].value) <= 1).size()
		other_outer += a.darts.filter(func(d): return int(a.zones[int(d.zone)].value) <= 1).size()
	_check(centre > other_centre * 2 and outer > other_outer * 2, "the centre-lover goes for the middle, the other for the big ground (%d vs %d, %d vs %d)" % [centre, other_centre, outer, other_outer])
	# Time's up: more points wins, a draw loses.
	var up: FightMode = FightCatalog.create("territory_snip", 120.0, {"seed": 5, "scatter": 0.0}, 0.3)
	up.touch(0, up.center(), true)
	_check(up.won_at_time_up(), "ahead when the clock runs out: a win")
	up._land("rival", up.center())
	_check(not up.won_at_time_up(), "a draw: the house keeps the pot")
	var won := 0
	for i in 10:
		won += int(BotStress.fight({"id": "territory_snipping", "land": true}, 3, 5, 970 + i).caught)
	_check(won >= 6, "a thoughtful thrower wins most nights on the tavern's difficulty (%d of 10)" % won)


## Forage the Wilds (#760): Steen among look-alike weeds, told by shape;
## played by the road, won it gives Steen bundles; closer weeds later in
## the year.
func _forage_the_wilds() -> void:
	_check(FightCatalog.land_only("forage") and LandGames.entry("forage_the_wilds").engine == "forage", "Forage the Wilds is a land game on its own engine")
	var events: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/road_events.json")).events
	var wild: Array = events.filter(func(e): return str(e.id) == "wild_steen")
	_check(wild.size() == 1 and (wild[0].choices as Array).any(func(c): return str(c.get("play", "")) == "forage_the_wilds" and int(c.get("win", {}).get("steen", 0)) > 0), "wild Steen by the road plays it, and a win gives Steen")
	var mode: FightMode = FightCatalog.create("forage", 120.0, {"seed": 6}, 0.3)
	var steen: Array = mode.plants.filter(func(p): return str(p.kind) == "steen")
	_check(steen.size() >= 2 and steen.size() < mode.plants.size(), "a patch has a few Steen among weeds")
	_check(mode.targets().is_empty(), "nothing points at the Steen: telling it apart is the game")
	var weed: Dictionary = mode.plants.filter(func(p): return str(p.kind) != "steen")[0]
	_check(mode.touch(0, weed.at, true) < 0.0, "a weed drains the meter")
	_check(is_zero_approx(mode.touch(0, weed.at, true)), "the same shaking weed again costs nothing more")
	var left: int = mode.steen_left()
	_check(mode.touch(0, steen[0].at, true) > 0.0 and mode.steen_left() == left - 1, "a Steen fills it and is picked")
	_check(is_zero_approx(mode.touch(0, Vector2(-50, -50), true)), "bare ground does nothing")
	var patch: Array = mode.plants.duplicate()
	for p in mode.plants.filter(func(q): return str(q.kind) == "steen"):
		mode.touch(0, p.at, true)
	_check(mode.picked == steen.size() and mode.plants != patch and mode.steen_left() > 0, "every Steen picked, a new patch grows")
	# Only the shape tells: every plant is the same green, give or take.
	var tints: Array = mode.plants.map(func(p): return absf(float(p.tint)))
	_check(tints.all(func(t): return t <= 0.06), "no colour tell")
	# Later in the year, closer look-alikes.
	var spring := LandGames.season_tuning("forage_the_wilds", "spring")
	var winter := LandGames.season_tuning("forage_the_wilds", "winter")
	_check(float(winter.close) > float(spring.close), "winter's weeds look more like Steen than spring's")
	var near := 0
	var far := 0
	for i in 10:
		var w: FightMode = FightCatalog.create("forage", 120.0, winter.merged({"seed": 60 + i}), 0.3)
		var sp: FightMode = FightCatalog.create("forage", 120.0, spring.merged({"seed": 60 + i}), 0.3)
		near += w.plants.filter(func(p): return str(p.kind) in ["fan5", "broad7"]).size()
		far += sp.plants.filter(func(p): return str(p.kind) in ["fan5", "broad7"]).size()
	_check(near > far, "more close look-alikes in winter (%d) than spring (%d)" % [near, far])
	# A win's Steen goes to his habit, and he chews one if he went without.
	var save := {"play": {"steen": {"sticks": 0, "without": 2}}}
	var lines := RoadEvents.apply(save, {"steen": 2}, RandomNumberGenerator.new())
	_check(Steen.sticks(save) == 1 and Steen.without(save) == 0 and lines[0].what == "steen" and lines[0].chewed, "two bundles: he chews one at once and keeps one")
	var won := 0
	for i in 10:
		won += int(BotStress.fight({"id": "forage_the_wilds", "land": true}, 3, 5, 990 + i).caught)
	_check(won >= 7, "a careful forager fills his pocket most times on the road's difficulty (%d of 10)" % won)


## Lighthouse Keeper Shift (#758): the Fost Stone's glow in its band, the
## beam on the boats, the stone swapped when it dims; a shift a day at
## Forway's lighthouse, a timehunk of his time, pearls when won.
func _lighthouse_shift() -> void:
	_check(FightCatalog.land_only("lighthouse_shift") and LandGames.entry("lighthouse_keeper_shift").engine == "lighthouse_shift", "Lighthouse Keeper Shift is a land game on its own engine")
	_check(Lighthouse.here("Forway") and not Lighthouse.here("Sanbi"), "Forway's lighthouse hires")
	var mode: FightMode = FightCatalog.create("lighthouse_shift", 120.0, {"seed": 7}, 0.3)
	var full: float = mode.reach()
	mode.glow = 0.1
	_check(mode.reach() < full, "a thirsty stone's beam reaches less far")
	var before: float = mode.glow
	var rects: Dictionary = mode.band_buttons(FightCatalog.box_gap())
	mode.touch(1, (rects["Pump"] as Rect2).get_center(), true)
	mode.touch(1, (rects["Pump"] as Rect2).get_center(), false)
	_check(mode.glow > before, "Pump gives it water")
	mode.glow = 0.6
	mode.step(1.0, {})
	_check(mode.glow < 0.6 and mode.wear > 0.0, "the stone drinks and wears as the shift goes on")
	# A boat in the beam keeps its bearings; one in the dark loses them.
	mode.boats = [{"at": Vector2(60, 40), "speed": 0.0, "dark": 1.0, "gone": false}]
	mode.glow = 0.6
	mode.step(0.016, {0: Vector2(60, 40)})
	_check(mode.lit(Vector2(60, 40)) and float(mode.boats[0].dark) < 1.0, "the beam follows the finger and lights the boat")
	mode.step(0.016, {0: Vector2(5, 60)})
	_check(not mode.lit(Vector2(60, 40)) and float(mode.boats[0].dark) > 0.98, "out of the beam, it's in the dark again")
	var crash: FightMode = FightCatalog.create("lighthouse_shift", 120.0, {"seed": 8}, 0.3)
	crash.boats = [{"at": Vector2(60, 40), "speed": 0.0, "dark": 10.0, "gone": false}]
	_check(crash.step(0.016, {0: Vector2(5, 60)}) < 0.0 and crash.wrecked == 1, "too long in the dark: on the rocks")
	var home: FightMode = FightCatalog.create("lighthouse_shift", 120.0, {"seed": 9}, 0.3)
	home.boats = [{"at": Vector2(130, 40), "speed": 20.0, "dark": 0.0, "gone": false}]
	_check(home.step(0.016, {}) > 0.0 and home.saved == 1, "across the box: home safe")
	# The stone dims for good and is swapped, with dark while it goes in.
	mode.wear = 1.0
	mode.glow = 0.6
	_check(mode.reach() < full, "a stone dimmed for good barely lights")
	mode.touch(1, (rects["Swap"] as Rect2).get_center(), true)
	_check(is_zero_approx(mode.reach()), "while the new stone goes in, it's dark")
	mode.step(2.0, {})
	_check(mode.wear < 0.5 and mode.reach() > 0.0, "a fresh stone lights again")
	var fresh: FightMode = FightCatalog.create("lighthouse_shift", 120.0, {"seed": 10}, 0.3)
	fresh.touch(1, (rects["Swap"] as Rect2).get_center(), true)
	_check(is_zero_approx(fresh.swapping), "a fresh stone stays in")
	# A shift a day: a timehunk, pearls when won.
	var save := {"pearls": 0, "play": {"day": 5, "energy": 8, "clock": 600.0, "bar_used": 0.0}}
	Lighthouse.begin(save)
	_check(Lighthouse.done_today(save) and int(save.play.energy) == 7, "a shift takes a timehunk's energy and counts for the day")
	_check(Lighthouse.finish(save, true) == Lighthouse.pay() and int(save.pearls) == Lighthouse.pay(), "a won shift pays the keeper's pearls")
	var lost := {"pearls": 0, "play": {"day": 5, "energy": 8, "clock": 600.0, "bar_used": 0.0}}
	Lighthouse.begin(lost)
	_check(Lighthouse.finish(lost, false) == 0 and int(lost.pearls) == 0, "a lost one pays nothing")
	_check(Lighthouse.tired({"play": {"energy": 0}}), "no energy, no shift")
	var won := 0
	for i in 10:
		won += int(BotStress.fight({"id": "lighthouse_keeper_shift", "land": true}, 3, 5, 950 + i).caught)
	_check(won >= 7, "a steady keeper gets the boats home on most shifts (%d of 10)" % won)


## Fog Navigation (#768): the compass wanders; steer by the lighthouse's
## flashes and the surf, which has a visual twin. The sea fog and the
## Ptaina play it.
func _fog_navigation() -> void:
	_check(FightCatalog.land_only("fog_nav") and LandGames.entry("fog_navigation").engine == "fog_nav" and LandGames.entry("steer_past_the_ptaina").engine == "fog_nav", "Fog Navigation and Steer Past the Ptaina run on their own engine")
	var events: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/road_events.json")).events
	var plays := {}
	for e in events:
		for c in e.choices:
			if c.has("play"):
				plays[str(e.id)] = plays.get(str(e.id), []) + [str(c.play)]
	_check((plays.get("sea_fog", []) as Array).has("fog_navigation") and (plays.get("ptaina", []) as Array).has("steer_past_the_ptaina"), "the sea fog and the Ptaina play them")
	var mode: FightMode = FightCatalog.create("fog_nav", 120.0, {"seed": 3, "drift": 0.0}, 0.3)
	mode.heading = 0.0
	mode.offset = 0.0
	_check(is_zero_approx(mode.light_bearing()), "on course, the light shows dead ahead")
	mode.heading = 0.3
	_check(mode.light_bearing() < 0.0, "the bow turned right: the light shows to the left")
	mode.heading = 0.0
	mode.step(0.5, {0: Vector2(110, 90)})
	_check(mode.heading > 0.0, "a finger right of the middle turns the bow right")
	mode.heading = 0.4
	var before: float = mode.offset
	mode.step(0.5, {})
	_check(mode.offset > before, "a bow turned right carries the boat right")
	var on: FightMode = FightCatalog.create("fog_nav", 120.0, {"seed": 3, "drift": 0.0}, 0.3)
	on.heading = 0.0
	_check(on.step(0.1, {}) > 0.0, "on the lane, the meter fills")
	on.offset = 0.99
	on.heading = 0.5
	_check(on.step(0.1, {}) < 0.0 and on.hits == 1 and absf(on.offset) < 0.99, "past the edge: the rocks, and the boat pushed off")
	# The surf: a sound with a caption (its breakers are drawn whatever the sound).
	var surf: FightMode = FightCatalog.create("fog_nav", 120.0, {"seed": 3, "drift": 0.0}, 0.3)
	surf.offset = 0.8
	surf.heading = 0.0
	surf.sounds.clear()
	surf.step(0.016, {})
	var access: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/access.json"))
	_check(surf.sounds.has("surf") and access.captions.has("surf") and Blip.build_all().has("surf"), "near the rocks, the surf sounds, with a caption")
	var won := 0
	for i in 10:
		won += int(BotStress.fight({"id": "fog_navigation", "land": true}, 3, 5, 940 + i).caught)
	_check(won >= 7, "a sailor who reads the light and the surf gets through most fogs (%d of 10)" % won)


## Egua Gait (#748): on his Egua, Run for It becomes Ride for It; gaits
## against the chase, breath against the load, petting to rest.
func _ride_for_it() -> void:
	_check(FightCatalog.land_only("egua_gait") and LandGames.entry("ride_for_it").engine == "egua_gait", "Ride for It runs on its own engine")
	var on_foot := {"play": {}}
	var riding := {"play": {}}
	Egua.give(riding, str(Egua.kinds()[0].id))
	_check(LandGames.road_game("run_for_it", on_foot) == "run_for_it" and LandGames.road_game("run_for_it", riding) == "ride_for_it", "without an Egua he runs, with one he rides")
	_check(LandGames.road_game("read_the_smoke", riding) == "read_the_smoke", "other games stay as they are")
	_check(is_zero_approx(float(LandGames.road_tuning("ride_for_it", {"play": {}}).get("load", -1.0))), "an empty backpack is no load")
	var mode: FightMode = FightCatalog.create("egua_gait", 120.0, {"seed": 4}, 0.3)
	var g: int = mode.gait
	mode.touch(0, Vector2(60, 80), true)
	mode.touch(0, Vector2(60, 50), false)
	_check(mode.gait == g + 1, "a swipe up: a faster gait")
	mode.touch(0, Vector2(60, 50), true)
	mode.touch(0, Vector2(60, 80), false)
	_check(mode.gait == g, "a swipe down: a slower one")
	var light: FightMode = FightCatalog.create("egua_gait", 120.0, {"seed": 4, "load": 0.0}, 0.3)
	var heavy: FightMode = FightCatalog.create("egua_gait", 120.0, {"seed": 4, "load": 1.0}, 0.3)
	_check(heavy.tire_rate(3) > light.tire_rate(3) and light.tire_rate(3) > light.tire_rate(1), "a gallop tires it more than a trot, and more again under a full load")
	var rest: FightMode = FightCatalog.create("egua_gait", 120.0, {"seed": 4}, 0.3)
	rest.gait = 0
	rest.stamina = 0.5
	rest.step(0.5, {})
	var plain: float = rest.stamina
	rest.touch(0, Vector2(60, 80), true)
	rest.step(0.3, {0: Vector2(60, 80)})
	rest.step(0.5, {0: Vector2(60, 80)})
	_check(rest.petting and rest.stamina - plain > 0.1, "at a walk, a hand held still pets it and it gets its breath back faster")
	var tired: FightMode = FightCatalog.create("egua_gait", 120.0, {"seed": 4}, 0.3)
	tired.gait = 3
	tired.stamina = 0.01
	tired.step(0.5, {})
	_check(tired.spent and tired.gait == 0, "out of breath, it drops to a walk")
	tired.shift(true)
	_check(tired.gait == 0, "and won't go faster until it's back")
	var chased: FightMode = FightCatalog.create("egua_gait", 120.0, {"seed": 4}, 0.3)
	chased.gap = 0.01
	chased.gait = 0
	_check(chased.step(0.5, {}) < 0.0 and chased.catches == 1, "caught up: the meter drops")
	var won := 0
	for i in 10:
		won += int(BotStress.fight({"id": "ride_for_it", "land": true}, 3, 5, 930 + i).caught)
	_check(won >= 7, "a rider who knows his Egua gets away most times (%d of 10)" % won)


## Wood People Herding (#751): a tap shakes the ground and pushes them
## away; they root at the fost stone; on the road they block it.
func _wood_people_herding() -> void:
	_check(FightCatalog.land_only("wood_herd") and LandGames.entry("wood_people_herding").engine == "wood_herd", "Wood People Herding runs on its own engine")
	var events: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/road_events.json")).events
	var ev: Array = events.filter(func(e): return str(e.id) == "wood_people")
	_check(ev.size() == 1 and (ev[0].choices as Array).any(func(c): return str(c.get("play", "")) == "wood_people_herding"), "the Wood People on the road play it")
	var mode: FightMode = FightCatalog.create("wood_herd", 120.0, {"seed": 5, "count": 3, "rocks": 0, "drift": 0.0, "pull": 0.0}, 0.3)
	_check(mode.people.size() == 3 and mode.left() == 3, "three Wood People to herd")
	var one: Dictionary = mode.people[0]
	var at: Vector2 = one.at
	mode.touch(0, at + Vector2(0, 8), true)
	mode.step(0.2, {})
	_check(float(one.at.y) < at.y, "a tap below one pushes it up, away from the tap")
	var far: Dictionary = mode.people[2]
	var far_at: Vector2 = far.at
	_check(far_at.distance_to(at) > float(mode.tuning.get("reach", 34)) or (far.at as Vector2).distance_to(far_at) < 6.0, "one far from the tap barely moves")
	one.at = mode.stone + Vector2(3, 0)
	one.vel = Vector2.ZERO
	_check(mode.step(0.016, {}) > 0.0 and bool(one.rooted) and mode.left() == 2, "at the fost stone it roots, and the meter fills")
	var road: FightMode = FightCatalog.create("wood_herd", 120.0, {"seed": 5, "count": 3, "rocks": 0, "drift": 0.0, "pull": 0.0}, 0.3)
	road.people[1].at = Vector2(60, road.road_top() + 4.0)
	_check(road.step(0.5, {}) < 0.0, "one on the road drains it")
	var hard: FightMode = FightCatalog.create("wood_herd", 120.0, {"seed": 5}, 1.0)
	var easy: FightMode = FightCatalog.create("wood_herd", 120.0, {"seed": 5}, 0.0)
	_check(hard.people.size() > easy.people.size() and hard.rocks.size() > easy.rocks.size(), "harder: more of them, and rocks in the way")
	var won := 0
	for i in 10:
		won += int(BotStress.fight({"id": "wood_people_herding", "land": true}, 0, 5, 920 + i).caught)
	_check(won >= 7, "a herder who taps behind them gets them rooted on an easy road (%d of 10)" % won)


## Roundie Trade (#756): repeat the Roundie's gestures; understood, it pays
## back better, at sea and on the shore.
func _roundie_trade() -> void:
	_check(FightCatalog.land_only("roundie_trade") and LandGames.entry("talk_with_a_roundie").engine == "roundie_trade", "Roundie Trade runs on its own engine")
	var mode: FightMode = FightCatalog.create("roundie_trade", 120.0, {"seed": 6}, 0.3)
	var first: int = mode.gesture.size()
	_check(mode.showing and first >= 2, "it starts by showing a gesture")
	mode.touch(0, Vector2(60, 60), true)
	_check(is_zero_approx(mode.touch(0, Vector2(60, 20), false)), "no answering while it shows")
	mode.step(5.0, {})
	_check(not mode.showing, "then it's Sinoi's turn")
	var wrong := (int(mode.gesture[0]) + 1) % 4
	_check(mode.wave(wrong) < 0.0 and mode.showing, "a wrong wave drains the meter and it shows the gesture again")
	mode.step(5.0, {})
	var got := 0.0
	for d in mode.gesture.duplicate():
		got += mode.wave(int(d))
	_check(got > 0.0 and mode.gesture.size() == first + 1, "all of it right fills the meter, and the next gesture is a wave longer")
	_check(mode.dir_of(Vector2(0, -20)) == 0 and mode.dir_of(Vector2(20, 2)) == 1 and mode.dir_of(Vector2(0, 20)) == 2 and mode.dir_of(Vector2(-20, 0)) == 3, "swipes read up, right, down and left")
	# At sea: understood, they take the best fish and pay back better.
	var events: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/road_events.json")).events
	var sea: Dictionary = events.filter(func(e): return str(e.id) == "white_roundies")[0]
	_check((sea.choices as Array).any(func(c): return str(c.get("play", "")) == "talk_with_a_roundie"), "the sea's White Roundies can be talked with first")
	_check(Roundies.gesture_value(20) > 20, "understood, a fish counts for more")
	# On the shore: once a visit; understood, the next fish is likelier paid back.
	var save := {"location": "Freeish", "play": {"day": 1}}
	_check(not Roundies.talked(save, "Freeish"), "not talked yet")
	Roundies.record_talk(save, "Freeish", true)
	_check(Roundies.talked(save, "Freeish") and Roundies.understood(save, "Freeish"), "talked, and understood")
	var won := 0
	for i in 10:
		won += int(BotStress.fight({"id": "talk_with_a_roundie", "land": true}, 3, 5, 910 + i).caught)
	_check(won >= 8, "someone watching closely talks with it most times (%d of 10)" % won)


## Fish Ball Stall (#763): grind, roll, fry, skewer; every stick sold pays;
## a day's work in Sanbi.
func _fish_ball_stall() -> void:
	_check(FightCatalog.land_only("fish_balls") and LandGames.entry("fish_ball_stall").engine == "fish_balls", "Fish Ball Stall runs on its own engine")
	_check(FishBallStall.here("Sanbi") and not FishBallStall.here("Forway"), "Sanbi's stalls hire")
	var mode: FightMode = FightCatalog.create("fish_balls", 120.0, {"seed": 3}, 0.3)
	var c: Vector2 = mode.mortar()
	_check(mode.phase == 0, "it starts at the mortar")
	for k in 20:
		mode.step(0.05, {0: c + Vector2.from_angle(k * 0.6) * 15.0})
	_check(mode.phase == 1, "circling the mortar grinds the fish")
	for k in 5:
		mode.touch(0, c, true)
	_check(mode.phase == 2, "five taps roll ten balls")
	mode.touch(0, c, true)
	mode.step(float(mode.tuning.get("fry", 1.4)) if typeof(mode.tuning.get("fry")) != TYPE_ARRAY else lerpf(1.4, 1.1, 0.3), {0: c})
	mode.touch(0, c, false)
	_check(mode.phase == 3 and mode._fry_q > 0.8, "let go at golden: well fried")
	mode._skew_x = 0.0
	var got: float = mode.touch(0, c, true)
	_check(got > 0.0 and mode.sticks.size() == 1 and mode.phase == 0, "skewered lined up: a stick sold, and the next begins")
	_check(mode.takings() == int(mode.tuning.get("price", 5)), "a good stick sells for the lore's 5 pearls")
	var burnt: FightMode = FightCatalog.create("fish_balls", 120.0, {"seed": 3}, 0.3)
	burnt.phase = 2
	burnt.touch(0, c, true)
	burnt.step(5.0, {0: c})
	_check(burnt.phase == 3 and burnt._fry_q < 0.5, "left in too long: burnt")
	burnt._skew_x = 30.0
	burnt.touch(0, c, true)
	_check(burnt.takings() == int(burnt.tuning.get("poor_price", 3)), "a poor stick sells cheaper")
	# The job: once a day, a timehunk, the takings paid won or lost.
	var save := {"pearls": 0, "play": {"day": 4, "energy": 6, "clock": 600.0, "bar_used": 0.0}}
	FishBallStall.begin(save)
	_check(FishBallStall.done_today(save) and int(save.play.energy) == 5, "a day at the stall takes a timehunk and counts for the day")
	_check(FishBallStall.finish(save, false, 15) == 15 and int(save.pearls) == 15 and FishBallStall.paid_today(save) == 15, "every stick sold pays, even on a day the queue gave up")
	var won := 0
	for i in 8:
		won += int(BotStress.fight({"id": "fish_ball_stall", "land": true}, 3, 5, 900 + i).caught)
	_check(won >= 6, "a cook who knows the stall keeps the queue happy (%d of 8)" % won)


## Festival Day (#765): three land games, a combined score, a record and a
## prize, once a year, on each festival's days.
func _festival_day() -> void:
	var ids := ["great_hunter", "roundies", "shake_belly", "village"]
	for id in ids:
		_check(Festival.games(id).size() == 3 and Festival.games(id).all(func(g): return not LandGames.entry(str(g)).is_empty()), "%s chains three land games" % id)
	var year := int(VrakiDate.of(1).year) + 1
	var hunt := VrakiDate.day_of(year, "Asa", 3)
	_check(Festival.on("great_hunter", hunt) and not Festival.on("great_hunter", VrakiDate.day_of(year, "Asa", 20)), "the Great Hunter competition: the first two weeks of Asa")
	var adrian := int(VrakiDate.months()[VrakiDate.month_index("Adrian")].days)
	_check(Festival.on("shake_belly", VrakiDate.day_of(year, "Adrian", adrian)) and not Festival.on("shake_belly", VrakiDate.day_of(year, "Adrian", adrian - 3)), "Shake Belly: the last three days of Adrian")
	var roundie_day := Roundies.festival_start(year)
	_check(Festival.on("roundies", roundie_day) == Roundies.festival_on(roundie_day), "the Roundie festival follows the White Roundies' own")
	var save := {"pearls": 0, "location": "Blood", "play": {"day": hunt}}
	_check(Festival.on_today(save, "Blood") == "great_hunter" and Festival.on_today(save, "Sanbi") == "", "on at its place, on its days")
	_check(Festival.can_play(save, "great_hunter"), "not played yet this year")
	_check(Festival.score(true, 1.0, 0.5) > Festival.score(true, 1.0, 0.0) and Festival.score(true, 1.0, 0.0) > Festival.score(false, 0.9, 0.0), "a win scores more with time to spare, and more than a loss")
	var first := Festival.finish(save, "great_hunter", 300)
	_check(int(first.prize) > 0 and int(save.pearls) == int(first.prize) and Festival.record(save, "great_hunter") == 300, "the score is kept as the record, and the prize paid")
	_check(not Festival.can_play(save, "great_hunter"), "once a year")
	save.play.day = VrakiDate.day_of(year + 1, "Asa", 3)
	_check(Festival.can_play(save, "great_hunter"), "and again the next year")
	var before := int(save.pearls)
	var again := Festival.finish(save, "great_hunter", 360, false)
	_check(bool(again.record) and int(save.pearls) == before and Festival.record(save, "great_hunter") == 360, "a better score is a new record; the road pays it itself")
	var low := {"play": {"day": VrakiDate.day_of(year, "Asa", 3)}}
	var high := {"play": {"day": VrakiDate.day_of(year + 4, "Asa", 3)}}
	_check(Festival.difficulty(high) > Festival.difficulty(low), "the games get harder every year")
	var events: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/road_events.json")).events
	var village: Dictionary = events.filter(func(e): return str(e.id) == "village_festival")[0]
	_check((village.choices as Array).any(func(c): return str(c.get("festival", "")) == "village"), "the road's village festival has its games")


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: " + what)
