extends SceneTree
## Timing offset (issue #941): the tap test's measure, the setting kept on
## the device, and the rhythm and tap games judging a late tap that much
## earlier (never their drawing, never for the CPU, never a game not listed).
##   godot --headless --path game -s res://tests/test_timing_offset.gd

var _failures := 0


func _initialize() -> void:
	await process_frame
	AccessSettings.reset()
	_test_measure()
	_test_late()
	_test_grill_spit()
	_test_tap_tempo()
	_test_beat_notes()
	_test_shadow_taps()
	_test_words()
	_test_slider()
	AccessSettings.reset()
	print("TIMING OFFSET: %s (%d failures)" % ["OK" if _failures == 0 else "FAILED", _failures])
	quit(1 if _failures > 0 else 0)


func _beats(n: int) -> Array:
	var out := []
	for k in n:
		out.append(1.2 + k * 0.6)
	return out


func _test_measure() -> void:
	var beats := _beats(12)
	var taps := []
	for b in beats:
		taps.append(float(b) + 0.047)
	var r := TimingTestPanel.measure(beats, taps, 0.2)
	_check(bool(r.ok) and int(r.ms) == 50, "taps 47 ms late measure as 50 ms (got %s)" % r)
	taps.append(3.0 + 0.19)   # one stray tap, still within reach of a beat
	taps[0] = float(beats[0]) - 0.3   # and one too far off to count
	r = TimingTestPanel.measure(beats, taps, 0.2)
	_check(bool(r.ok) and int(r.ms) == 50, "the middle tap ignores strays (got %s)" % r)
	var early := []
	for b in beats:
		early.append(float(b) - 0.031)
	_check(int(TimingTestPanel.measure(beats, early, 0.2).ms) == -30, "early taps measure negative")
	_check(not bool(TimingTestPanel.measure(beats, [1.2, 1.8, 2.4], 0.2).ok), "too few taps: no result")
	var slow := []
	for b in beats:
		slow.append(float(b) + 0.19)
	var rules := AccessSettings.offset_rules()
	_check(int(TimingTestPanel.measure(beats, slow, 0.2).ms) <= int(rules.max), "a result stays in the setting's range")
	_check(AccessSettings.clamp_offset(900) == int(rules.max) and AccessSettings.clamp_offset(-900) == int(rules.min), "the setting is clamped")


func _test_late() -> void:
	_check(AccessSettings.late("beat_notes") == 0.0, "no offset by default")
	AccessSettings.timing_offset = 80
	_check(is_equal_approx(AccessSettings.late("beat_notes"), 0.08), "a listed game is judged 80 ms earlier")
	_check(AccessSettings.late("reel_spin") == 0.0, "a game whose timing isn't the skill isn't shifted")
	for ready in ["shake_rub", "slide_guide"]:
		_check(AccessSettings.late(ready) == 0.0, "a Ready game is never shifted (%s)" % ready)
	var games: Array = AccessSettings.offset_rules().get("games", [])
	for g in games:
		_check(FightCatalog.create(str(g), 120.0, {}, 0.5) != null, "listed game %s exists" % g)
	var mode := FightCatalog.create("tap_tempo", 120.0, {}, 0.5)
	_check(is_equal_approx(mode.late(), 0.08), "the mode reads it")
	var cpu := CpuPlayer.new(mode, 10.0, 1)
	_check(mode.by_cpu and mode.late() == 0.0, "the CPU plays without the offset")
	cpu = null
	AccessSettings.timing_offset = 0


## Grill Spit: a tap 80 ms after the beat is "Late" without the offset and a
## perfect turn with it.
func _test_grill_spit() -> void:
	for ms in [0, 80]:
		AccessSettings.timing_offset = ms
		var g := FightCatalog.create("grill_spit", 120.0, {}, 0.5)
		g.time = float(g.get("_next_beat")) + 0.08
		g.touch(0, Vector2(60, 60), true)
		var perfect := int(g.get("streak")) == 1
		_check(perfect == (ms == 80), "Grill Spit, a tap 80 ms late with offset %d: perfect %s" % [ms, perfect])
	AccessSettings.timing_offset = 0


## Tap Tempo: the window stays open the offset longer, so a tap just past it
## still lands.
func _test_tap_tempo() -> void:
	for ms in [0, 100]:
		AccessSettings.timing_offset = ms
		var t := FightCatalog.create("tap_tempo", 120.0, {}, 0.5)
		var good := t.num("good", 0.12)
		t.notes = [{"t": 1.0, "kind": 0, "done": false}]
		t.time = 1.0 + good + 0.05
		t.step(0.0, {})
		var open := not bool(t.notes[0].done) if not t.notes.is_empty() else false
		_check(open == (ms == 100), "Tap Tempo, the window %d ms after it would close, offset %d: open %s" % [roundi((good + 0.05) * 1000), ms, open])
	AccessSettings.timing_offset = 0


## Beat Notes: drawing keeps its clock, judging moves.
func _test_beat_notes() -> void:
	AccessSettings.timing_offset = 60
	var b := FightCatalog.create("beat_notes", 120.0, {}, 0.5)
	b.time = 5.0
	_check(is_equal_approx(b.call("_now") - b.call("_tap_now"), 0.06), "Beat Notes judges 60 ms earlier than it draws")
	AccessSettings.timing_offset = 0


## Shadow Taps: a tap is judged against where the shadows were.
func _test_shadow_taps() -> void:
	AccessSettings.timing_offset = 100
	var s := FightCatalog.create("shadow_taps", 120.0, {}, 0.5)
	var speed := s.num("speed", 60.0)
	_check(is_equal_approx(s.call("_back"), speed * 0.1), "the shadows are looked at 100 ms back")
	AccessSettings.timing_offset = 0
	_check(s.call("_back") == 0.0, "no offset, no shift")


## The slider saves once a drag is let go, and at every step of a controller
## or the arrow keys, which never drag (their offset used to be lost).
func _test_slider() -> void:
	var slider := HSlider.new()
	root.add_child(slider)   # out of the tree a slider tells nobody
	slider.min_value = -200
	slider.max_value = 200
	var saves := [0]
	SettingsPanel._when_set(slider, func(): saves[0] += 1)
	slider.value = 20
	_check(saves[0] == 1, "a step without a drag saves")
	slider.drag_started.emit()
	slider.value = 40
	slider.value = 60
	_check(saves[0] == 1, "a drag under way doesn't")
	slider.drag_ended.emit(true)
	_check(saves[0] == 2, "letting go does")
	slider.free()


func _test_words() -> void:
	_check(SettingsPanel.offset_text(40) == "+40 ms" and SettingsPanel.offset_text(-20) == "-20 ms" and SettingsPanel.offset_text(0) == "0 ms", "the setting's value reads +40 ms")
	_check(TimingTestPanel.describe(0) != TimingTestPanel.describe(30) and TimingTestPanel.describe(30) != TimingTestPanel.describe(-30), "the result says late, early or on the beat")


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: ", what)
