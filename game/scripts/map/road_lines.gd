class_name RoadLines
## What Sinoi mumbles on the road (issue #626; data/road_lines.json): a line
## in a bubble over his marker on the journey map, now and then, picked from
## what fits right now: how he travels, where he's going, his purse, his
## debts, his catch, his energy and his Steen.
##
##   var line := RoadLines.pick(save, trip, way, on_water, rng, "circle")
##   if line != "": bubble.say(line)

const PATH := "res://data/road_lines.json"
const RICH := 300
const BROKE := 15

static var _data := {}
static var _last := ""


static func data() -> Dictionary:
	if _data.is_empty():
		var f := FileAccess.open(PATH, FileAccess.READ)
		if f != null:
			var parsed = JSON.parse_string(f.get_as_text())
			_data = parsed if typeof(parsed) == TYPE_DICTIONARY else {}
	return _data


## The moments that fit now. `when` is "start" (setting off), "circle" (he
## reached a circle) or "night" (he bedded down).
static func moments(save: Dictionary, trip: Dictionary, way: String, at_sea: bool, when := "circle") -> Array:
	var out := []
	if when == "start":
		out.append("start")
	elif when == "night":
		out.append("night")
	else:
		if at_sea:
			out.append("boat")
		elif way == "ride" or way == "ride_escort":
			out.append("ride")
		elif way == "walk":
			out.append("walk")
		else:
			out.append("wagon")
	var play: Dictionary = save.get("play", {})
	var pearls := int(save.get("pearls", 0))
	if pearls >= RICH:
		out.append("rich")
	elif pearls < BROKE:
		out.append("broke")
	if not save.is_empty() and (Loans.shark_total(save) > 0 or Loans.forway_owed(save) > 0):
		out.append("debt")
	if not play.is_empty() and Bags.backpack(play).fish().size() >= 3:
		out.append("catch")
	match str(trip.get("to", "")):
		"Sanbi":
			out.append("to_sanbi")
		"Forway":
			out.append("to_forway")
	if not play.is_empty() and int(play.get("energy", 99)) <= 1:
		out.append("tired")
	if not save.is_empty() and Steen.without(save) >= 1:
		out.append("steen")
	return out


## A line for now (its English: show it through tr()), or "" when there's
## nothing to say. Never the line just said.
static func pick(save: Dictionary, trip: Dictionary, way: String, at_sea: bool, rng: RandomNumberGenerator, when := "circle") -> String:
	var lines: Dictionary = data().get("lines", {})
	var fits := moments(save, trip, way, at_sea, when).filter(func(m): return not (lines.get(m, []) as Array).is_empty())
	if fits.is_empty():
		return ""
	var said: Array = lines[fits[rng.randi() % fits.size()]]
	var choice := str(said[rng.randi() % said.size()].say)
	if choice == _last and said.size() > 1:
		choice = str(said[(said.find_custom(func(l): return str(l.say) == choice) + 1) % said.size()].say)
	_last = choice
	return choice


## How often a circle (or a night) brings a line. `since` is how many circles
## he's reached since his last line (1: the circle right after it; a big
## number when he hasn't spoken yet): the first few are quieter (#654).
static func chance(when := "circle", since := 1000) -> float:
	var c := float(data().get("night_chance" if when == "night" else "chance", 0.45))
	if when != "circle":
		return c
	var cuts: Array = data().get("quieter", [])
	if since >= 1 and since <= cuts.size():
		c *= 1.0 - float(cuts[since - 1])
	return c


static func show_time() -> float:
	return float(data().get("show", 3.0))
