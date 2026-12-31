class_name TimeKeeper
extends RefCounted
## The game's clock is the series' Time Keeper (issue #467; Deovandski,
## 2026-12-10). A Vraki day is sixteen half timehunks (time_keeper.json, ported
## from the World Lore), the first, Sunnalow, at sunrise; eight are Daytime and
## eight Nighttime. The clock is the game's own, moved only by playing
## (CLAUDE.md, "Day and night"): it runs while Sinoi waits for a bite and
## while the fight box is played, `timehunk_seconds` (trips.json) to a
## timehunk, and each timehunk of that uses one energy bar. Crossing Monnalow
## is sunset, crossing Sunnalow sunrise; a sunrise he's awake for is a new day
## (Trip.dawn). Sleeping wakes him at Sunnalow.
##
## The dial maths (index, point, wedge) is ported from HusbandOutWorld's
## site/js/time-keeper.js: the first half timehunk starts at 6 o'clock and
## they run clockwise; angles are clockwise from 12 o'clock.
##
##   TimeKeeper.name_at(TimeKeeper.minute(save))   # "Sunnihigh"
##   var r := TimeKeeper.play(save, delta)         # {"bars", "turned", "outcome"}

const PATH := "res://data/time_keeper.json"
const DAY := 1440.0
const SUNSET := "sunset"
const SUNRISE := "sunrise"

static var _data := {}


static func data() -> Dictionary:
	if _data.is_empty():
		var file := FileAccess.open(PATH, FileAccess.READ)
		var parsed: Variant = JSON.parse_string(file.get_as_text()) if file != null else null
		_data = parsed if typeof(parsed) == TYPE_DICTIONARY else {}
	return _data


static func hunks() -> Array:
	return data().get("hunks", [])


static func count() -> int:
	return maxi(hunks().size(), 1)


## The minute of the day the first half timehunk (sunrise) begins.
static func start() -> float:
	return float(data().get("start", 360))


## How long one half timehunk lasts, in the world's minutes.
static func half_minutes() -> float:
	return DAY / count()


## The minute of the day sunset (the first Nighttime half timehunk) begins.
static func sunset() -> float:
	for i in count():
		if str(hunks()[i].get("part", "")) == "Nighttime":
			return fposmod(start() + i * half_minutes(), DAY)
	return fposmod(start() + DAY / 2.0, DAY)


# --- The dial (time-keeper.js, ported) ---------------------------------------

## The half timehunk at `minute` (minutes after midnight): time-keeper.js now().
static func index_at(minute: float) -> int:
	var m := fposmod(minute - start(), DAY)
	return mini(count() - 1, int(floorf(m / half_minutes())))


static func hunk_at(minute: float) -> Dictionary:
	return hunks()[index_at(minute)] if not hunks().is_empty() else {}


static func name_at(minute: float) -> String:
	return str(hunk_at(minute).get("name", ""))


static func is_night_at(minute: float) -> bool:
	return str(hunk_at(minute).get("part", "")) == "Nighttime"


## How far round the dial `minute` is, in degrees clockwise from 12 o'clock
## (sunrise is 180, at the bottom).
static func angle_at(minute: float) -> float:
	return 180.0 + 360.0 * fposmod(minute - start(), DAY) / DAY


## A point on a dial centred at `centre`: `angle` degrees clockwise from 12
## o'clock, `radius` out (time-keeper.js point()).
static func point(centre: Vector2, angle: float, radius: float) -> Vector2:
	var t := deg_to_rad(angle)
	return centre + Vector2(radius * sin(t), -radius * cos(t))


## The angles half timehunk `i` spans (time-keeper.js wedge()).
static func wedge(i: int) -> Vector2:
	var step := 360.0 / count()
	return Vector2(180.0 + step * i, 180.0 + step * (i + 1))


## The two colours of half timehunk `i`'s strip.
static func colors(i: int) -> Array:
	var c: Array = hunks()[i].get("colors", ["#888888", "#888888"]) if i < hunks().size() else ["#888888", "#888888"]
	return [Color(str(c[0])), Color(str(c[1]))]


# --- The game's clock ----------------------------------------------------------

static func rules() -> Dictionary:
	return Trip.config().get("clock", {})


## Seconds of fishing to one timehunk (two half timehunks), and one energy bar.
static func timehunk_seconds() -> float:
	return maxf(float(rules().get("timehunk_seconds", 40)), 1.0)


## The world's minutes one second of fishing moves the clock.
static func minutes_per_second() -> float:
	return 2.0 * half_minutes() / timehunk_seconds()


## How long he waits for a bite, in seconds: from..to.
static func bite_wait() -> Vector2:
	var w: Array = rules().get("bite_wait", [4, 8])
	return Vector2(float(w[0]), float(w[1]))


static func snap_seconds() -> float:
	return float(rules().get("snap_seconds", 20))


## The clock: minutes after midnight (sunrise in a new game).
static func minute(save: Dictionary) -> float:
	return fposmod(float(save.get("play", {}).get("clock", start())), DAY)


