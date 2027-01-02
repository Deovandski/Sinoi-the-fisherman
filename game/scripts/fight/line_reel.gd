class_name LineReel
extends RefCounted
## The reel of the new fishing fight (Deovandski, 2027-01-02: "the user will
## be told to spin the rod down to reel in the fish, or spin up to give
## line"; "for the easy fish the user can just "pull" at will"; "a half state
## where the use should not pull or let line go"; "add "intensity" as a factor
## to differentiate slower vers fast pulls"; white paper chapter 18; its
## numbers are "reel" in data/line_fight.json).
##
## The spool turns with the thumb, the wheel, the stick or a key, and coasts a
## little when let go. What the fish asks for changes every few seconds, on one
## scale: let out fast (-2), let out (-1), hold it still (0), reel in (1), reel
## in fast (2). Reeling in right brings the fish in faster; holding and letting
## out keep the line safe. An easy fish asks for nothing: pull at will.
##
## **The line has its own strength** (Deovandski, 2027-01-02: "as the user does
## not press S or W or press it wrongly, the line strength loosens, and if they
## do not take action, it actually snaps"). The wrong way, or too fast, strains
## it; so does not reeling in when it asks, half as much. Right mends it. At 1
## it snaps. The gauge only says how well the hook follows the bar.
##
##   reel.setup(gear, difficulty, rng)
##   reel.push(units)  /  reel.turn(units_a_second, dt)  /  reel.coast(dt)
##   meter += reel.step(dt, free)
##   if reel.strain >= 1.0: it snapped

const AT_WILL := 9
const GIVE_FAST := -2
const GIVE := -1
const HOLD := 0
const PULL := 1
const PULL_FAST := 2

## What the fish asks for.
var ask := AT_WILL
## How fast the spool turns: 100 is once round a second, + reels in.
var speed := 0.0
var spool := 0.0       # how far it has turned, for the picture
var strain := 0.0      # the line's: 0 fine, 1 snapped
var age := 0.0         # seconds since what it asks for changed
var changed := false   # this frame
var right_time := 0.0  # seconds it was right, of...
var asked_time := 0.0  # ...the seconds it asked
var _left := 0.0       # seconds until it asks for something else
var _k := 0.0
var _asks: Array = []
var _spare := 0.0      # a better reel gives more time to change over
var _rng: RandomNumberGenerator


func setup(gear: Dictionary, strength: float, rng: RandomNumberGenerator) -> void:
	_k = strength
	_rng = rng
	_spare = float(gear.get("spare", 0.0))
	_asks = asks(strength * 100.0)
	_left = num("first")


## What a fish of `strength` (1 to 100) may ask for; [] for an easy one.
static func asks(strength: float) -> Array:
	var from: Dictionary = LineRules.data().reel.asks
	var out := []
	for what in from:
		if strength >= float(from[what]):
			out.append(int(what))
	return out


func num(key: String) -> float:
	return LineRules.blend(LineRules.data().reel.get(key, 0.0), _k)


# --- Turning it ----------------------------------------------------------------------

## A notch of the wheel: it spins on a little.
func push(units: float) -> void:
	speed = clampf(speed + units, -num("top"), num("top"))


## A thumb on it, a stick or a key: it goes at their speed almost at once.
func turn(units_a_second: float, dt: float) -> void:
	speed += (clampf(units_a_second, -num("top"), num("top")) - speed) * minf(1.0, dt * num("grip"))


## Nobody on it: it slows down by itself.
func coast(dt: float) -> void:
	speed *= exp(-dt * num("coast"))


## The speeds that are right for `what`: [slowest, fastest].
func band(what := ask) -> Vector2:
	var still := num("still")
	var fast := num("fast")
	var top := num("top")
	match what:
		GIVE_FAST:
			return Vector2(-top, -fast)
		GIVE:
			return Vector2(-top, -still)   # more than it needs is fine
		HOLD:
			return Vector2(-still, still)
		PULL:
			return Vector2(still, fast)
		PULL_FAST:
			return Vector2(fast, top)
	return Vector2(still, top)


## The speed a good hand gives it, and the automatic reel.
func wanted() -> float:
	match ask:
		GIVE_FAST:
			return -num("good_fast")
		GIVE:
			return -num("good_slow")
		HOLD:
			return 0.0
		PULL:
			return num("good_slow")
	return num("good_fast") if ask == PULL_FAST else (num("still") + num("fast")) / 2.0


# --- What it does --------------------------------------------------------------------

func is_right() -> bool:
	var b := band()
	return speed >= b.x - 0.01 and speed <= b.y + 0.01


## Seconds after a change when the wrong speed costs nothing.
func in_grace() -> bool:
	return age < num("grace") + _spare


## It strains the line: too fast, or the wrong way.
func strains() -> bool:
	return wrong() >= 1.0


## How wrong the reel is now: 1 too fast or the wrong way, half for not reeling
## in as it asks, 0 fine.
func wrong() -> float:
	if ask == AT_WILL or in_grace() or is_right():
		return 0.0
	return 1.0 if ask <= HOLD or speed > band().y or speed < -num("still") else num("idle")


## Whether he's reeling in, or it asks him to: the bar calms down for that, so
## there's one hard thing to do at a time.
func reeling_in() -> bool:
	return ask in [PULL, PULL_FAST] or ask == AT_WILL and speed > num("still")


## The picture's angle: once round for every 100 it has turned.
func angle() -> float:
	return fposmod(spool / 100.0, 1.0) * TAU


## The fish turned onto another line and runs: it wants line, or at least no pull.
func turned() -> void:
	if not _asks.is_empty():
		_ask(_pick([GIVE_FAST, GIVE, HOLD]), "runs")


## A frame: how the gauge changes. `free` is false while a change would come
## at a bad moment (the bar is about to turn, or swinging).
func step(dt: float, free: bool) -> float:
	changed = false
	spool += speed * dt
	age += dt
	if free and not _asks.is_empty():
		_left -= dt
		if _left <= 0.0:
			# Pulling and not pulling take turns.
			_ask(_pick([PULL, PULL_FAST] if ask <= HOLD or ask == AT_WILL else [GIVE_FAST, GIVE, HOLD]))
	if ask != AT_WILL and not in_grace():
		asked_time += dt
		right_time += dt if is_right() else 0.0
	var bad := wrong()
	if bad > 0.0:
		strain = minf(1.0, strain + bad * dt / num("snap"))
	elif is_right():
		strain = maxf(0.0, strain - num("mend") * dt)
	if strains():
		return 0.0
	if ask == PULL_FAST and is_right():
		return num("pull_fast") * dt
	if (ask == PULL or ask == AT_WILL) and speed > num("still"):
		return num("pull") * dt
	return 0.0


## The last of `of` it may ask for come as often as the others.
func _pick(of: Array) -> int:
	var can := of.filter(func(a): return _asks.has(a))
	return can[_rng.randi() % can.size()] if not can.is_empty() else HOLD


func _ask(what: int, how_long := "lasts") -> void:
	_left = num(how_long) * _rng.randf_range(0.8, 1.25)
	if what == ask:
		return
	ask = what
	age = 0.0
	changed = true
