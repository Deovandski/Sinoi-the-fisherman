extends Control
## A fishing trip (issue #59; docs/white-paper/10-main-loop.md). Sinoi fishes
## the spot picked on the Play map, by day or night. Each fish that bites
## uses one energy bar (the bars stand behind him, on the left), caught or
## lost. A catch can be kept, and packed into the backpack, or thrown back.
## When the bars are gone the trip is over: the market at the place (issue
## #60), then Sinoi sleeps (energy back, a new day).
##
## The rules live in scripts/map/trip.gd; this screen only plays them.

const STAGE_TOP := 18.0
## Where the scene starts: STAGE_TOP, or lower when the top bar wraps.
var _stage_top := STAGE_TOP
var _below_top: Array[Control] = []   # what sits on the scene's top edge

var _save: Dictionary
var _trip: Dictionary
var _night := false
var _fight: FishFight
## A fish too heavy for the rod just snapped the line (issue #45).
var _snapped := false
var _snapped_last := false
var _bag: Backpack
var _streak := 0
var _caught := 0
var _over := false
var _catch := {}        # the fish in the catch dialog
var _rng := RandomNumberGenerator.new()

var _sky: WeatherOverlay
var _scene: FishingScene
var _stage: FightStage
var _dialog: CatchDialog
var _pack: PackOverlay
var _title: Label
var _bag_button: Button


func _ready() -> void:
	theme = UiTheme.build()
	_rng.randomize()
	_save = SaveManager.data
	_trip = _save.play.get("trip", {})
	if _trip.is_empty():
		_leave.call_deferred()
		return
	_night = bool(_trip.get("night", false))
	_bag = Bags.backpack(_save.play)

	_scene = FishingScene.new()
	_scene.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scene.scene_top = STAGE_TOP
	_scene.switchable = false
	# An inn can wake him with more than full (issue #126).
	_scene.energy_max = maxi(Skills.max_energy(_save), int(_save.play.get("energy", 0)))
	_scene.wait_moment = Steen.moment(_save)
	add_child(_scene)
	# The weather over the water (issue #145), stopping above the fight box.
	_sky = WeatherOverlay.new()
	_sky.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_sky)
	_stage = FightStage.new()
	_stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage.offset_top = STAGE_TOP
	_stage.changed.connect(_on_changed)
	_stage.ticked.connect(_on_ticked)
	add_child(_stage)
	_scene.stage = _stage
	_sky.kind = _weather()
	_sky.offset_top = STAGE_TOP
	_sky.bottom_from = func() -> float: return _stage.meter_top() - 2.0
	_scene.season = Seasons.now(_save)   # the backgrounds follow the seasons (issue #154)
	_stage.season = _scene.season        # and so does the fight box (issue #173)
	_scene.set_spot(str(_trip.get("spot", "")))
	_scene.title = _water_name()
	Sound.music_for("night" if _night else "day", str(_save.get("location", "")), _scene.season)
	if _night:
		# Until the night art exists (issue #48), the scene is tinted.
		_scene.modulate = FishingScene.NIGHT_TINT

	var top := HBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 2
	top.offset_right = -2
	top.offset_top = 2
	top.offset_bottom = 15
	top.add_theme_constant_override("separation", 4)
	add_child(top)
	top.add_child(UiParts.back_button(tr("< Map"), _leave))
	_title = UiParts.small_label(Color("d7e6ec"))
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_title)
	# No loan sharks' danger here: their screen and card live on the world
	# map only (issue #429: "hide the loan shark screen during gameplay").
	_bag_button = UiParts.small_button("", _open_bag)
	top.add_child(_bag_button)
	Explain.attach(_bag_button, func() -> Dictionary: return Explainers.backpack())

	_add_sense_badges()
	_add_chips()
	# A title that wraps to a second line (a long place and weather in a
	# long language, issue #346) moves the scene down under it.
	top.resized.connect(func(): _fit_top(top))
	_dialog = CatchDialog.new()
	add_child(_dialog)
	_dialog.chosen.connect(_on_dialog)
	_pack = PackOverlay.new()
	add_child(_pack)
	_pack.changed.connect(_store_bag)
	_pack.closed.connect(_after_pack)
	# A panel over the screen (a fish chip's pop-up, a hold's explainer)
	# pauses the fight while it's open, so a fish can't get away behind it
	# (issue #309).
	child_entered_tree.connect(_on_child_entered)
	_refresh()
	_next_fish.call_deferred()


