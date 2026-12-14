extends SceneTree
## Sinoi's battery (issue #798): how full it is, its colours (green from 40%,
## yellow from 20%, red under 20%, flashing red under 10%, steady with
## Reduce flashing), and bars said as a share of the battery.

const SaveManagerScript := preload("res://scripts/autoload/save_manager.gd")

var _failures := 0


func _init() -> void:
	_test_fraction()
	_test_colours()
	_test_share()
	_test_control()
	_test_card()
	_test_device()
	if _failures == 0:
		print("BATTERY OK")
	quit(1 if _failures > 0 else 0)


func _save(energy: int) -> Dictionary:
	var save: Dictionary = SaveManagerScript.default_data()
	save.play["energy"] = energy
	save.play["bar_used"] = 0.0
	return save


func _test_fraction() -> void:
	var full := Skills.max_energy(_save(0))
	_check(is_equal_approx(Battery.fraction_of(_save(full)), 1.0), "full bars, a full battery")
	_check(Battery.fraction_of(_save(0)) == 0.0, "no bars, an empty battery")
	var half := _save(full / 2)
	_check(is_equal_approx(Battery.fraction_of(half), float(full / 2) / full), "half the bars, half the battery")
	# The bar in use counts by what's left of it.
	half.play["bar_used"] = 0.5
	_check(Battery.fraction_of(half) < float(full / 2) / full, "the bar in use drains the battery as it goes")
	var extra := _save(full + 2)
	_check(Battery.fraction_of(extra) == 1.0, "bars past full (a fine inn's extra) still show a full battery")
	_check(Battery.percent(0.004) == 1, "never 0% while some is left")


func _test_colours() -> void:
	_check(Battery.colour(1.0) == Battery.GREEN and Battery.colour(0.4) == Battery.GREEN, "green from 40%")
	_check(Battery.colour(0.39) == Battery.YELLOW and Battery.colour(0.2) == Battery.YELLOW, "yellow from 20% to 40%")
	_check(Battery.colour(0.19) == Battery.RED and Battery.colour(0.05) == Battery.RED, "red under 20%")
	AccessSettings.calm = false
	_check(Battery.flashing(0.09) and not Battery.flashing(0.1), "flashing under 10%")
	_check(not Battery.flashing(0.15), "red but steady from 10% to 20%")
	AccessSettings.calm = true
	_check(not Battery.flashing(0.05), "steady with Reduce flashing and motion")
	AccessSettings.calm = false


func _test_share() -> void:
	var save := _save(3)
	var full := Skills.max_energy(save)
	_check(Battery.share(full, save) == 100, "full energy is 100%")
	_check(Battery.share(1, save) == roundi(100.0 / full), "one bar is its share of the battery")
	_check(Battery.share(Travel.energy_per_circle(), save) > 0, "a circle of the road drains some battery")


func _test_control() -> void:
	var b := Battery.new()
	root.add_child(b)
	b.show_for(_save(2))
	var label: Label = null
	for c in b.get_children():
		if c is Label:
			label = c
	var pct := Battery.percent(Battery.fraction_of(_save(2)))
	_check(label != null and label.text == "%d%%" % pct, "the percentage beside it")
	_check(b.get_combined_minimum_size().x >= Battery.size_at(1).x, "room for the face and the battery")
	b.queue_free()


## The map's card (#804): in the yellow frame, no percentage, the size of a
## warning chip (#808); the fight screen's is twice that.
func _test_card() -> void:
	var b := Battery.new()
	b.card = true
	root.add_child(b)
	b.show_for(_save(3))
	_check(b.get_combined_minimum_size() == Battery.card_size(1), "the map's card is its card size (%s)" % str(Battery.card_size(1)))
	_check(Battery.card_size(1).x == Battery.chip_size(1).x, "as wide as the warning chips under it")
	_check(Battery.size_at(1).y > Battery.size_at(1).x * 0.7 and Battery.size_at(1, false).x > Battery.size_at(1, false).y, "Sinoi's stands up, the device's lies down (#836)")
	_check(Battery.card_size(Battery.CARD_PX) == Battery.card_size(1) * Battery.CARD_PX, "the fight screen's is twice that")
	var shown := 0
	for c in b.get_children():
		if c is Label and c.visible:
			shown += 1
	_check(shown == 0, "the card has no percentage beside it")
	b.queue_free()


## The device's battery (#804): hidden where the device doesn't say, no face.
func _test_device() -> void:
	var info := DeviceBattery.read()
	_check(info.is_empty() or (int(info.percent) >= 0 and int(info.percent) <= 100), "the device's battery is 0..100 or unknown")
	var b := Battery.new()
	root.add_child(b)
	b.show_device({})
	_check(not b.visible, "an unknown battery is hidden")
	b.show_device({"percent": 15, "charging": true})
	_check(b.visible and not b.face and is_equal_approx(b.fraction, 0.15) and b.charging, "the device's battery: its level, plugged in, no face")
	_check(b.get_combined_minimum_size().x < Battery.size_at(1).x + 30.0, "without the face it's narrower")
	b.queue_free()


func _check(ok: bool, what: String) -> void:
	if ok:
		print("  ok   ", what)
	else:
		_failures += 1
		print("  FAIL ", what)
