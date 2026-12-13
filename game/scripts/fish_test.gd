extends Control
## Fish test: fight any fish in the game (data/fish.json) from a drop-down.
##
## Each fish fights in sections: the meter has one segment per section, and
## each section plays one fight-box mode whose difficulty climbs through the
## fish's range as the segment fills (scripts/fight/fish_fight.gd). There's
## no difficulty slider: difficulty is set per fish, in the data.
## A catch adds the fish and its pearls to the save, like the old Cast
## placeholder did; results per fish are kept in the save (playtest.fish).
## A strong section hands the next one a head start, and consecutive catches
## build a streak (kept across fish, so it can be carried to harder ones).
## The streak earns higher quality, bigger fish and bonus pearls
## (scripts/fight/catch_reward.gd).

const STAGE_TOP := 33.0

## A controller opens this screen's menus with View during a fight (#558).
var menus_in_fight := true
var _entries: Array = []
var _index := 0
var _fight: FishFight
var _sessions := {}       # fish id -> FightSession (totals only)
var _streak := 0          # catches in a row, across fish
var _best_streak := 0
var _records := {}        # fish id -> {"best_size_cm", "best_quality"}
var _rng := RandomNumberGenerator.new()

var _picker: OptionButton
var _season_button: Control
var _stats: Label
var _stage: FightStage
var _scene: FishingScene
var _dialog: CatchDialog
## The rod being tried (issue #45): tap it to try the next one.
var _rod: Dictionary = {}
var _rod_button: Button


func _ready() -> void:
	theme = UiTheme.build()
	_rng.randomize()
	_entries = FishCatalog.entries().duplicate()
	# The legends (issue #269) after every fish, at the middle of their scale.
	for e in FishCatalog.entries():
		if FishCatalog.can_be_legend(e):
			_entries.append(FishCatalog.entry(str(e.id) + FishCatalog.LEGEND_SUFFIX))
	_load_results()
	tree_exiting.connect(_store_results)

	# The fishing scene fills the screen behind the box (issue #43); tap it to
	# switch spot.
	_scene = FishingScene.new()
	_scene.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scene.scene_top = STAGE_TOP
	add_child(_scene)

	_stage = FightStage.new()
	_stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage.offset_top = STAGE_TOP
	_stage.changed.connect(_on_changed)
	_stage.ticked.connect(_on_ticked)
	add_child(_stage)
	_scene.stage = _stage
	# Landscape (the Steam Deck, issue #558): the box between Sinoi and the
	# rest, as on a trip.
	resized.connect(_fit)
	_fit.call_deferred()

	var names := PackedStringArray()
	for e in _entries:
		var count: int = e.get("sections", []).size()
		names.append("%s  (%s)" % [FishCatalog.display_name(e), tr_n("%d section", "%d sections", count) % count])
	_picker = UiParts.picker(names, _select)
	_picker.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_picker.offset_left = 2
	_picker.offset_right = -2
	_picker.offset_top = 2
	_picker.offset_bottom = 16
	add_child(_picker)

	_stats = UiParts.status_row(self, 19, _copy_results)
	# The season: the backgrounds and the fight box's colours (issue #173).
	var season := UiParts.season_button(Seasons.now(SaveManager.data), _set_season)
	_season_button = season
	season.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	season.offset_left = -50
	season.offset_right = -2
	season.grow_horizontal = Control.GROW_DIRECTION_BEGIN   # a longer season name grows left
	season.offset_top = 48
	season.offset_bottom = 60
	add_child(season)
	_set_season(Seasons.now(SaveManager.data))
	# The rod (issue #45): a better one makes the fight easier; a fish too
	# heavy for it would snap the line on a trip.
	_rod = Gear.starter()
	_rod_button = UiParts.small_button(tr(str(_rod.get("name", ""))), _next_rod)
	_rod_button.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_rod_button.offset_left = 2
	_rod_button.offset_right = 80
	_rod_button.offset_top = 48
	_rod_button.offset_bottom = 60
	add_child(_rod_button)
	_dialog = CatchDialog.new()
	add_child(_dialog)
	_dialog.chosen.connect(_on_dialog_closed)
	_select.call_deferred(0)


## The scene and the box (#552), starting under this screen's rows in
## landscape, so they never cover the meter or the box's header (#686).
func _fit() -> void:
	if _stage == null:
		return
	var top := FightLayout.top_under(self, [_picker, _rod_button, _season_button], STAGE_TOP)
	_stage.offset_top = top
	_scene.scene_top = top
	FightLayout.fit(self, _stage, _scene, top)


