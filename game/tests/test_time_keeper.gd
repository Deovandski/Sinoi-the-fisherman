extends SceneTree
## The Time Keeper (issue #467): the lore's sixteen half timehunks, the dial
## maths ported from HusbandOutWorld's time-keeper.js, the game's clock and
## its energy, sunset and sunrise, a new day he's awake for, and waiting;
## and the watch is the series' picture (issue #491).
## Run: godot --headless --path game -s res://tests/test_time_keeper.gd

const SaveManagerScript := preload("res://scripts/autoload/save_manager.gd")

var _failures := 0


func _init() -> void:
	_test_data()
	_test_dial()
	_test_energy()
	_test_sun()
	_test_tint()
	_test_lore_night()
	_test_waits()
	_test_picture()
	if _failures == 0:
		print("All Time Keeper tests passed.")
	quit(_failures)


## The lore's half timehunks, ported once (time_keeper.json).
func _test_data() -> void:
	var names := TimeKeeper.hunks().map(func(h): return str(h.name))
	_check(names.size() == 16 and names[0] == "Sunnalow" and names[8] == "Monnalow" and names[15] == "Monnuhigh", "sixteen half timehunks, Sunnalow to Monnuhigh")
	var parts := TimeKeeper.hunks().map(func(h): return str(h.part))
	_check(parts.count("Daytime") == 8 and parts.count("Nighttime") == 8, "eight by day, eight by night")
	_check(TimeKeeper.start() == 360.0 and TimeKeeper.sunset() == 1080.0, "sunrise at 6am (Sunnalow), sunset at 6pm (Monnalow)")
	_check(TimeKeeper.colors(0)[0] is Color and str(TimeKeeper.hunks()[0].compare) == "~6am - ~7:30am", "each has its colours and what it compares to")


## time-keeper.js now(), point() and wedge(), ported.
func _test_dial() -> void:
	_check(TimeKeeper.name_at(360.0) == "Sunnalow" and TimeKeeper.name_at(449.0) == "Sunnalow" and TimeKeeper.name_at(450.0) == "Sunnahigh", "a half timehunk is an hour and a half")
	_check(TimeKeeper.name_at(630.0) == "Sunnihigh" and TimeKeeper.name_at(0.0) == "Monnolow" and TimeKeeper.name_at(359.0) == "Monnuhigh", "the names go round the day, past midnight")
	_check(not TimeKeeper.is_night_at(1079.0) and TimeKeeper.is_night_at(1080.0) and TimeKeeper.is_night_at(300.0), "night is the Nighttime half")
	var c := Vector2(10, 10)
	_check(TimeKeeper.point(c, 180.0, 5.0).is_equal_approx(Vector2(10, 15)), "sunrise is at 6 o'clock, at the bottom of the dial")
	_check(TimeKeeper.point(c, 270.0, 5.0).is_equal_approx(Vector2(5, 10)), "and the day runs clockwise, up the left")
	_check(TimeKeeper.wedge(0) == Vector2(180.0, 202.5) and TimeKeeper.wedge(15) == Vector2(517.5, 540.0), "each wedge is 22.5 degrees")
	_check(is_equal_approx(TimeKeeper.angle_at(1080.0), 360.0), "sunset is at 12 o'clock")


## A timehunk of fishing is one energy bar (Deovandski: 40 seconds).
func _test_energy() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	var each := TimeKeeper.timehunk_seconds()
	_check(each == 40.0 and is_equal_approx(TimeKeeper.minutes_per_second(), 4.5), "40 seconds to a timehunk: three of the world's hours")
	var full := int(save.play.energy)
	var r := TimeKeeper.play(save, each - 1.0)
	_check(int(r.bars) == 0 and int(save.play.energy) == full and TimeKeeper.bar_left(save) < 0.1, "the bar in use empties as he fishes")
	r = TimeKeeper.play(save, 1.0)
	_check(int(r.bars) == 1 and int(save.play.energy) == full - 1 and is_equal_approx(TimeKeeper.bar_left(save), 1.0), "a timehunk of fishing takes one bar")
	_check(is_equal_approx(TimeKeeper.minute(save), TimeKeeper.start() + 180.0), "and moves the clock a timehunk (two half timehunks)")
	save.play.energy = 1
	r = TimeKeeper.play(save, each * 3.0)
	_check(int(save.play.energy) == 0 and int(r.bars) == 1, "the bars stop at 0")
	_check(TimeKeeper.play(save, 0.0).bars == 0, "no time, no energy")


