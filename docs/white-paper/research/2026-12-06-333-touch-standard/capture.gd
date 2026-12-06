extends Node
## The capture script behind the #333 options page (Deovandski and Claude,
## 2026-12-06): renders the proposed intro
## card (helper | divider | CPU-played preview) and the in-game touch
## feedback, as pictures, written for the game at commit 703d09c (it reads
## some modes' insides, so later code may not run it unchanged). To run it,
## copy it into game/tests/ as a scene's script and run that scene under
## xvfb-run at a 804 x 1792 window; pictures go to /tmp/spike/out/.

const OUT := "/tmp/spike/out/"
const DT := 1.0 / 30.0
const SKIN := Color("e8b796")
const SKIN_DARK := Color("b86f50")
const NAIL := Color("f6d6bd")
const LINE := Color("3e2731")
const GREEN := Color("06d6a0")
const RED := Color("ef476f")
const GOLD := Color("ffd166")

var stage: FightStage
var overlay: Control
var job := {}
var preview_mode: FightMode
var preview_fingers := {}
var preview_t := 0.0
var helper_t := 0.0


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	get_window().size = Vector2i(804, 1792)
	await get_tree().process_frame
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	get_tree().root.add_child(root)
	var bg := ColorRect.new()
	bg.color = Color("10202c")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	stage = FightStage.new()
	stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(stage)
	overlay = Control.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.draw.connect(_draw_overlay)
	root.add_child(overlay)
	await get_tree().process_frame

	# 1. Intro cards, animated (the CPU plays the preview).
	for spec in [["beat_notes", "tap", 0.3], ["deep_drop", "slide", 3.0], ["slide_guide", "follow", 0.5], ["shadow_taps", "tap", 2.0], ["river_run", "swipe", 2.0], ["leap_hold", "hold", 1.5]]:
		await _intro(spec[0], spec[1], spec[2])
	# 2. In-game feedback mocks.
	await _feedback("slide_guide", "follow_off", 2.0)
	await _feedback("slide_guide", "follow_on", 2.0)
	await _feedback("deep_drop", "slide_off", 3.0)
	await _feedback("beat_notes", "tap", 2.2)
	print("FLOW done")
	get_tree().quit()


# --- Intro card ---------------------------------------------------------------

func _intro(id: String, kind: String, warm: float) -> void:
	stage.play(FightCatalog.create(id, stage.pad_side(), {"seed": 7}, 0.3))
	stage.held = true
	job = {"type": "intro", "id": id, "kind": kind, "warm": warm}
	_restart_preview(id, warm)
	helper_t = 0.0
	for f in 75:
		_step_preview(DT)
		helper_t += DT
		preview_t += DT
		if preview_t > 2.5:
			_restart_preview(id, warm)
		overlay.queue_redraw()
		await RenderingServer.frame_post_draw
		if f % 3 == 0:
			var img := get_tree().root.get_texture().get_image()
			var card := _card_rect()
			img = img.get_region(Rect2i(Vector2i(card.position * 4.0) - Vector2i(8, 8), Vector2i(card.size * 4.0) + Vector2i(16, 16)))
			img.save_png(OUT + "intro_%s_%03d.png" % [id, f / 3])
	var full := get_tree().root.get_texture().get_image()
	full.save_png(OUT + "intro_%s_full.png" % id)


func _restart_preview(id: String, warm: float) -> void:
	preview_t = 0.0
	preview_fingers = {}
	# Option A: the preview's own pad at its own size, drawn at 1x.
	preview_mode = FightCatalog.create(id, _preview_rect().size.x, {"seed": 7}, 0.3)
	var t := 0.0
	while t < warm:
		_step_preview(DT)
		t += DT