func _select(index: int) -> void:
	_store_results()
	_index = index
	_picker.select(index)
	_scene.set_spot(SpotCatalog.for_region(str(_entries[index].get("region", ""))))
	var e: Dictionary = _entries[index]
	if not _sessions.has(_key(e)):
		_sessions[_key(e)] = FightSession.new()
	_fight = FishFight.new(e, _stage.pad_side())
	_fight.difficulty_bonus = -float(_rod.get("ease", 0.0))
	var count := _fight.section_count()
	var body := "%s\n\n%s" % [tr(e.get("description", "")), _fight.sections_summary()]
	if not Gear.can_land({"weight": Gear.weight_rank(str(_rod.get("weight", "light"))), "legend": bool(_rod.get("legend", false))}, e):
		body += "\n\n" + tr("Too heavy for this rod: on a trip the line would snap.")
	_stage.play(_fight.make_mode(_stage.pad_side()), {
		"title": FishCatalog.display_name(e),
		"body": body,
		"footer": "%s - %s" % [tr_n("%d section", "%d sections", count) % count, _curve_name(str(e.get("curve", "climb")))],
	})
	_refresh_meter()


func _session() -> FightSession:
	return _sessions[_key(_entries[_index])]


## A fish's key for its results: its id, or a legend's "<id>_legend".
func _key(e: Dictionary) -> String:
	return str(e.get("item", e.id))


func _on_ticked(delta: float, judgement: Vector2) -> void:
	_session().tick(delta)
	_session().add_judgement(judgement)
	_fight.add_judgement(judgement)
	# Difficulty follows the fish's curve as the segment fills.
	if _stage.mode != null:
		_stage.mode.difficulty = _fight.difficulty()
	# 30 seconds a section, or it gets away (issue #218).
	if _fight.tick(delta) == FishFight.Result.ESCAPED:
		_lost(tr("Out of time! %s got away%s"))
		return
	_stage.time_left = _fight.time_left


func _on_changed(amount: float) -> void:
	match _fight.add(amount):
		FishFight.Result.SECTION_DONE:
			# The box pulses while the next mode is named, then play goes on.
			var name: String = tr(FightCatalog.entry(_fight.section_mode_id()).get("name", ""))
			var title := tr("Section %d/%d: %s") % [_fight.section + 1, _fight.section_count(), name]
			if _fight.last_carry > 0.005:
				title += tr("\nStrong finish! Head start +%d%%") % roundi(_fight.last_carry * 100.0)
			_stage.switch_to(_fight.make_mode(_stage.pad_side()), title)
			_stage.play_sound("tick")
		FishFight.Result.CAUGHT:
			_session().record_catch()
			var reward := _award()
			_streak += 1
			_best_streak = maxi(_best_streak, _streak)
			var bonus := " (+%d%%)" % roundi(reward.bonus * 100.0) if reward.bonus > 0.0 else ""
			_stage.time_left = -1.0
			_stage.play_sound("catch")
			# Sinoi holds the fish up and the catch dialog opens; the next fight
			# starts when it closes (OK here; Keep / Throw back in the game).
			var id := _key(_fight.fish)   # a legend wears its crown
			_stage.held = true
			_scene.locked = true
			_scene.caught(FishCatalog.art(id, 16))
			_dialog.open(FishCatalog.art(id, 32), tr("Caught %s!") % FishCatalog.display_name(_fight.fish), [
				"%s, %.1f cm" % [tr(reward.quality_name), reward.size_cm],
				Money.text(tr("+%s") + bonus, [int(reward.pearls)], 8, Color("c9dbe4")),
				tr("Streak %d (best %d)") % [_streak, _best_streak],
			], [tr("OK")], _box_centre())
		FishFight.Result.ESCAPED:
			_lost(tr("%s got away%s"))
			return
	_refresh_meter()


## The fish is gone (an empty meter, or the section's time ran out).
## `banner` takes the fish's name and the lost streak.
func _lost(banner: String) -> void:
	_session().record_escape()
	var lost := tr("\nStreak of %d lost") % _streak if _streak > 1 else ""
	_streak = 0
	_stage.show_banner(banner % [FishCatalog.display_name(_fight.fish), lost])
	_stage.play_sound("miss")
	_scene.escaped()
	_restart()
	_refresh_meter()


func _on_dialog_closed(_choice: int) -> void:
	_stage.held = false
	_scene.locked = false
	_scene.release()
	_restart()


func _box_centre() -> Vector2:
	return _stage.position + _stage.box_rect().get_center()


func _restart() -> void:
	_fight.restart()
	_stage.play(_fight.make_mode(_stage.pad_side()))
	_store_results()