## Sunset and sunrise as he fishes; a sunrise he's awake for is a new day.
func _test_sun() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	save.play.clock = 1070.0
	save.play.energy = 8
	var r := TimeKeeper.play(save, 4.0)
	_check(str(r.turned) == TimeKeeper.SUNSET and TimeKeeper.is_night(save) and TimeKeeper.now_name(save) == "Monnalow", "fishing past Monnalow is sunset")
	_check(int(save.play.day) == 1, "sunset isn't a new day")
	save.play.clock = 350.0
	r = TimeKeeper.play(save, 4.0)
	_check(str(r.turned) == TimeKeeper.SUNRISE and not TimeKeeper.is_night(save) and int(save.play.day) == 2, "fishing through Sunnalow is sunrise and a new day (Deovandski: keep fishing into the next day)")
	_check(int(save.play.energy) == 8, "a sunrise he's awake for gives no energy back")
	save.play.clock = 1000.0
	r = TimeKeeper.advance(save, 1440.0)
	_check(str(r.turned) == TimeKeeper.SUNRISE and int(save.play.day) == 3, "a whole day goes through one sunset and one sunrise; it reports the later one")
	# Sleeping wakes him at sunrise.
	save.play.clock = 1300.0
	Trip.sleep(save)
	_check(TimeKeeper.minute(save) == TimeKeeper.start() and is_equal_approx(TimeKeeper.bar_left(save), 1.0), "sleeping wakes him at sunrise with a fresh bar")
	# A trip set out at night is a night trip.
	save.pearls = 50
	save.play.clock = 1200.0
	Trip.start(save, "Sanbi", {"kind": "shore", "spot": "sanbi_docks"})
	_check(bool(save.play.trip.night), "a trip set out after sunset is a night trip")
	Trip.end(save)


## Waiting is free; resting until dusk is paid and brings the energy back.
## The light turns over the timehunk before sunset and sunrise (#834): day
## until it starts, the sunset's orange halfway, full night at the switch.
func _test_tint() -> void:
	var half := TimeKeeper.half_minutes()
	var dusk := TimeKeeper.sunset()
	var dawn := TimeKeeper.start()
	_check(FishingScene.tint_at(dusk - 2.0 * half - 1.0) == Color.WHITE, "a timehunk before sunset it's still day")
	_check(FishingScene.tint_at(dusk - half).is_equal_approx(FishingScene.SUNSET_TINT), "halfway, the sunset's orange")
	var mid := FishingScene.tint_at(dusk - 1.5 * half)
	_check(mid != Color.WHITE and mid != FishingScene.SUNSET_TINT, "it turns slowly, not all at once")
	_check(FishingScene.tint_at(dusk).is_equal_approx(FishingScene.NIGHT_TINT), "full night as the watch turns to Nighttime")
	_check(FishingScene.tint_at(dusk + half) == FishingScene.NIGHT_TINT, "and night after")
	_check(FishingScene.tint_at(dawn - 2.0 * half - 1.0) == FishingScene.NIGHT_TINT, "a timehunk before sunrise it's still night")
	_check(FishingScene.tint_at(dawn - half).is_equal_approx(FishingScene.SUNRISE_TINT), "halfway, the sunrise's pink")
	_check(FishingScene.tint_at(dawn).is_equal_approx(Color.WHITE), "full day as it turns to Daytime")


