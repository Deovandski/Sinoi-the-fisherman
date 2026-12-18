extends SceneTree
## Net and line trips (issue #737): Throw the Cast Net (shadows inside the
## ring fill the meter, an empty net drains it, the widest spread that landed
## fish is kept for the haul) and Run the Line (pull left and right in turn,
## keepers up and the rest back, the kept ones counted, mistakes drain, a
## tangle at the hard end); and the line set at a spot: from a boat only, one
## a spot, ready from the next day for three days, then rotted.

const SaveManagerScript := preload("res://scripts/autoload/save_manager.gd")
const DT := 1.0 / 60.0

var _failures := 0


func _init() -> void:
	_test_cast_net()
	_test_cast_net_empty()
	_test_run_line()
	_test_run_line_mistakes()
	_test_run_line_pad()
	_test_line_days()
	_test_both_land_only()
	if _failures == 0:
		print("NET AND LINE OK")
	quit(1 if _failures > 0 else 0)


func _net(d := 0.0) -> FightMode:
	return FightCatalog.create("cast_net", 120.0, {"seed": 3}, d)


func _test_cast_net() -> void:
	var m := _net()
	var out := 0.0
	for i in 60 * 20:
		var input: Dictionary = m.autoplay(DT)
		for t in input.get("touches", []):
			out += m.touch(int(t[0]), t[1], bool(t[2]))
		out += m.step(DT, input.get("fingers", {}))
		if out >= 0.75:
			break
	_check(out >= 0.75, "a good throw and close fills the meter (%.2f)" % out)
	_check(float(m.best_spread) > 0.3, "and keeps the throw's spread (%.2f)" % float(m.best_spread))


func _test_cast_net_empty() -> void:
	var m := _net()
	# Throw it into an empty corner, far from the school, then close it.
	m.touch(0, Vector2(4, 4), true)
	for i in 60:
		m.step(DT, {0: Vector2(4, 4)})
	m.set("_school_at", Vector2(100, 100))
	m.touch(0, Vector2(4, 4), false)
	var out := 0.0
	for i in 200:
		out += m.step(DT, {})
		m.set("_school_at", Vector2(100, 100))
		if int(m.phase) == 3:   # open: close it
			out += m.touch(0, Vector2(4, 4), true)
			break
	_check(out < 0.0, "an empty net drains the meter (%.2f)" % out)
	_check(is_zero_approx(float(m.best_spread)), "and keeps no spread")


func _line(d := 0.0, hooks := [true, false, true]) -> FightMode:
	var m := FightCatalog.create("run_line", 120.0, {"seed": 3}, d)
	var h := []
	for keep in hooks:
		h.append({"keep": keep, "art": null})
	m.set("hooks", h)
	return m


## Taps left and right until a hook is up.
func _pull_up(m: FightMode) -> void:
	var way := -1
	for i in 20:
		if int(m.up) >= 0:
			return
		var at := Vector2(30 if way < 0 else 90, 100)
		m.touch(0, at, true)
		m.touch(0, at, false)
		way = -way


func _sort(m: FightMode, keep: bool) -> float:
	var at := Vector2(60, 60)
	m.touch(0, at, true)
	return m.touch(0, at + Vector2(0, -30 if keep else 30), false)


func _test_run_line() -> void:
	var m := _line()
	var out := 0.0
	for keep in [true, false, true]:
		_pull_up(m)
		_check(int(m.up) >= 0, "pulling left and right brings a hook up")
		out += _sort(m, keep)
	_check(bool(m.done) and out >= 1.0, "the last hook in: the line's in (%.2f)" % out)
	_check(m.kept == [0, 2], "the keepers kept, the rest thrown back (%s)" % str(m.kept))


func _test_run_line_mistakes() -> void:
	var m := _line(0.0, [false, true])
	_pull_up(m)
	var wrong := _sort(m, true)
	_check(wrong < 0.0 and (m.kept as Array).is_empty(), "keeping junk or a small fish drains the meter, and it isn't kept")
	_pull_up(m)
	_check(_sort(m, false) > 0.0 and (m.kept as Array).is_empty(), "throwing a keeper back loses it")
	var easy := _line(0.0)
	easy.touch(0, Vector2(30, 100), true)
	easy.touch(0, Vector2(30, 100), false)
	easy.touch(0, Vector2(30, 100), true)
	_check(is_zero_approx(easy.touch(0, Vector2(30, 100), false)), "easy: the same thumb twice does nothing")
	var hard := _line(1.0)
	hard.touch(0, Vector2(30, 100), true)
	hard.touch(0, Vector2(30, 100), false)
	hard.touch(0, Vector2(30, 100), true)
	_check(hard.touch(0, Vector2(30, 100), false) < 0.0, "hard: the same thumb twice tangles it")


func _test_run_line_pad() -> void:
	var m := _line(0.0, [true])
	for i in 6:
		m.pad_button(JOY_BUTTON_LEFT_SHOULDER if i % 2 == 0 else JOY_BUTTON_RIGHT_SHOULDER, true)
	_check(int(m.up) == 0, "L1 and R1 in turn pull it up")
	m.pad_axis(Vector2(0, -1))
	var out := m.step(DT, {})
	_check(bool(m.done) and m.kept == [0] and out >= 1.0, "the stick up keeps it")


func _test_line_days() -> void:
	var save := SaveManagerScript.default_data()
	save.play.day = 10
	var boat := {"place": "Sanbi", "spot": "sanbi_bay", "kind": "ocean"}
	var shore := {"place": "Sanbi", "spot": "sanbi_docks", "kind": "shore"}
	_check(not Lines.can_set(save, shore), "no line from the shore")
	_check(Lines.can_set(save, boat), "a line from a boat")
	Lines.set_here(save, boat)
	_check(not Lines.can_set(save, boat), "one line a spot")
	_check(Lines.status(save, boat) == Lines.WAITING, "the same day it waits")
	for d in [11, 12, 13]:
		save.play.day = d
		_check(Lines.status(save, boat) == Lines.READY, "ready on day %d" % d)
	save.play.day = 14
	_check(Lines.status(save, boat) == Lines.ROTTED, "after three days the catch has rotted")
	Lines.clear(save, boat)
	_check(Lines.status(save, boat) == Lines.NONE and Lines.can_set(save, boat), "run: gone, and another can be set")


func _test_both_land_only() -> void:
	for id in ["cast_net", "run_line"]:
		_check(FightCatalog.land_only(id) and not FightCatalog.entries().any(func(e): return e.id == id), "%s is a trip's own action, not a fish game" % id)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		printerr("FAIL: " + what)