static func is_night(save: Dictionary) -> bool:
	return is_night_at(minute(save))


## Dusk: the last of the day before sunset (the half timehunks in trips.json
## 'clock' > 'dusk'). It's still day; the dusk fish bite (Trip.pool) and the
## Lure Glow Gel shows (LureGlow).
static func is_dusk(save: Dictionary) -> bool:
	return (rules().get("dusk", []) as Array).has(now_name(save))


static func now_name(save: Dictionary) -> String:
	return name_at(minute(save))


## How much of the energy bar in use is left, 0..1 (1: untouched).
static func bar_left(save: Dictionary) -> float:
	return clampf(1.0 - float(save.get("play", {}).get("bar_used", 0.0)) / timehunk_seconds(), 0.0, 1.0)


## A night's sleep: he wakes at sunrise with a fresh bar (Trip.sleep).
static func wake(save: Dictionary) -> void:
	save.play.clock = start()
	save.play.bar_used = 0.0


## `seconds` of fishing (waiting for a bite, or the fight box): the clock
## moves and the energy goes, a bar a timehunk. Returns {"bars": bars used,
## "turned": SUNSET or SUNRISE if it crossed one, "outcome": what a new day
## brought (Trip.dawn: "threat", "lost"; "" for nothing)}. `rate` is how fast
## the energy goes: a net drains it twice as fast (issue #349).
static func play(save: Dictionary, seconds: float, rate := 1.0) -> Dictionary:
	var play: Dictionary = save.play
	var used := float(play.get("bar_used", 0.0)) + maxf(seconds, 0.0) * maxf(rate, 0.0)
	var bars := 0
	while used >= timehunk_seconds() and int(play.get("energy", 0)) > 0:
		used -= timehunk_seconds()
		play.energy = int(play.energy) - 1
		bars += 1
	if int(play.get("energy", 0)) <= 0:
		used = 0.0
	play.bar_used = used
	var moved := advance(save, maxf(seconds, 0.0) * minutes_per_second())
	moved["bars"] = bars
	return moved


## Spends `bars` of energy (a fraction is part of the bar in use), with no
## clock moving: a circle of travel (Travel.energy_per_circle, #783). Never
## below 0. Returns the whole bars used up.
static func spend(save: Dictionary, bars: float) -> int:
	var play: Dictionary = save.play
	var used := float(play.get("bar_used", 0.0)) + maxf(bars, 0.0) * timehunk_seconds()
	var gone := 0
	while used >= timehunk_seconds() - 0.001 and int(play.get("energy", 0)) > 0:
		used = maxf(used - timehunk_seconds(), 0.0)
		play.energy = int(play.energy) - 1
		gone += 1
	if int(play.get("energy", 0)) <= 0:
		used = 0.0
	play.bar_used = used
	return gone


## Moves the clock on `minutes`, with no energy spent. A sunrise starts a new
## day he's awake for (Trip.dawn). Returns {"turned", "outcome"}.
static func advance(save: Dictionary, minutes: float) -> Dictionary:
	var play: Dictionary = save.play
	var from := float(play.get("clock", start()))
	var to := from + minutes
	var turned := ""
	var outcome := ""
	var set_at := sunset()
	# Every sunset and sunrise between from and to, in order.
	var base := floorf(from / DAY) * DAY
	var marks: Array = []
	for day in range(0, int(ceilf((to - base) / DAY)) + 1):
		for pair in [[start(), SUNRISE], [set_at, SUNSET]]:
			var at: float = base + day * DAY + float(pair[0])
			if at > from and at <= to:
				marks.append([at, pair[1]])
	marks.sort_custom(func(a, b): return float(a[0]) < float(b[0]))
	for m in marks:
		turned = str(m[1])
		if turned == SUNRISE and outcome == "":
			outcome = Trip.dawn(save)
	play.clock = fposmod(to, DAY)
	return {"turned": turned, "outcome": outcome}


## Free: the clock goes on to the next sunset ("dusk") or sunrise ("dawn"),
## with no energy spent and none back. A dawn is a new day he's awake for.
static func wait_until(save: Dictionary, when: String) -> Dictionary:
	var target := sunset() if when == "dusk" else start()
	var now := minute(save)
	var minutes := fposmod(target - now, DAY)
	if minutes <= 0.0:
		minutes = DAY
	return advance(save, minutes)


## What resting until dusk costs (trips.json "rest").
static func rest_price() -> int:
	return int(Trip.config().get("rest", {}).get("pearls", 8))


## Paid, by day only: he rests until dusk, and his energy comes back (a full
## set, never fewer than he had). Returns "" or "poor" / "night".
static func rest_until_dusk(save: Dictionary) -> String:
	if is_night(save):
		return "night"
	if int(save.get("pearls", 0)) < rest_price():
		return "poor"
	save.pearls = int(save.pearls) - rest_price()
	wait_until(save, "dusk")
	save.play.energy = maxi(int(save.play.get("energy", 0)), Skills.max_energy(save))
	save.play.bar_used = 0.0
	return ""