func _cpu(mode: FightMode, delta: float) -> Dictionary:
	if mode.has_autoplay():
		var input: Dictionary = mode.autoplay(delta)
		for t in input.get("touches", []):
			if t[2]:
				preview_fingers[t[0]] = t[1]
			else:
				preview_fingers.erase(t[0])
			mode.touch(t[0], t[1], t[2])
		if input.has("fingers"):
			preview_fingers = (input.fingers as Dictionary).duplicate()
	elif mode.has_method("target"):
		preview_fingers = {0: mode.call("target")}
	elif mode.id == "beat_notes":
		_beat_cpu(mode)
	return preview_fingers


## A stand-in CPU for Beat Notes (it has no autoplay yet): tap each note on time.
func _beat_cpu(mode: FightMode) -> void:
	var now: float = mode.call("_now")
	for n in mode.get("notes"):
		if n.state == "wait" and n.kind == "tap" and absf(now - n.t) < DT:
			mode.touch(0, n.pos, true)
			preview_fingers = {0: n.pos}
			job["tap_at"] = helper_t
			return
	if preview_fingers.has(0) and helper_t - float(job.get("tap_at", 0.0)) > 0.12:
		mode.touch(0, preview_fingers[0], false)
		preview_fingers.erase(0)


func _step_preview(delta: float) -> void:
	_cpu(preview_mode, delta)
	preview_mode.step(delta, preview_fingers)
	preview_mode.sounds.clear()


func _card_rect() -> Rect2:
	return stage.box_rect().grow(-6.0)


func _preview_rect() -> Rect2:
	var card := _card_rect()
	var left := 44.0
	var s := minf(card.size.x - left - 8.0, card.size.y - 30.0)
	return Rect2(Vector2(card.position.x + left + 4.0, card.position.y + 18.0), Vector2(s, s))


# --- Feedback mocks ------------------------------------------------------------

func _feedback(id: String, kind: String, warm: float) -> void:
	var mode := FightCatalog.create(id, stage.pad_side(), {"seed": 7}, 0.3)
	stage.play(mode)
	preview_fingers = {}
	var t := 0.0
	while t < warm:
		_cpu(mode, DT)
		mode.step(DT, preview_fingers)
		mode.sounds.clear()
		t += DT
	stage.held = true
	job = {"type": "feedback", "kind": kind, "mode": mode}
	overlay.queue_redraw()
	for i in 3:
		await RenderingServer.frame_post_draw
	get_tree().root.get_texture().get_image().save_png(OUT + "fb_%s.png" % kind)


# --- Drawing ---------------------------------------------------------------------

func _draw_overlay() -> void:
	if job.is_empty():
		return
	if job.type == "intro":
		_draw_intro()
	else:
		_draw_feedback()


func _draw_intro() -> void:
	var card := _card_rect()
	overlay.draw_rect(card, Color(0.04, 0.09, 0.14, 0.97))
	overlay.draw_rect(card, GOLD, false, 1.0)
	var name := str(FightCatalog.entry(job.id).get("name", ""))
	FightMode.text(overlay, Vector2(card.get_center().x, card.position.y + 9.0), name, GOLD, 9)
	# Left: the touch helper, looping.
	var left := Rect2(card.position + Vector2(2, 18), Vector2(40, card.size.y - 30))
	_draw_helper(left, job.kind, helper_t)
	# The divider.
	overlay.draw_line(Vector2(left.end.x + 1.5, left.position.y + 4), Vector2(left.end.x + 1.5, left.end.y - 4), Color("3d6680"), 1.0)
	# Right: the CPU playing the mode, with its finger.
	var pr := _preview_rect()
	overlay.draw_rect(pr, Color("1b3a4b"))
	overlay.draw_set_transform(pr.position)
	preview_mode.draw_pad(overlay, true)
	overlay.draw_set_transform(Vector2.ZERO)
	overlay.draw_rect(pr, Color("6fa3c0"), false, 1.0)
	var gap := FightCatalog.gap(job.id) * pr.size.x / stage.pad_side()
	for k in preview_fingers:
		var at: Vector2 = pr.position + preview_fingers[k]
		if gap > 0.0:
			overlay.draw_line(at + Vector2(0, 4), at + Vector2(0, gap), Color(GREEN, 0.9), 2.0)
			FightMode.ring(overlay, at, 4.0, GREEN, 2.0)
			_finger(overlay, at + Vector2(0, gap), false)
		else:
			_finger(overlay, at, true)
	# The start bar (no words).
	var bar := Rect2(card.position.x + 8.0, card.end.y - 7.0, card.size.x - 16.0, 3.0)
	overlay.draw_rect(bar, Color("243447"))
	overlay.draw_rect(Rect2(bar.position, Vector2(bar.size.x * fmod(helper_t / 2.5, 1.0), bar.size.y)), Color("feae34"))
	# Under the box, a pulsing finger shows where to touch to start.
	var box := stage.box_rect()
	var band_y := box.end.y + (20.0 if FightCatalog.gap(job.id) > 0.0 else -40.0)
	var pulse := 0.5 + 0.5 * sin(helper_t * TAU * 1.2)
	_finger(overlay, Vector2(box.get_center().x, band_y), pulse > 0.5)


