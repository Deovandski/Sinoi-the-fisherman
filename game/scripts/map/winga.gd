class_name Winga
extends RefCounted
## Winga mail takes time (issue #680), and flies only between towns with a
## Forway embassy (issue #1148; Deovandski, 2026-12-26). The embassies, the
## days between them and the embassy that keeps every other place's mail are
## the World Lore's, the same in every game (data/winga_days.json, written by
## tools/winga_days.py): two road circles a day (Deovandski: "it would take
## half as many circles/days for a winga to travel the distance"). Every letter
## in the game goes through here: a plea flies to the loan shark's home and
## back, taking out stored balls flies to Forway and back ("Forway is always
## back to Forway for 'crosscheck'"), Forway's notices fly to where Sinoi is,
## and his gifts fly home. Letters to Sinoi wait for him: LettersToSinoi.
## Wingas follow the roads and the coast, never the open ocean or the open
## desert, but for a few straight flights of their own, and leave once a day, at Sunnulow: what Sinoi sends later leaves the
## next day (Deovandski, 2026-12-26, issue #1153). Each storm or snowfall on
## the way holds a letter up for a day (the lore's Q21 and Q22; issue #1173):
## the weather is Vraki's own, so the same letter is held up in every game. The
## screens say the days without storms, as an embassy would.
##
##   Winga.has_embassy("Cruro")           # false: no letter leaves or lands there
##   Winga.office("Cruro")                # "Tastyleaf": where its mail is kept
##   Winga.days("Forway", "Sanbi")        # one way, in days (0 in the same place)
##   Winga.round_trip("Forway", "Sanbi")  # there and back, at least a day
##   Winga.lands("Forway", "Sanbi", 12)   # the day a letter that leaves on day 12 lands, storms and all
##   Winga.wait(save, "Forway", "Sanbi")  # 1 when today's Wingas have left

const PATH := "res://data/winga_days.json"
const UNKNOWN := 20   # past the map's edge: a long flight


static var _data := {}


static func config() -> Dictionary:
	if _data.is_empty():
		var file := FileAccess.open(PATH, FileAccess.READ)
		var parsed: Variant = JSON.parse_string(file.get_as_text()) if file != null else null
		_data = parsed if typeof(parsed) == TYPE_DICTIONARY else {}
	return _data


static func has_embassy(place: String) -> bool:
	return (config().get("embassies", []) as Array).has(place)


## The town whose embassy keeps `place`'s letters: itself when it has one, or
## the nearest; "" past the map's edge. One Way Camp in Hifuna, an outpost of
## Forway, gets its own letters without one (HusbandOutWorld #600).
static func office(place: String) -> String:
	if _posts().has(place):
		return place
	var near: Variant = (config().get("nearest", {}) as Dictionary).get(place)
	return str(near) if near != null else ""


## Every town a letter can fly to, in the order of the days' rows: the
## embassies, then the outposts.
static func _posts() -> Array:
	return (config().get("embassies", []) as Array) + (config().get("outposts", []) as Array)


## Days a Winga takes one way, from embassy to embassy (0 at the same one). A
## place without one counts from the embassy that keeps its mail.
static func days(from: String, to: String) -> int:
	var towns := _posts()
	var a := towns.find(office(from))
	var b := towns.find(office(to))
	return int(config().days[a][b]) if a >= 0 and b >= 0 else UNKNOWN


## Days for a letter there and an answer back; at the same embassy, the next day.
static func round_trip(from: String, to: String) -> int:
	return maxi(2 * days(from, to), int(config().get("rule", {}).get("same_town_answer_days", 1)))


## The days storms and snow take from a letter that leaves `from` on game day
## `day`. It flies over 'circles_per_day' spots a day, and waits a day when the
## noon's weather over one of them is in 'held_by'; the day after it flies
## whatever the weather, so it never takes more than twice its days. The same
## steps as held() in HusbandOutWorld tools/winga_mail.py.
static func held(from: String, to: String, day: int) -> int:
	var rule: Dictionary = config().get("rule", {})
	var pace := maxi(int(rule.get("circles_per_day", 2)), 1)
	var way := _way(from, to)
	var lost := 0
	for flown in ceili(way.size() / float(pace)):
		for at in way.slice(flown * pace, (flown + 1) * pace):
			var spot: Array = config().spots[int(at)]
			if (rule.get("held_by", []) as Array).has(Weather.noon(day + flown + lost, float(spot[0]), float(spot[1]), str(spot[2])).kind):
				lost += int(rule.get("storm_days", 1))
				break
	return lost


## The spots a letter flies over, in order, by their numbers in 'spots'.
static func _way(from: String, to: String) -> Array:
	var towns := _posts()
	var a := towns.find(office(from))
	var b := towns.find(office(to))
	if a < 0 or b < 0 or a == b:
		return []
	var way: Array = config().ways[mini(a, b)][absi(a - b) - 1].duplicate()
	if a > b:
		way.reverse()
	return way


## The game day a letter that leaves on `day` lands, with the storms on its way.
static func lands(from: String, to: String, day: int) -> int:
	return day + days(from, to) + held(from, to, day)


## The game day the answer to it is back: it leaves the day the letter lands,
## and meets the storms of its own days. At the same embassy, the next day.
static func answer_lands(from: String, to: String, day: int) -> int:
	return maxi(lands(to, from, lands(from, to, day)), day + round_trip(from, to))


## Days a letter Sinoi sends now waits before it flies: 1 once the day's Wingas
## have left (after Sunnulow, the whole night too: a day ends at sunrise), 0
## before, and always 0 at the same embassy, where nothing flies.
static func wait(save: Dictionary, from: String, to: String) -> int:
	if days(from, to) <= 0:
		return 0
	return 1 if TimeKeeper.index_at(TimeKeeper.minute(save)) > _leaves_index() else 0


## Whether the day's Wingas are leaving now: it's Sunnulow.
static func leaving(save: Dictionary) -> bool:
	return TimeKeeper.index_at(TimeKeeper.minute(save)) == _leaves_index()


## The half timehunk the day's Wingas leave in ("Sunnulow").
static func leaves() -> String:
	return str(config().get("rule", {}).get("leaves", ""))


static func _leaves_index() -> int:
	var hunks := TimeKeeper.hunks()
	for i in hunks.size():
		if str(hunks[i].get("name", "")) == leaves():
			return i
	return hunks.size()   # no such time: they never leave without his letter


## What a letter he sends costs, in pearls (the lore's T13; Deovandski, #1173).
static func price() -> int:
	return int(config().get("rule", {}).get("price", 0))


## Whether he can pay for a letter: "if has not a single pearl to send the
## letter then he can't send the letter".
static func can_pay(save: Dictionary) -> bool:
	return int(save.get("pearls", 0)) >= price()


static func pay(save: Dictionary) -> void:
	save.pearls = maxi(int(save.get("pearls", 0)) - price(), 0)


## What the desk says when he can't, as an angry Forway general would.
static func no_pearl_text() -> String:
	return TranslationServer.translate("\"No pearl, no letter! Forway is NOT a charity!\"")


## That storms may make it longer, for the screens that say how long.
static func storm_text() -> String:
	return TranslationServer.translate("Each storm or snowfall on the way holds a Winga up for a day.")


## Why it takes a day longer now, for the screens that say how long.
static func late_text() -> String:
	return TranslationServer.translate("Today's Wingas left at %s. The next ones leave tomorrow.") % leaves()
