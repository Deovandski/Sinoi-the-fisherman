class_name RoadEventStatus
extends RefCounted
## Where each road event stands in Deo's review (Deovandski, 2026-12-22:
## "like the other similar dropdowns have the yellow/green light so that I can
## track what is approved/reviewed"): yellow while it waits for his review,
## green once he approves it. Read from data/road_event_status.json, which he
## changes in a PR of his, as he does asset_status.json. Debug › Road events
## shows it as a light on every event and on each group, with the same LED as
## the mini-games' and the backgrounds' lights (GameStatus, AssetStatus).
##
##   RoadEventStatus.state("bandit_leftovers")   # "review" or "approved"

const PATH := "res://data/road_event_status.json"
const STATES := ["review", "approved"]

static var _data := {}


static func all() -> Dictionary:
	if _data.is_empty():
		var file := FileAccess.open(PATH, FileAccess.READ)
		var parsed: Variant = JSON.parse_string(file.get_as_text()) if file != null else null
		_data = parsed.get("events", {}) if typeof(parsed) == TYPE_DICTIONARY else {}
	return _data


## "approved" or "review" (anything not listed waits for review).
static func state(id: String) -> String:
	var s := str(all().get(id, "review"))
	return s if STATES.has(s) else "review"


static func is_approved(id: String) -> bool:
	return state(id) == "approved"


## "Approved" or "To review", translated.
static func name_of(s: String) -> String:
	return TranslationServer.translate("Approved") if s == "approved" else TranslationServer.translate("To review")


## The picker's light for event `id`: green approved, yellow to review.
static func light(id: String) -> Texture2D:
	return GameStatus.icon("ready" if is_approved(id) else "testing")


## A group's light: green once every event in `ids` is approved.
static func group_light(ids: Array) -> Texture2D:
	return GameStatus.icon("ready" if approved_count(ids) == ids.size() and not ids.is_empty() else "testing")


static func approved_count(ids: Array) -> int:
	return ids.filter(func(id): return is_approved(str(id))).size()