## The helper: the same small looping picture for every mode of a kind.
func _draw_helper(r: Rect2, kind: String, t: float) -> void:
	var c := r.get_center() + Vector2(0, -8)
	var loop := fmod(t, 1.6) / 1.6
	match kind:
		"tap":
			FightMode.ring(overlay, c, 7.0, Color(1, 1, 1, 0.8), 1.0)
			_corner_arrows(overlay, c, 7.0, GOLD)
			var down := loop > 0.4 and loop < 0.6
			if down:
				FightMode.ring(overlay, c, 10.0 + (loop - 0.4) * 30.0, Color(GOLD, 0.6), 1.0)
			_finger(overlay, c + Vector2(0, 0 if down else 6), down)
		"slide":
			var x := sin(loop * TAU) * 12.0
			overlay.draw_line(c + Vector2(-16, 0), c + Vector2(16, 0), Color(1, 1, 1, 0.25), 1.0)
			for s in [-1.0, 1.0]:
				var tip := c + Vector2(s * 18.0, 0)
				_arrow_head(overlay, tip, Vector2(s, 0), Color(GOLD, 0.8))
			FightMode.ring(overlay, c + Vector2(x, 0), 9.0, Color(1, 1, 1, 0.7), 2.0)
			_finger(overlay, c + Vector2(x, 0), true)
		"follow":
			var p := c + Vector2(sin(loop * TAU) * 10.0, -14.0 + cos(loop * TAU) * 5.0)
			FightMode.ring(overlay, p, 6.0, GOLD, 1.0)
			overlay.draw_line(p + Vector2(0, 4), p + Vector2(0, 26), Color(GREEN, 0.9), 2.0)
			FightMode.ring(overlay, p, 3.5, GREEN, 2.0)
			_finger(overlay, p + Vector2(0, 26), false)
		"swipe":
			var u := clampf(loop * 1.6, 0.0, 1.0)
			var from := c + Vector2(-14, 0)
			var to := c + Vector2(14, 0)
			var at := from.lerp(to, u)
			for k in 5:
				var tail := from.lerp(to, maxf(0.0, u - k * 0.08))
				overlay.draw_circle(tail, 2.5 - k * 0.4, Color(GOLD, 0.6 - k * 0.1))
			_arrow_head(overlay, to + Vector2(5, 0), Vector2(1, 0), GOLD)
			_finger(overlay, at, u < 1.0)
		"hold":
			var held := loop < 0.75
			if held:
				FightMode.progress_arc(overlay, c, 9.0, loop / 0.75, GOLD, 2.0)
			FightMode.ring(overlay, c, 9.0, Color(1, 1, 1, 0.3), 1.0)
			_finger(overlay, c + Vector2(0, 0 if held else 6), held)


## Four arrows at the corners of a tap target, pointing in at its centre.
func _corner_arrows(canvas: CanvasItem, at: Vector2, r: float, color: Color) -> void:
	for d in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		var dir: Vector2 = -d.normalized()
		var tip: Vector2 = at - dir * (r + 2.0)
		var tail: Vector2 = tip - dir * 5.0
		canvas.draw_line(tail, tip, color, 1.0)
		_arrow_head(canvas, tip, dir, color)


