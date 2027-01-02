class_name FightLayout
## Where the fishing scene and the fight box go (issues #552, #558): one
## source for every screen that shows both (the trip, Debug › Fish games, the
## touch test).
##
## Landscape (Deovandski's mock, #552): three columns. The fight box dead
## centre at the stage's full height (FightStage.beside); Sinoi and the scene
## on the left, about a third of the way across; the right column for what
## the screen puts there (the trip's Time Keeper). Portrait (phones): the
## stage under the scene, as before.
##
## The same in Arabic: the scene's art faces right, so Sinoi casts towards the
## box. The stage is centred, so mirroring changes nothing; a `sky` (the
## weather) is set as if on the other side, so it stays over the scene.
##
##   resized.connect(func(): FightLayout.fit(self, _stage, _scene, STAGE_TOP))
##
## Returns the scene's column width (0 in portrait).


## Where the stage starts on a screen with rows of its own at the top (the
## Debug test screens, issue #686): `top` in portrait, where the box sits at
## the bottom, and in landscape just under the lowest visible row in `rows`
## (children of `host`), so the meter and the box's header are never covered.
static func top_under(host: Control, rows: Array, top: float) -> float:
	if not ScreenFit.landscape(host.size):
		return top
	var y := top
	for r in rows:
		var c := r as Control
		if c != null and is_instance_valid(c) and c.visible:
			y = maxf(y, ceilf(c.position.y + c.size.y + 2.0))
	return y


## Lays out `stage` and `scene` in `host` (`top` is where they start) and, if
## given, keeps `sky` (the weather) over the whole width.
static func fit(host: Control, stage: FightStage, scene: FishingScene, top: float, sky: Control = null) -> float:
	if stage == null or scene == null:
		return 0.0
	var size := host.size
	var wide := ScreenFit.landscape(size)
	var stage_w := 0.0
	if wide:
		# As wide as the box the height allows, plus its margins (FightStage._layout).
		var side := floorf(size.y - top - FightStage.MIDDLE - FightCatalog.box_gap() - 8.0)
		stage_w = minf(side + 16.0 + stage.strip_room(side), floorf(size.x * 0.6))
	var left_w := floorf((size.x - stage_w) / 2.0) if wide else 0.0
	if wide:
		stage.set_anchor_and_offset(SIDE_LEFT, 0.5, -floorf(stage_w / 2.0))
		stage.set_anchor_and_offset(SIDE_RIGHT, 0.5, ceilf(stage_w / 2.0))
	else:
		stage.set_anchor_and_offset(SIDE_LEFT, 0.0, 0.0)
		stage.set_anchor_and_offset(SIDE_RIGHT, 1.0, 0.0)
	if sky != null:
		# The whole width: the scenery runs behind the box and the watch too, so
		# weather kept to the scene's column showed as a strip on the left
		# (#779). The box and the watch are drawn over it.
		sky.offset_left = 0.0
		sky.offset_right = 0.0
	stage.beside = wide
	# Never nearer the edge than in portrait (stand_x 36), so the energy bar
	# drawn 30 px left of his feet stays on screen in a narrow column (#672).
	scene.sinoi_x = maxf(floorf(left_w * 0.36), 36.0) if wide else -1.0
	scene.stand_at = (top + (size.y - top) * 0.62) if wide else -1.0
	scene.queue_redraw()
	return left_w
