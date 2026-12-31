class_name VrakiDate
extends RefCounted
## The Vraki calendar (issue #144; World Lore: Time, Calendar & Units). The
## game starts on Adrian 39th, 1015 A.G. (Deovandski, 2026-12-03): play.day 1
## is that day, and each night moves it on. Four months (Asa 85 days, Paulin
## 110, Moacir 85, Adrian 85: 365), weeks of 5 days (Freeday to Forrday,
## the rest day when embassies are closed). Every month is whole weeks, so
## each starts on a Freeday. Data: data/calendar.json.
##
##   VrakiDate.of(save.play.day)   # {"year", "month", "month_index", "day", "weekday", "weekday_index"}
##   VrakiDate.text(day)           # "Adrian 39th, 1015 A.G." (translated)
##   VrakiDate.short(day)          # "Adrian 39"

const DATA := "res://data/calendar.json"

static var _config: Dictionary


static func config() -> Dictionary:
	if _config.is_empty():
		var file := FileAccess.open(DATA, FileAccess.READ)
		var parsed: Variant = JSON.parse_string(file.get_as_text()) if file != null else null
		_config = parsed if typeof(parsed) == TYPE_DICTIONARY else {}
	return _config


static func months() -> Array:
	return config().get("months", [])


static func weekdays() -> Array:
	return config().get("weekdays", [])


static func year_days() -> int:
	var n := 0
	for m in months():
		n += int(m.days)
	return n


static func month_index(name: String) -> int:
	for i in months().size():
		if str(months()[i].name) == name:
			return i
	return 0


## The game's first day as a count of days since Asa 1st of year 0.
static func _start_ordinal() -> int:
	var s: Dictionary = config().get("start", {"year": 1015, "month": "Adrian", "day": 39})
	var n := int(s.year) * year_days()
	for i in month_index(str(s.month)):
		n += int(months()[i].days)
	return n + int(s.day) - 1


## Game day `day` as a count of days since Asa 1st of year 0, the number the
## lore's weather and the Bahyum-meter go by.
static func day_number(day: int) -> int:
	return _start_ordinal() + day - 1


## The date of game day `day` (1 = the start).
static func of(day: int) -> Dictionary:
	var n := _start_ordinal() + maxi(day, 1) - 1
	var year := n / year_days()
	var rest := n % year_days()
	var mi := 0
	while rest >= int(months()[mi].days):
		rest -= int(months()[mi].days)
		mi += 1
	var week := weekdays()
	var wi := rest % week.size()
	return {"year": year, "month": str(months()[mi].name), "month_index": mi, "day": rest + 1,
		"weekday": str(week[wi]), "weekday_index": wi, "season": str(months()[mi].get("season", ""))}


## The game day for a date (the inverse of of()); can be before day 1.
static func day_of(year: int, month: String, day_of_month: int) -> int:
	var n := year * year_days()
	for i in month_index(month):
		n += int(months()[i].days)
	return n + day_of_month - 1 - _start_ordinal() + 1


## 1st, 2nd, 3rd, 4th, 11th, 21st...
static func ordinal(n: int) -> String:
	if n % 100 in [11, 12, 13]:
		return TranslationServer.translate("%dth") % n
	match n % 10:
		1:
			return TranslationServer.translate("%dst") % n
		2:
			return TranslationServer.translate("%dnd") % n
		3:
			return TranslationServer.translate("%drd") % n
	return TranslationServer.translate("%dth") % n


## "Adrian 39th, 1015 A.G.", the way the lore writes dates.
static func text(day: int) -> String:
	var d := of(day)
	return TranslationServer.translate("%s %s, %d %s") % [TranslationServer.translate(d.month), ordinal(int(d.day)), int(d.year), TranslationServer.translate(str(config().get("era", "A.G.")))]


## "Adrian 39".
static func short(day: int) -> String:
	var d := of(day)
	return "%s %d" % [TranslationServer.translate(d.month), int(d.day)]


## "Gannday".
static func weekday(day: int) -> String:
	return TranslationServer.translate(str(of(day).weekday))


## The rest day (Forrday): embassies are closed to the public.
static func is_rest_day(day: int) -> bool:
	return str(of(day).weekday) == str(config().get("rest_day", "Forrday"))
