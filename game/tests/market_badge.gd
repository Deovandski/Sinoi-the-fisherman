extends Node
## The market's Hash Sanbi badge and the first sale's glow (issue #880). Run
## with the autoloads on:
##   godot --headless --path game res://tests/market_badge.tscn
## and look for MARKET BADGE OK.
## - the fishmonger's pin shows the little Hash Sanbi only at a market that
##   buys Hash fish, and only while Sinoi carries one;
## - while the first step "Sell a fish" is open the Fishmonger glows, and
##   once he has sold one it doesn't.

const SaveManagerScript := preload("res://scripts/autoload/save_manager.gd")

var _failures := 0
var _keep: Dictionary


func _ready() -> void:
	await get_tree().process_frame
	_keep = SaveManager.data
	await _test_badge()
	await _test_glow()
	SaveManager.data = _keep
	if _failures == 0:
		print("MARKET BADGE OK")
	get_tree().quit(1 if _failures > 0 else 0)


func _fresh() -> Dictionary:
	var save: Dictionary = SaveManagerScript.default_data()
	Trip.begin_game(save)
	save.play.intro_seen = true
	return save


func _carry_hash(save: Dictionary) -> void:
	var bag := Backpack.from_dict(save.play.backpack)
	bag.add_to_hand("hash_sanbi", 0, {"fish": "hash_sanbi", "quality": 0, "size_cm": 40.0})
	save.play.backpack = bag.to_dict()


## The fishmonger's pin at a town.
func _fishmonger(at: String) -> Dictionary:
	SaveManager.data.location = at
	var pins := CityPoints.everywhere(SaveManager.data, at).filter(func(p): return CityPoints.offers(p, "fishmonger"))
	return pins[0] if not pins.is_empty() else {}


func _has_badge(pin: Dictionary) -> bool:
	return bool(pin.get("badge", false))


func _glows(pin: Dictionary) -> bool:
	return bool(pin.get("glow", false))


func _test_badge() -> void:
	var save := _fresh()
	SaveManager.data = save
	_check(Market.wants_hash("Sanbi"), "Sanbi's market buys Hash fish")
	var b := _fishmonger("Sanbi")
	_check(not b.is_empty() and not _has_badge(b), "no Hash fish carried: no badge")
	_carry_hash(save)
	_check(Market.carries_hash(save), "a Hash Sanbi in the hand counts as carried")
	b = _fishmonger("Sanbi")
	_check(_has_badge(b), "carrying one at a market that buys them: the Hash Sanbi badge")
	var other := ""
	for p in Travel.places():
		if Market.has_market(str(p.id)) and not Market.wants_hash(str(p.id)):
			other = str(p.id)
			break
	_check(other != "", "a market that doesn't buy Hash fish (%s)" % other)
	if other != "":
		b = _fishmonger(other)
		_check(not _has_badge(b), "there, no badge even while carrying one")
	

func _test_glow() -> void:
	var save := _fresh()
	SaveManager.data = save
	_check(IntroQuests.open(save, "sell"), "a new game: Sell a fish is open")
	var b := _fishmonger("Sanbi")
	_check(not _glows(b), "not while Go fishing glows (#885)")
	save.play.guide = FirstCatch.DONE
	b = _fishmonger("Sanbi")
	_check(_glows(b), "so the Fishmonger glows")
	Achievements.count(save, "fish_sold")
	_check(not IntroQuests.open(save, "sell"), "sold one: the step is done")
	b = _fishmonger("Sanbi")
	_check(not _glows(b), "and the Fishmonger stops glowing")


func _check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		_failures += 1
