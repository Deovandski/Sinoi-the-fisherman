extends SceneTree
## Fish skills over the games (issue #741): every skill named in fish.json
## exists, none sits on Shake Rub and only Sabala's on Slide Guide (with
## Deovandski's OK), the fish carry their lore skills, a mode made for the
## section gets its skill, a skill waits for its difficulty, Heat Bloom drains
## only with a finger in the boil, Stillwater and Flash School come in bursts,
## Tremor shakes and stays off with Generous timing or Reduce flashing and
## motion. The Fihi's Shock warns, then costs a finger left on the box; the
## Ptaina's Stun freezes the game, and Generous timing turns it off.

var _failures := 0


func _init() -> void:
	_test_data()
	_test_fish_have_their_skills()
	_test_mode_gets_skill()
	_test_waits_for_difficulty()
	_test_heat_bloom_drains_in_the_boil()
	_test_bursts()
	_test_tremor_and_settings()
	_test_shock()
	_test_stun()
	if _failures == 0:
		print("FISH SKILLS OK")
	quit(1 if _failures > 0 else 0)


func _test_data() -> void:
	for id in ["stillwater", "flash_school", "heat_bloom", "tremor", "shock", "stun"]:
		_check(FishSkill.exists(id), "%s is in fish_skills.json" % id)
	_check(FishSkill.make("") == null and FishSkill.make("rusiara_song") == null, "no skill, or an unknown one, makes nothing")
	for f in FishCatalog.entries():
		for s in f.get("sections", []):
			var skill := str(s.get("skill", ""))
			if skill == "":
				continue
			_check(FishSkill.exists(skill), "%s's %s skill exists" % [f.id, skill])
			_check(str(s.mode) != "shake_rub", "no skill on Shake Rub (%s)" % f.id)
			_check(str(s.mode) != "slide_guide" or f.id == "sabala", "only Sabala's skill sits on Slide Guide, with Deovandski's OK (%s)" % f.id)


func _skill_of(fish_id: String) -> String:
	for s in FishCatalog.entry(fish_id).get("sections", []):
		if str(s.get("skill", "")) != "":
			return str(s.skill)
	return ""


func _test_fish_have_their_skills() -> void:
	var want := {"luchuka": "stillwater", "hash_luchuka": "stillwater", "sabala": "flash_school", "salauo": "heat_bloom", "hash_salauo": "heat_bloom", "bagnazu": "tremor", "hash_bagnazu": "tremor", "fihi": "shock", "hash_fihi": "shock", "ptaina": "stun"}
	for fish_id in want:
		_check(_skill_of(fish_id) == want[fish_id], "%s has %s (Fauna.md)" % [fish_id, want[fish_id]])


func _test_mode_gets_skill() -> void:
	var fight := FishFight.new(FishCatalog.entry("luchuka"), 120.0, {"seed": 1})
	var mode := fight.make_mode()
	_check(mode.fish_skill != null and mode.fish_skill.id == "stillwater", "the section's mode carries the fish's skill")
	fight.add(0.8)
	_check(fight.make_mode().fish_skill == null, "a section with no skill carries none")


func _test_waits_for_difficulty() -> void:
	var s := FishSkill.make("stillwater")
	var from := float(s.rules.from)
	_check(not s.active(from - 0.05) and s.active(from), "a skill starts only from its difficulty")
	for i in 600:
		s.step(1.0 / 60.0, from - 0.05, {}, 120.0)
	_check(s.burst <= 0.0, "below it, no bursts")


func _test_heat_bloom_drains_in_the_boil() -> void:
	var s := FishSkill.make("heat_bloom")
	var inside := 0.0
	var outside := 0.0
	for i in 60:
		inside += s.step(1.0 / 60.0, 0.9, {0: s.zone * 120.0}, 120.0)
	for i in 60:
		var far := Vector2(1.0, 1.0) - s.zone
		outside += s.step(1.0 / 60.0, 0.9, {0: (s.zone + far.normalized() * 0.6) * 120.0}, 120.0)
	_check(inside < 0.0, "a finger in the boil drains the meter (%.3f)" % inside)
	_check(outside == 0.0, "out of it, nothing")


func _test_bursts() -> void:
	for id in ["stillwater", "flash_school"]:
		var s := FishSkill.make(id)
		var bursts := 0
		var was := false
		for i in 60 * 30:
			s.step(1.0 / 60.0, 1.0, {}, 120.0)
			if s.burst > 0.0 and not was:
				bursts += 1
			was = s.burst > 0.0
		_check(bursts >= 3, "%s comes in bursts (%d in 30 s)" % [id, bursts])


func _test_tremor_and_settings() -> void:
	var s := FishSkill.make("tremor")
	var moved := false
	for i in 60 * 12:
		s.step(1.0 / 60.0, 1.0, {}, 120.0)
		if s.offset() != Vector2.ZERO:
			moved = true
	_check(moved, "Tremor shakes the box")
	AccessSettings.generous = true
	_check(not s.active(1.0), "Generous timing turns Tremor off")
	AccessSettings.generous = false
	AccessSettings.calm = true
	_check(not s.active(1.0), "and so does Reduce flashing and motion")
	AccessSettings.calm = false
	_check(FishSkill.make("stillwater").active(1.0), "the other skills stay on")


## A shock warns first; a finger on the box when it lands takes it, once.
func _test_shock() -> void:
	var one := func(on_warn: bool, on_shock: bool) -> float:
		var s := FishSkill.make("shock")
		while s.burst <= 0.0:
			s.step(1.0 / 60.0, 1.0, {}, 120.0)
		var lost := 0.0
		while s.burst > 0.0:
			var down := on_shock if s.shocks() else on_warn
			lost += s.step(1.0 / 60.0, 1.0, {0: Vector2(60, 60)} if down and s.burst > 1.0 / 30.0 else {}, 120.0)
		return lost
	var hit := -float(FishSkill.data().skills.shock.hit)
	_check(is_equal_approx(one.call(true, true), hit), "a finger left on the box takes the shock, once")
	_check(one.call(false, false) == 0.0, "a lifted one doesn't")
	var s := FishSkill.make("shock")
	while s.burst <= 0.0:
		s.step(1.0 / 60.0, 1.0, {}, 120.0)
	var warned := 0.0
	while not s.shocks():
		warned += 1.0 / 60.0
		s.step(1.0 / 60.0, 1.0, {0: Vector2(60, 60)}, 120.0)
	_check(absf(warned - float(s.rules.warn)) < 0.05, "it warns for %.1f s first (%.2f)" % [float(s.rules.warn), warned])


## A stun freezes the game while it lasts, and only then.
func _test_stun() -> void:
	var s := FishSkill.make("stun")
	_check(not s.freezes(), "no freeze before the hum")
	var frozen := 0
	for i in 60 * 30:
		s.step(1.0 / 60.0, 1.0, {}, 120.0)
		frozen += 1 if s.freezes() else 0
	_check(frozen >= 60 and frozen < 60 * 8, "it freezes the game now and then (%d frames in 30 s)" % frozen)
	AccessSettings.generous = true
	_check(not s.active(1.0), "Generous timing turns Stun off")
	AccessSettings.generous = false


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		printerr("FAIL: " + what)