## The lore's night and cloudy nights (#838): moonlit green, darker under
## clouds, a cloudy day unchanged; clear skies without clouds; Endlessfog's fog.
func _test_lore_night() -> void:
	var night := FishingScene.tint_at(TimeKeeper.sunset() + TimeKeeper.half_minutes())
	_check(night.g > night.r and night.g > night.b, "the night is the moon's green (%s)" % str(night))
	var cloudy := FishingScene.tint_at(TimeKeeper.sunset() + TimeKeeper.half_minutes(), "cloudy")
	_check(cloudy.g < night.g and cloudy.r < night.r, "a cloudy night is darker")
	var noon := TimeKeeper.start() + 4.0 * TimeKeeper.half_minutes()
	_check(FishingScene.tint_at(noon, "storm") == Color.WHITE, "clouds don't darken the day")
	var clouds: Dictionary = Weather.config().get("clouds", {})
	_check(int(clouds.get("clear", {}).get("passes", 1)) == 0 and int(clouds.get("cloudy", {}).get("passes", 0)) >= 2, "no clouds when it's clear, more when it's cloudy")
	for k in Weather.kinds():
		_check(clouds.has(k) and Weather.config().get("night_dark", {}).has(k), "the %s weather says how its clouds look and how dark its night is" % k)
	_check(SpotCatalog.spot("endlessfog").get("always", []).has("fog"), "Endlessfog always has fog")


func _test_waits() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	save.play.clock = 630.0
	save.play.energy = 2
	var r := TimeKeeper.wait_until(save, "dusk")
	_check(TimeKeeper.minute(save) == TimeKeeper.sunset() and str(r.turned) == TimeKeeper.SUNSET and int(save.play.energy) == 2 and int(save.play.day) == 1, "waiting until dusk is free: Monnalow, same day, same energy")
	r = TimeKeeper.wait_until(save, "dawn")
	_check(TimeKeeper.minute(save) == TimeKeeper.start() and int(save.play.day) == 2 and int(save.play.energy) == 2, "waiting until dawn is a new day, with no energy back")
	save.pearls = 3
	_check(TimeKeeper.rest_until_dusk(save) == "poor" and TimeKeeper.minute(save) == TimeKeeper.start(), "resting costs pearls: too few, nothing happens")
	save.pearls = 50
	_check(TimeKeeper.rest_until_dusk(save) == "" and int(save.pearls) == 50 - TimeKeeper.rest_price(), "resting until dusk is paid")
	_check(TimeKeeper.minute(save) == TimeKeeper.sunset() and int(save.play.energy) == Skills.max_energy(save) and int(save.play.day) == 2, "he rests until dusk, same day, with his energy back")
	_check(TimeKeeper.rest_until_dusk(save) == "night", "no resting until dusk by night")


## The watch is the series' Time Keeper picture (issue #491), shrunk so its
## dial is exactly each watch's radius (tools/time_keeper_art.py).
func _test_picture() -> void:
	var pic: Dictionary = TimeKeeper.data().picture
	var dial: Dictionary = TimeKeeper.data().dial
	for r in [7, 10, 36]:   # the map's place pop-up, a trip, the panel
		var path := TimeKeeperWatch.PICTURE % r
		_check(ResourceLoader.exists(path), "a picture for the %d px watch" % r)
		if not ResourceLoader.exists(path):
			continue
		var tex: Texture2D = load(path)
		var s: float = r / float(dial.outer)
		_check(tex.get_width() == roundi(float(pic.w) * s) and tex.get_height() == roundi(float(pic.h) * s), "the %d px picture's dial is %d px" % [r, r])
		var w := TimeKeeperWatch.new(r)
		_check(w.custom_minimum_size == tex.get_size(), "the %d px watch is as big as its picture" % r)
		w.free()
	var odd := TimeKeeperWatch.new(5)
	_check(odd.custom_minimum_size.x > 0.0, "a size with no picture still draws the pixel watch")
	odd.free()


func _check(condition: bool, label: String) -> void:
	if condition:
		print("  ok   ", label)
	else:
		_failures += 1
		print("  FAIL ", label)