func _arrow_head(canvas: CanvasItem, tip: Vector2, dir: Vector2, color: Color) -> void:
	var side := dir.orthogonal()
	canvas.draw_colored_polygon(PackedVector2Array([tip + dir, tip - dir * 3.0 + side * 2.5, tip - dir * 3.0 - side * 2.5]), color)


## A pixel finger whose tip is at `tip`, pointing up.
func _finger(canvas: CanvasItem, tip: Vector2, pressed: bool) -> void:
	tip = tip.round()
	var w := 7.0
	var body := Rect2(tip + Vector2(-w / 2.0, 0), Vector2(w, 16))
	canvas.draw_rect(body.grow(1.0), LINE)
	canvas.draw_rect(body, SKIN)
	canvas.draw_rect(Rect2(body.position + Vector2(1, 1), Vector2(w - 2, 4)), NAIL)
	canvas.draw_rect(Rect2(body.position + Vector2(0, 9), Vector2(w, 1)), SKIN_DARK)
	# The rest of the hand below it.
	var palm := Rect2(tip + Vector2(-w / 2.0 - 3.0, 15), Vector2(w + 9.0, 8))
	canvas.draw_rect(palm.grow(1.0), LINE)
	canvas.draw_rect(palm, SKIN)
	canvas.draw_rect(Rect2(palm.position + Vector2(w + 3.0, 0), Vector2(1, 5)), SKIN_DARK)
	if pressed:
		FightMode.ring(canvas, tip, 4.0, Color(1, 1, 1, 0.8), 1.0)


func _draw_feedback() -> void:
	var box := stage.box_rect()
	var mode: FightMode = job.mode
	var origin := box.position
	match job.kind:
		"follow_off", "follow_on":
			var target: Vector2 = origin + mode.call("target")
			var cursor := target + (Vector2(22, 14) if job.kind == "follow_off" else Vector2(2, 1))
			var finger := cursor + Vector2(0, FightCatalog.gap(mode.id))
			var on: bool = job.kind == "follow_on"
			var col := GREEN if on else RED
			overlay.draw_line(cursor + Vector2(0, 6), finger, col, 3.0)
			FightMode.ring(overlay, cursor, 6.0, col, 2.0)
			if not on:
				var dir := (target - cursor).normalized()
				overlay.draw_line(cursor, cursor + dir * 3.0, col, 1.0)
				_arrow_head(overlay, cursor + dir * 5.0, dir, col)
				# Off the target: the line is dashed too, so it's not colour alone.
			else:
				overlay.draw_line(cursor + Vector2(-2, 0), cursor + Vector2(-0.5, 1.5), col, 1.0)
				overlay.draw_line(cursor + Vector2(-0.5, 1.5), cursor + Vector2(2.5, -2), col, 1.0)
			_finger(overlay, finger, false)
		"slide_off":
			var input: Dictionary = mode.autoplay(DT)
			var want: Vector2 = origin + (input.get("fingers", {0: Vector2(60, 100)}) as Dictionary).values()[0]
			var finger := want + Vector2(-34, 0)
			FightMode.ring(overlay, finger, 14.0, RED, 2.0)
			var dir := (want - finger).normalized()
			_arrow_head(overlay, finger + dir * 12.0, dir, RED)
			FightMode.ring(overlay, want, 4.0, Color(1, 1, 1, 0.5), 1.0)
			_finger(overlay, finger, true)
		"tap":
			var now: float = mode.call("_now")
			var shown := 0
			for n in mode.get("notes"):
				if n.state == "wait" and n.t > now - 0.1 and shown < 2:
					_corner_arrows(overlay, origin + n.pos, 10.0 + 3.0, GOLD if shown == 0 else Color(GOLD, 0.4))
					shown += 1