var _panels_open := 0
var _held_before := false


func _on_child_entered(node: Node) -> void:
	if not node is OverlayPanel or _stage == null:
		return
	if _panels_open == 0:
		_held_before = _stage.held
		_stage.held = true
	_panels_open += 1
	node.tree_exiting.connect(func():
		_panels_open -= 1
		if _panels_open == 0 and is_instance_valid(_stage):
			_stage.held = _held_before, CONNECT_ONE_SHOT)


## Today's weather and the season, and what they do to the fish, as chips
## at the top left of the scene (issue #284); hold one for the sentence, tap
## a fish for its pop-up (issue #290).
func _add_chips() -> void:
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_TOP_LEFT)
	box.offset_left = 3
	box.offset_top = STAGE_TOP + 3
	_below_top.append(box)
	box.custom_minimum_size = Vector2(84, 0)
	box.add_theme_constant_override("separation", 1)
	var kind := _weather()
	var w := Weather.changes(kind)
	if not (w.more.is_empty() and w.fewer.is_empty() and w.none.is_empty() and int(w.fight) == 0):
		box.add_child(FishChips.new(Weather.icon(kind), w, _save, tr("%s today") % Weather.label(kind), Weather.describe(kind)))
	var season := Seasons.now(_save)
	var sc := Seasons.changes(season)
	if not (sc.more.is_empty() and sc.fewer.is_empty() and sc.none.is_empty()):
		box.add_child(FishChips.new(Seasons.icon(season), sc, _save, Seasons.label(season), Seasons.describe(season)))
	# Days without Steen make every fight harder (issue #435).
	if Steen.difficulty(_save) > 0.0:
		box.add_child(FishChips.new(HudIcons.icon("steen"), {"fight": 1}, _save, Steen.stage_name(_save), Steen.stage_about(_save)))
	# A tap opens the fish's pop-up (issue #290), with no Journal button:
	# leaving would end the trip.
	for chips in box.get_children():
		chips.journal = false
	if box.get_child_count() > 0:
		add_child(box)
	else:
		box.free()


## Fish sense (issue #82): what Sinoi senses can bite here, now, as badges
## at the top right of the scene, like fish badges.
func _add_sense_badges() -> void:
	var sense := Skills.sense_at(_save, str(_trip.get("place", "")), str(_trip.get("kind", "")))
	var fish: Array = sense["night" if _night else "day"]
	var school := Skills.senses_school(_save)
	if fish.is_empty() and not school:
		return
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	row.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	row.offset_left = -4.0 - fish.size() * 14.0
	row.offset_right = -3
	row.offset_top = STAGE_TOP + 3
	row.offset_bottom = STAGE_TOP + 17
	_below_top.append(row)
	row.add_theme_constant_override("separation", 2)
	row.alignment = BoxContainer.ALIGNMENT_END
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Whether today's school is mostly young or adult (issue #45), before the badges.
	if school:
		var age := UiParts.small_label(Color("ffe08a"))
		age.text = Skills.school_text(FishCatalog.school(str(_trip.get("place", "")), int(_save.play.get("day", 1)), _night))
		age.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		age.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(age)
	for f in fish:
		var badge := PanelContainer.new()
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.05, 0.1, 0.16, 0.8)
		style.border_color = Color("63c74d")
		style.set_border_width_all(1)
		badge.add_theme_stylebox_override("panel", style)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var pic := TextureRect.new()
		pic.texture = FishCatalog.art(str(f.id), 12)
		pic.custom_minimum_size = Vector2(12, 12)
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.add_child(pic)
		row.add_child(badge)
	add_child(row)


## Today's weather where the trip is.
func _weather() -> String:
	return Weather.at(int(_save.play.get("day", 1)), str(_trip.get("place", "")))


