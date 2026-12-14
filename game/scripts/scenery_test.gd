extends Control
## Dev Mode › Games › Background & Day/Night Cycle (issue #824; Deovandski:
## "the fight mode without the fight but with the timekeeper and sinoi
## standing not fishing in the left side. The goal is to see the day/night
## cycles and change sceneries"). The fishing scene fills the screen with no
## fight box: Sinoi stands on the left without his rod, the Time Keeper runs
## big at the bottom right, and the scene takes the trip's sunset, night and
## sunrise tints as the clock goes round. The rows on top pick the scenery,
## the season and the weather, and how fast time runs (paused to 600x, or a
## half timehunk at a time). It has its own clock: the save is never touched.

const TOP := 34.0
const SPEEDS := [0.0, 1.0, 10.0, 60.0, 600.0]
const TRIP := preload("res://scripts/trip_screen.gd")   # its sunset and sunrise tints, one source
const BLEND := 60.0   # minutes either side of sunset and sunrise that the tint turns over

var _scene: FishingScene
var _sky: WeatherOverlay
var _watch: TimeKeeperWatch
var _dial: VBoxContainer   # the watch and its two lines, bottom right
var _name: Label
var _part: Label
var _spots: Array = []
var _minute := 0.0
var _speed := 10.0


func _ready() -> void:
	theme = UiTheme.build()
	var keeper := get_node_or_null("/root/SaveManager")
	_minute = TimeKeeper.minute(keeper.data) if keeper != null else TimeKeeper.start()
	_scene = FishingScene.new()
	_scene.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scene.scene_top = TOP
	_scene.switchable = false
	_scene.show_name = false
	_scene.holds_rod = false
	_scene.season = Seasons.now(keeper.data) if keeper != null else "summer"
	add_child(_scene)
	_sky = WeatherOverlay.new()
	_sky.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sky.offset_top = TOP
	add_child(_sky)
	resized.connect(_place)

	var top := HBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 2
	top.offset_right = -2
	top.offset_top = 2
	top.offset_bottom = 15
	top.add_theme_constant_override("separation", 2)
	add_child(top)
	top.add_child(UiParts.back_button(tr("< Back"), func(): get_tree().change_scene_to_file("res://scenes/debug.tscn")))
	# The scenery: every spot's backgrounds.
	_spots = SpotCatalog.spots()
	var names := PackedStringArray()
	for sp in _spots:
		names.append(tr(str(sp.get("name", sp.id))))
	var spot := UiParts.picker(names, func(i: int): _scene.set_spot(str(_spots[i].id)))
	spot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spot.add_theme_font_size_override("font_size", 7)
	top.add_child(spot)
	top.add_child(UiParts.season_button(_scene.season, func(season: String):
		_scene.season = season
		_scene.set_spot(_scene.spot_id)))

	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_TOP_WIDE)
	row.offset_left = 2
	row.offset_right = -2
	row.offset_top = 18
	row.offset_bottom = 31
	row.add_theme_constant_override("separation", 2)
	add_child(row)
	# Under the top row, however tall a long language makes it.
	top.resized.connect(func():
		var under: float = top.position.y + top.size.y + 2.0
		row.offset_top = maxf(18.0, under)
		row.offset_bottom = row.offset_top + 13.0)
	row.resized.connect(func():
		_scene.scene_top = maxf(TOP, row.position.y + row.size.y + 3.0)
		_sky.offset_top = _scene.scene_top
		_scene.queue_redraw())
	# The weather over the water.
	var kinds: Array = Weather.kinds()
	var weather_names := PackedStringArray()
	for k in kinds:
		weather_names.append(Weather.label(str(k)))
	var weather := UiParts.picker(weather_names, func(i: int): _sky.kind = str(kinds[i]))
	weather.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	weather.add_theme_font_size_override("font_size", 7)
	row.add_child(weather)
	# How fast the clock runs: x1 is a trip's own pace.
	var speed_names := PackedStringArray()
	for s in SPEEDS:
		speed_names.append(tr("Paused") if s == 0.0 else "%dx" % int(s))
	var speed := UiParts.picker(speed_names, func(i: int): _speed = SPEEDS[i])
	speed.select(SPEEDS.find(_speed))
	speed.add_theme_font_size_override("font_size", 7)
	speed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	speed.size_flags_stretch_ratio = 0.6
	row.add_child(speed)
	# A half timehunk on, to step through the dial.
	var step := UiParts.small_button(tr("Next"), func(): _set_minute(_minute + TimeKeeper.half_minutes()))
	row.add_child(step)

	# The Time Keeper, big at the bottom right, and the half timehunk's name.
	_dial = VBoxContainer.new()
	_dial.add_theme_constant_override("separation", 0)
	add_child(_dial)
	_watch = TimeKeeperWatch.new(36)
	_watch.opens_panel = true
	_watch.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_dial.add_child(_watch)
	_name = UiParts.line("", 8, Color("ffd166"))
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dial.add_child(_name)
	_part = UiParts.small_label(Color("c0cbdc"))
	_part.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dial.add_child(_part)
	_dial.resized.connect(_place)
	_scene.set_spot(str(_spots[0].id) if not _spots.is_empty() else "")
	_set_minute(_minute)
	_place.call_deferred()


func _process(delta: float) -> void:
	if _speed > 0.0:
		_set_minute(_minute + delta * TimeKeeper.minutes_per_second() * _speed)


## The clock at `m` minutes after midnight: the watch, its name and the tint.
func _set_minute(m: float) -> void:
	_minute = fposmod(m, TimeKeeper.DAY)
	_watch.minute = _minute
	_name.text = tr(TimeKeeper.name_at(_minute))
	_part.text = tr("Nighttime") if TimeKeeper.is_night_at(_minute) else tr("Daytime")
	_scene.modulate = tint_at(_minute)


## The scene's tint at minute `m`, as a trip turns it (trip_screen.gd): white
## by day, the night's blue by night, through the sunset's orange and the
## sunrise's pink for an hour either side of them.
static func tint_at(m: float) -> Color:
	var night := FishingScene.NIGHT_TINT
	var to_set := fposmod(m - TimeKeeper.sunset() + BLEND, TimeKeeper.DAY)
	if to_set < 2.0 * BLEND:
		var k := to_set / BLEND
		return Color.WHITE.lerp(TRIP.SUNSET_TINT, k) if k < 1.0 else TRIP.SUNSET_TINT.lerp(night, k - 1.0)
	var to_rise := fposmod(m - TimeKeeper.start() + BLEND, TimeKeeper.DAY)
	if to_rise < 2.0 * BLEND:
		var k := to_rise / BLEND
		return night.lerp(TRIP.SUNRISE_TINT, k) if k < 1.0 else TRIP.SUNRISE_TINT.lerp(Color.WHITE, k - 1.0)
	return night if TimeKeeper.is_night_at(m) else Color.WHITE


## Sinoi on the left, a little below the middle; the watch at the bottom right.
func _place() -> void:
	_scene.sinoi_x = 34.0
	_scene.stand_at = floorf(TOP + (size.y - TOP) * 0.62)
	_scene.queue_redraw()
	var d := _dial.get_combined_minimum_size()
	_dial.size = d
	_dial.position = Vector2(size.x - d.x - 4.0, size.y - d.y - 4.0).round()
