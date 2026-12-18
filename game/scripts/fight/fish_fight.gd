class_name FishFight
extends RefCounted
## One fish's fight: a row of sections, each played with one fight-box mode.
##
## Each section has its own meter segment. The first starts at the rules'
## `start` fill; filling a segment moves on to the next section (a new mode);
## filling the last catches the fish. If the current segment empties, the
## fish gets away.
##
## Decided by Deovandski (2026-11-22):
## - Difficulty follows the fish's `curve` as a segment fills: "climb" rises
##   through the section's range (the fish fights harder as it tires);
##   "bell" peaks halfway and eases back.
## - A strong section carries over: the next segment starts with a head
##   start of up to `carry_max`, scaled by the accuracy of the section just
##   finished (above `carry_threshold`). Good play is rewarded right away,
##   and catch streaks are easier to keep while chasing harder fish.
##
## Deovandski (2026-12-04, issue #218): each section (one minigame) has a
## time limit, `time_limit` seconds of play (30). tick() counts it down and
## returns ESCAPED when it runs out: the fish gets away.

enum Result { NONE, SECTION_DONE, CAUGHT, ESCAPED }

const START := 0.25

var fish: Dictionary
var section := 0
var fills: Array[float] = []
## Head start the current section got from the one before (0 for the first).
var last_carry := 0.0
var start := START
## Added to every section's difficulty (night fishing, issue #59).
var difficulty_bonus := 0.0
## Taken off the first section's difficulty (a good read of the water, #740).
var first_ease := 0.0
var carry_max := 0.25
var carry_threshold := 0.5
## Seconds to win a section (0 = no limit), and what's left of the current one.
var time_limit := 30.0
var time_left := 30.0
var _side := 120.0
var _overrides := {}
var _good := 0.0
var _judged := 0.0
var _fight_good := 0.0
var _fight_judged := 0.0


## `overrides` go to every mode (tests use it to fix the random seed).
func _init(p_fish: Dictionary, side: float, overrides := {}) -> void:
	fish = p_fish
	_side = side
	_overrides = overrides
	var rules := FishCatalog.rules()
	start = float(rules.get("start", START))
	carry_max = float(rules.get("carry_max", 0.25))
	carry_threshold = float(rules.get("carry_threshold", 0.5))
	time_limit = float(rules.get("time_limit", 30.0))
	restart()


func restart() -> void:
	section = 0
	last_carry = 0.0
	_fight_good = 0.0
	_fight_judged = 0.0
	fills.clear()
	for i in section_count():
		fills.append(start if i == 0 else 0.0)
	time_left = time_limit
	_begin_section()


func section_count() -> int:
	return maxi(fish.get("sections", []).size(), 1)


func section_mode_id() -> String:
	return str(fish.sections[section].mode)


func curve() -> String:
	return str(fish.get("curve", "climb"))


## The current section's difficulty range, as [from, to] on the 0..1 scale.
func section_range() -> Vector2:
	var r: Array = fish.sections[section].get("difficulty", [0.5, 0.5])
	return Vector2(float(r[0]), float(r[1]))


## How far through the current section the player is, 0..1.
func section_progress() -> float:
	return clampf((fills[section] - start) / (1.0 - start), 0.0, 1.0)


## Difficulty right now, from the section's range and the fish's curve.
func difficulty() -> float:
	var r := section_range()
	var u := section_progress()
	var weight := sin(PI * u) if curve() == "bell" else u
	return clampf(lerpf(r.x, r.y, weight) + difficulty_bonus - (first_ease if section == 0 else 0.0), 0.0, 1.0)


## The current section's fish skill (fish_skills.json), "" for none (#741).
func section_skill() -> String:
	if fish.get("sections", []).is_empty():
		return ""
	return str(fish.sections[section].get("skill", ""))


## Builds the mode for the current section at its current difficulty.
func make_mode(side := -1.0) -> FightMode:
	if side > 0.0:
		_side = side
	var made := FightCatalog.create(section_mode_id(), _side, _overrides, difficulty())
	if made != null and not fish.is_empty():
		made.fish_art = FishCatalog.art(str(fish.get("id", "")), 16)   # River Run swims the fish itself (#576)
		made.fish_skill = FishSkill.make(section_skill())   # its lore skill on this section (#741)
	return made


## Judgement totals from the mode, for the carry-over.
func add_judgement(totals: Vector2) -> void:
	_good += totals.x
	_judged += totals.y
	_fight_good += totals.x
	_fight_judged += totals.y


## Accuracy over the whole fight so far, 0..1 (feeds the catch's quality).
func fight_accuracy() -> float:
	return _fight_good / _fight_judged if _fight_judged > 0.0 else 0.0


## Accuracy of the current section so far, 0..1.
func section_accuracy() -> float:
	return _good / _judged if _judged > 0.0 else 0.0


## Head start a section played at `accuracy` earns for the next one.
func carry_for(accuracy: float) -> float:
	if carry_threshold >= 1.0:
		return 0.0
	return carry_max * clampf((accuracy - carry_threshold) / (1.0 - carry_threshold), 0.0, 1.0)


## Applies a meter change to the current section.
func add(amount: float) -> Result:
	fills[section] += amount
	if fills[section] >= 1.0:
		fills[section] = 1.0
		if section >= section_count() - 1:
			return Result.CAUGHT
		last_carry = carry_for(section_accuracy())
		section += 1
		fills[section] = minf(start + last_carry, 0.95)
		_begin_section()
		return Result.SECTION_DONE
	if fills[section] <= 0.0:
		fills[section] = 0.0
		return Result.ESCAPED
	return Result.NONE


func _begin_section() -> void:
	_good = 0.0
	_judged = 0.0
	time_left = time_limit


## One frame of play (real seconds): ESCAPED when the section's time runs out.
func tick(delta: float) -> Result:
	if time_limit <= 0.0:
		return Result.NONE
	time_left = maxf(time_left - delta, 0.0)
	return Result.ESCAPED if time_left <= 0.0 else Result.NONE


## Whether the section is lost to the clock (rather than an empty meter).
func timed_out() -> bool:
	return time_limit > 0.0 and time_left <= 0.0


## "Slide Guide 1-3, Reel Spin 2-4" (levels on the 0..10 scale).
func sections_summary() -> String:
	var parts: Array[String] = []
	for s in fish.get("sections", []):
		var mode := FightCatalog.entry(str(s.mode))
		var r: Array = s.get("difficulty", [0.5, 0.5])
		parts.append("%s %d-%d" % [tr(mode.get("name", s.mode)), roundi(float(r[0]) * 10.0), roundi(float(r[1]) * 10.0)])
	return ", ".join(parts)