func _refresh() -> void:
	var place := tr(str(Travel.place(str(_trip.get("place", ""))).get("name", "")))
	# Out at sea, the zone he sailed to names the water (issue #432).
	var zone := Waters.name_of(str(_trip.get("water", "")))
	var water := tr(zone) if zone != "" else Travel.kind_name(str(_trip.get("kind", "")))
	_title.text = "%s · %s · %s · %s" % [place, water, tr("Night") if _night else tr("Day"), Weather.label(_weather())]
	_bag_button.text = tr("Bag %d/%d") % [_bag.used_cells(), _bag.size.x * _bag.size.y]
	_scene.energy = int(_save.play.get("energy", 0))


## The next bite, if there's energy for it.
func _next_fish() -> void:
	if int(_save.play.get("energy", 0)) <= 0:
		_trip_over()
		return
	# Today's weather picks who bites and how hard they fight (issue #145).
	var weather := _weather()
	# The gear in the backpack (issue #45): tackle draws rarer fish; right
	# after a snapped line only fish the rod can land bite.
	var fx := Gear.effects(_bag)
	var landable := func(f: Dictionary) -> bool: return Gear.can_land(fx, f)
	var fish := Trip.pick(str(_trip.get("kind", "shore")), _night, _rng, str(_trip.get("place", "")), weather, Seasons.now(_save),
		float(fx.rarity), landable if _snapped_last else Callable(), str(_trip.get("water", "")))
	var landable_only := _snapped_last
	_snapped_last = false
	# Young, adult or a legend (issues #45, #269).
	fish = Trip.age_roll(fish, _trip, int(_save.play.get("day", 1)), _night, fx, _rng, landable_only)
	if not Gear.can_land(fx, fish):
		_snap(fish)
		return
	_fight = FishFight.new(fish, _stage.pad_side())
	# A better rod makes every fight easier; a reel gives a head start.
	_fight.difficulty_bonus = (Trip.night_difficulty() if _night else 0.0) + Weather.difficulty(weather) + Steen.difficulty(_save) - float(fx.ease)
	if float(fx.head_start) > 0.0:
		_fight.start = minf(_fight.start + float(fx.head_start), 0.9)
		_fight.restart()
	# A bite: one bar gone, whatever happens next.
	Trip.spend_energy(_save)
	Sound.play("shock" if str(fish.id) == "fihi" else "bite")
	SaveManager.save_local()
	_refresh()
	var left := int(_save.play.energy)
	_stage.play(_fight.make_mode(_stage.pad_side()), {
		"title": tr("Something's biting!"),
		"body": tr(FightCatalog.entry(_fight.section_mode_id()).get("hint", "")),
		"footer": tr_n("%d energy bar left", "%d energy bars left", left) % left,
		# The first time this mini-game shows, the card holds (issue #347).
		"hold": FightStage.first_time_hold(_save, _fight.section_mode_id()),
	})
	_refresh_meter()


func _on_ticked(delta: float, judgement: Vector2) -> void:
	if _fight == null:
		return
	_fight.add_judgement(judgement)
	if _stage.mode != null:
		_stage.mode.difficulty = _fight.difficulty()
	# 30 seconds a section, or it gets away (issue #218).
	if _fight.tick(delta) == FishFight.Result.ESCAPED:
		_escaped(tr("Out of time! It got away"))
		return
	_stage.time_left = _fight.time_left


func _on_changed(amount: float) -> void:
	if _fight == null:
		return
	match _fight.add(amount):
		FishFight.Result.SECTION_DONE:
			var name: String = tr(FightCatalog.entry(_fight.section_mode_id()).get("name", ""))
			_stage.switch_to(_fight.make_mode(_stage.pad_side()), tr("Section %d/%d: %s") % [_fight.section + 1, _fight.section_count(), name])
			_stage.play_sound("tick")
		FishFight.Result.CAUGHT:
			_caught += 1
			_on_caught()
		FishFight.Result.ESCAPED:
			_escaped(tr("It got away"))
			return
	_refresh_meter()