## Rolls the catch's quality, size and pearls (the streak so far raises all
## three) and adds it to the save, as the old Cast button did.
func _award() -> Dictionary:
	var fish := _fight.fish
	var reward := CatchReward.roll(fish, _streak, _fight.fight_accuracy(), _rng)
	SaveManager.data.pearls = int(SaveManager.data.pearls) + int(reward.pearls)
	var entry := {
		"fish": fish.id,
		"pearls": reward.pearls,
		"quality": reward.quality,
		"size_cm": reward.size_cm,
		"streak": _streak,
		"caught_at": Time.get_datetime_string_from_system(true),
	}
	if FishCatalog.is_legend(fish):
		entry["legend"] = true
	CatchLog.add(SaveManager.data, entry)
	Journal.record(SaveManager.data.journal, entry)
	var record: Dictionary = _records.get(_key(fish), {"best_size_cm": 0.0, "best_quality": 0})
	record.best_size_cm = maxf(float(record.best_size_cm), float(reward.size_cm))
	record.best_quality = maxi(int(record.best_quality), int(reward.quality))
	_records[_key(fish)] = record
	return reward


func _refresh_meter() -> void:
	_stage.meter = _fight.fills.duplicate()
	_stage.meter_current = _fight.section
	_stage.meter_start = FishFight.START if _fight.section == 0 else 0.0
	_stage.time_limit = _fight.time_limit
	_stage.time_left = _fight.time_left


func _process(_delta: float) -> void:
	if _fight == null:
		return
	var s := _session()
	var line := tr("Won %d Lost %d Streak %d Lv %.1f") % [s.catches, s.escapes, _streak, _fight.difficulty() * 10.0]
	_stats.text = line


# --- Results ------------------------------------------------------------------------

## Results per fish live in the save (playtest.fish); "Reset save" on the
## title screen clears them.
func _load_results() -> void:
	var streak: Variant = SaveManager.data.get("playtest", {}).get("streak", {})
	if typeof(streak) == TYPE_DICTIONARY:
		_streak = maxi(int(streak.get("current", 0)), 0)
		_best_streak = maxi(int(streak.get("best", 0)), _streak)
	var saved := Playtest.results("fish")
	for id in saved:
		if typeof(saved[id]) == TYPE_DICTIONARY:
			_sessions[id] = FightSession.from_dict(saved[id])
			_records[id] = {"best_size_cm": float(saved[id].get("best_size_cm", 0.0)), "best_quality": int(saved[id].get("best_quality", 0))}


func _store_results() -> void:
	if not SaveManager.data.has("playtest"):
		return
	var out := {}
	for id in _sessions:
		if _sessions[id].played():
			out[id] = _sessions[id].to_dict()
			out[id].merge(_records.get(id, {"best_size_cm": 0.0, "best_quality": 0}), true)
	SaveManager.data.playtest["streak"] = {"current": _streak, "best": _best_streak}
	Playtest.store("fish", out)


func _copy_results() -> void:
	_store_results()
	var lines: Array[String] = [ResultsText.header("fish test", _stage.sensor_available()),
		"streak: %d now, best %d" % [_streak, _best_streak],
		"fish | sections | caught | lost | avg catch s | accuracy % | best"]
	var names: Array = FishCatalog.rewards().get("quality_names", ["Normal"])
	var saved := Playtest.results("fish")
	for e in _entries:
		var key := _key(e)
		if typeof(saved.get(key)) != TYPE_DICTIONARY:
			continue
		var s := FightSession.from_dict(saved[key])
		if not s.played():
			continue
		var best := "-"
		if float(saved[key].get("best_size_cm", 0.0)) > 0.0:
			best = "%s, %.1f cm" % [names[clampi(int(saved[key].get("best_quality", 0)), 0, names.size() - 1)], float(saved[key].best_size_cm)]
		lines.append("%s | %s (%s) | %s | %s" % [str(e.name) + (" (legend)" if FishCatalog.is_legend(e) else ""), FishFight.new(e, 120.0).sections_summary(), e.get("curve", "climb"), ResultsText.totals(s), best])
	if lines.size() == 3:
		lines.append("(no fish fought yet)")
	ResultsText.copy(lines)
	_stage.show_banner(tr("Results copied"))


func _set_season(season: String) -> void:
	_scene.season = season
	_stage.season = season
	_scene.set_spot(_scene.spot_id)


## A fight's difficulty curve, in the player's language (issue #28).
func _curve_name(curve: String) -> String:
	match curve:
		"bell":
			return tr("bell (up, then down)")
		_:
			return tr("rising")


## The next rod to try, round and round (issue #45).
func _next_rod() -> void:
	var list := Gear.rods()
	var i := list.find(_rod)
	_rod = list[(i + 1) % list.size()]
	_rod_button.text = tr(str(_rod.get("name", "")))
	_select(_index)
