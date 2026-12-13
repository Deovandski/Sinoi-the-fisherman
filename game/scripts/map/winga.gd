class_name Winga
extends RefCounted
## Winga mail takes time (issue #680; data/winga.json). A Winga flies a few
## road circles a day, along the roads and sea lanes (routes.json), over
## places Sinoi won't go too (Gandew, Bahyum). Every letter in the game goes
## through here: a plea to a loan shark, the embassy writing to Forway for his
## stored balls, Forway's notices.
##
##   Winga.days("Forway", "Sanbi")        # one way, in days (0 in the same place)
##   Winga.round_trip("Forway", "Sanbi")  # there and back, at least a day

const PATH := "res://data/winga.json"

static var _data := {}
static var _circles := {}   # "from|to" -> circles


static func config() -> Dictionary:
	if _data.is_empty():
		var file := FileAccess.open(PATH, FileAccess.READ)
		var parsed: Variant = JSON.parse_string(file.get_as_text()) if file != null else null
		_data = parsed if typeof(parsed) == TYPE_DICTIONARY else {}
	return _data


static func circles_per_day() -> float:
	return maxf(float(config().get("circles_per_day", 2)), 0.1)


## Road circles between two places, the shortest way, ignoring which places
## Sinoi won't go to (-1 when there's no way at all).
static func circles(from: String, to: String) -> int:
	if from == to:
		return 0
	var key := from + "|" + to
	if _circles.has(key):
		return int(_circles[key])
	var dist := {from: 0}
	var done := {}
	while true:
		var u := ""
		for k in dist:
			if not done.has(k) and (u == "" or int(dist[k]) < int(dist[u])):
				u = k
		if u == "" or u == to:
			break
		done[u] = true
		for r in Travel.routes():
			var v := str(r.to) if str(r.from) == u else (str(r.from) if str(r.to) == u else "")
			if v == "" or done.has(v):
				continue
			var d := int(dist[u]) + int(r.circles)
			if not dist.has(v) or d < int(dist[v]):
				dist[v] = d
	var out := int(dist.get(to, -1))
	_circles[key] = out
	_circles[to + "|" + from] = out
	return out


## Days a Winga takes one way (0 in the same place).
static func days(from: String, to: String) -> int:
	var c := circles(from, to)
	if c < 0:
		c = 40   # no way known: a long flight
	return ceili(c / circles_per_day())


## Days for a letter there and an answer back, at least min_days.
static func round_trip(from: String, to: String) -> int:
	return maxi(int(config().get("min_days", 1)), 2 * days(from, to))