## A fish too heavy for the rod (issue #45): the line snaps. It costs the
## bite's energy bar (Deovandski, 2026-12-04), shows what bit and the rod it
## takes, and the next bite is one the rod can land.
func _snap(fish: Dictionary) -> void:
	_snapped_last = true
	_snapped = true
	Trip.spend_energy(_save)
	SaveManager.save_local()
	_refresh()
	Sound.play("escape")
	_stage.held = true
	_scene.escaped()
	var need := Gear.weight_rank(Gear.fish_weight(fish))
	var takes := tr("It takes a heavy rod.") if need >= 2 else tr("It takes a medium or heavy rod.")
	if FishCatalog.is_legend(fish):   # issue #269: only the top rod holds a legend
		takes = tr("Only a heavy sapphire rod can hold a legend.")
	_dialog.open(FishCatalog.art(str(fish.get("item", fish.id)), 32), tr("Too heavy! The line snapped"), [
		tr("A %s bit, too heavy for your rod.") % FishCatalog.display_name(fish),
		takes,
		tr("Markets sell them."),
	], [tr("Fish on")], _stage.position + _stage.box_rect().get_center())


## The fish is gone (an empty meter, or the section's time ran out).
func _escaped(banner: String) -> void:
	_streak = 0
	_stage.show_banner(banner)
	Sound.play("escape")
	_stage.play_sound("miss")
	_scene.escaped()
	_fight = null
	_stage.time_left = -1.0
	_after_fish.call_deferred()
	_refresh_meter()



func _on_caught() -> void:
	var fish := _fight.fish
	# Tackle (issue #45): better quality, and more pearls.
	var fx := Gear.effects(_bag)
	var rewards := FishCatalog.rewards().duplicate()
	rewards["quality_bonus"] = float(fx.quality)
	rewards["pearls_bonus"] = float(fx.pearls_bonus)
	rewards["size_push"] = Waters.size_push(str(_trip.get("water", "")))   # The Deep (issue #432)
	var reward := CatchReward.roll(fish, _streak, _fight.fight_accuracy(), _rng, rewards)
	_streak += 1
	_catch = {
		"fish": str(fish.id),
		"quality": int(reward.quality),
		"size_cm": float(reward.size_cm),
		"value": Trip.catch_value(reward, _night),
		"night": _night,
		"place": str(_trip.get("place", "")),
		"caught_at": Time.get_datetime_string_from_system(true),
	}
	var young := bool(fish.get("young", false))
	if young:   # issue #45: half the fish, half the backpack room
		_catch["young"] = true
	var legend := FishCatalog.is_legend(fish)
	if legend:   # issue #269: a legend, bigger in everything
		_catch["legend"] = true
	# The journal counts it now; its pearls come when it's sold (issue #60).
	var entry := {"fish": _catch.fish, "pearls": 0, "quality": _catch.quality, "size_cm": _catch.size_cm, "streak": _streak - 1, "caught_at": _catch.caught_at,
		"day": int(_save.play.get("day", 1)), "place": _catch.place, "night": _night}
	if young:
		entry["young"] = true
	if legend:
		entry["legend"] = true
	_save.catches.append(entry)
	Journal.record(_save.journal, entry)
	# Achievements (issue #136): the catch, its kind, day or night.
	Achievements.caught(_save, fish, _night)
	# XP: one a fish, double for a Hash fish (issue #82).
	var xp := Skills.xp_for(fish, _save)
	var levels := Skills.add_xp(_save, xp)
	SaveManager.save_local()
	_stage.time_left = -1.0
	_stage.play_sound("catch")
	Sound.play("fanfare")
	Sound.play("splash")
	_stage.held = true
	_scene.locked = true
	var item := str(_catch.fish) + FishCatalog.age_suffix(_catch)   # a legend wears its crown
	_scene.caught(FishCatalog.art(item, 16), int(_catch.quality) >= 2)
	var lines: Array = ["%s, %.1f cm" % [tr(reward.quality_name), reward.size_cm]]
	if levels > 0:
		lines.append(tr("+%d XP. Level up! Level %d") % [xp, int(Skills.progress(_save).level)])
		Sound.play("coins")
	else:
		lines.append(tr("+%d XP") % xp)
	_dialog.open(FishCatalog.art(item, 32), tr("Caught %s!") % FishCatalog.display_name(fish), lines + [
		Money.text(tr("Worth about %s"), [int(_catch.value)], 8, Color("c9dbe4")),
	], [tr("Keep"), tr("Throw back")], _stage.position + _stage.box_rect().get_center())


