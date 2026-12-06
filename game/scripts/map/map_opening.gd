class_name MapOpening
extends RefCounted
## How the Play map opens (issue #297; Deovandski, 2026-12-05: "1) C 2) only
## from home as opener. 3) yes"). The screen that leaves for the map says
## how, and the map takes it once:
##
##   MapOpening.from_home()                     # Home (and the intro): the whole world, zooming in
##   MapOpening.arrive(1.0, place_on_screen)    # the road: start at the road's framing, drift
##                                              # to the usual view as the pop-up zooms up (#299)
##   var how := MapOpening.take()               # the Play map; anything else opens in place
##
## "In place" is the usual view at once, with the pop-up open: back from the
## market, an inn, the Journal, a fishing trip and so on.

const IN_PLACE := ""
const WORLD := "world"
const ARRIVE := "arrive"

static var _how := {}


static func from_home() -> void:
	_how = {"mode": WORLD}


## `at` is where the place is on the screen (canvas pixels) at the road
## screen's last frame, at `zoom`.
static func arrive(zoom: float, at: Vector2) -> void:
	_how = {"mode": ARRIVE, "zoom": zoom, "at": at}


## How the map will open, without taking it (for what must happen before the
## first frame, such as the dark cover after a trip, issue #301).
static func peek() -> String:
	return str(_how.get("mode", IN_PLACE))


## How to open, once: {"mode": ..., and for ARRIVE "zoom" and "at"}.
static func take() -> Dictionary:
	var how := _how if not _how.is_empty() else {"mode": IN_PLACE}
	_how = {}
	return how