func _on_dialog(choice: int) -> void:
	if _over:
		_sleep()
		return
	if _snapped:
		_snapped = false
		_stage.held = false
		_after_fish()
		return
	_scene.release()
	_scene.locked = false
	if choice == 0:
		Sound.play("pack")
		var item := str(_catch.fish) + FishCatalog.age_suffix(_catch)
		_bag.add_to_hand(item, 0, _catch.duplicate())
		_store_bag()
		_pack.open(_bag)
	else:
		Sound.play("throw_back")
		_stage.held = false
		_after_fish()


func _after_pack() -> void:
	_stage.held = false
	_refresh()
	_after_fish()


## After a fish (caught or not): the next bite, or the end of the trip.
func _after_fish() -> void:
	_fight = null
	if int(_save.play.get("energy", 0)) <= 0:
		_trip_over()
	else:
		_next_fish()


func _open_bag() -> void:
	if _pack.is_open() or _dialog.visible:
		return
	_stage.held = true
	_pack.open(_bag)


func _store_bag() -> void:
	_save.play.backpack = _bag.to_dict()
	SaveManager.save_local()
	_refresh()


func _trip_over() -> void:
	if _over:
		return
	_over = true
	Sound.play("energy_out")
	_stage.held = true
	_scene.locked = true
	Trip.end(_save)
	SaveManager.save_local()
	_dialog.open(null, tr("Out of energy"), [
		tr_n("%d fish caught this trip", "%d fish caught this trip", _caught) % _caught,
		tr("Backpack: %d/%d cells") % [_bag.used_cells(), _bag.size.x * _bag.size.y],
	], [tr("To the market") if _can_sell() else tr("Sleep")])


func _can_sell() -> bool:
	return not _bag.fish().is_empty() and Market.has_market(str(_save.get("location", "")))


## The market (it ends with Sleep), or straight to bed with nothing to sell.
func _sleep() -> void:
	if _can_sell():
		Market.after_trip = true
		get_tree().change_scene_to_file("res://scenes/market.tscn")
		return
	# Home or an inn (issue #126).
	SaveManager.save_local()
	InnScreen.go_to_bed(self)


## Back (BackNav, issue #108): does nothing while a fish is on the line, so a
## stray swipe can't end a fight; otherwise it's "< Map".
func go_back() -> bool:
	if _fight != null:
		return true
	_leave()
	return true


## Leaving early ends the trip: the fee is spent, the energy left stays.
func _leave() -> void:
	if not _save.is_empty() and Trip.active(_save):
		Trip.end(_save)
		SaveManager.save_local()
	get_tree().change_scene_to_file("res://scenes/play_map.tscn")


func _refresh_meter() -> void:
	if _fight == null:
		return
	_stage.meter = _fight.fills.duplicate()
	_stage.meter_current = _fight.section
	_stage.meter_start = FishFight.START if _fight.section == 0 else 0.0
	_stage.time_limit = _fight.time_limit
	_stage.time_left = _fight.time_left


## What's fished here: the place's water when it names it (Lukewarm Lake),
## else the place and the kind ("Forway shore").
func _water_name() -> String:
	var place := Travel.place(str(_trip.get("place", "")))
	var water := str(place.get("water", ""))
	if water.contains("Lake") and str(_trip.get("kind", "")) == "lake":
		return tr(water)
	return "%s, %s" % [tr(str(place.get("name", ""))), Travel.kind_name(str(_trip.get("kind", "")))]


## Moves the scene, the fight box and what sits on them down (or back up)
## to just under the top bar.
func _fit_top(top: Control) -> void:
	var want := maxf(STAGE_TOP, ceilf(top.position.y + top.size.y + 3.0))
	var shift := want - _stage_top
	if is_zero_approx(shift):
		return
	_stage_top = want
	_scene.scene_top = want
	_scene.queue_redraw()
	_stage.offset_top = want
	_sky.offset_top = want
	for c in _below_top:
		if is_instance_valid(c):
			c.offset_top += shift
			c.offset_bottom += shift
