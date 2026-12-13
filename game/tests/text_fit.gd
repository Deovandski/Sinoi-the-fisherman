extends Node
## Text fits, in every language (issue #346). Opens every screen, and the
## pop-ups on them, at the narrowest phone width (180 wide, the game's base
## size) in each language, and fails if any text:
## - runs past the screen's edge (OFFSCREEN);
## - is a one-line label wider than its box (CUT);
## - is cut on purpose (CLIP: clip_text) or ends in "..." (ELLIPSIS).
## Each problem names the language, the screen and the text. Headless:
##   godot --headless --path game res://tests/text_fit.tscn               # all 15
##   godot --headless --path game res://tests/text_fit.tscn -- pt de ar   # some
## Prints TEXT FIT OK and exits 0, or lists the problems and exits 1.
## The kinds of text that pass are in UiParts (Paragraph, Line, Button).

const FRAMES := 4

var _problems := 0
var _seen := {}


func _ready() -> void:
	# The narrowest phone: exactly the base size, 180 wide (ScreenFitter only
	# ever makes the view wider).
	var fitter := get_node_or_null("/root/ScreenFitter")
	if fitter != null:
		fitter.process_mode = Node.PROCESS_MODE_DISABLED
		if get_tree().root.size_changed.is_connected(fitter.fit):
			get_tree().root.size_changed.disconnect(fitter.fit)
	# `size=426x240` checks a landscape view instead (issue #552: the Steam
	# Deck at 3x is 426 x 266, a 1280 x 720 window 426 x 240).
	var want := ScreenFit.BASE
	var codes: Array = []
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("size="):
			var parts: PackedStringArray = arg.substr(5).split("x")
			want = Vector2i(int(parts[0]), int(parts[1]))
		elif arg == "large":
			AccessSettings.large_text = true   # Larger text (#610): `-- large`
		else:
			codes.append(arg)
	get_tree().root.content_scale_size = want
	get_tree().root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	await get_tree().process_frame
	if codes.is_empty():
		codes = Languages.LIST.keys()
	var sm := get_node("/root/SaveManager")
	sm.save_path = "user://text_fit_save.json"   # never touch a real save
	var scenes: Array[String] = []
	for f in ResourceLoader.list_directory("res://scenes"):
		if f.ends_with(".tscn"):
			scenes.append(f.get_basename())
	scenes.sort()
	var view := get_viewport().get_visible_rect().size
	print("TEXT FIT at %d x %d, %d screens, languages %s" % [view.x, view.y, scenes.size(), " ".join(codes)])
	for code in codes:
		_made_up_save(sm, str(code))
		for name in scenes:
			await _screen(str(code), name)
	if _problems > 0:
		print("TEXT FIT FAILED: %d problems" % _problems)
		get_tree().quit(1)
	else:
		print("TEXT FIT OK %d languages" % codes.size())
		get_tree().quit(0)


## A save with a bit of everything, so lists aren't empty (never written).
func _made_up_save(sm: Node, code: String) -> void:
	sm.data = sm.default_data()
	var save: Dictionary = sm.data
	save.settings["language"] = code
	Languages.apply()
	save.play.intro_seen = true
	save.pearls = 182
	save.location = "Sanbi"
	save.play.day = 11
	save.play.energy = 7
	var fish := ["magatum", "sanbi", "karkoi", "bagnazu", "sanbi", "hash_sanbi"]
	var n := 0
	for d in [1, 2, 4, 5, 7, 8, 10]:
		for i in (d % 3) + 1:
			var id: String = fish[n % fish.size()]
			n += 1
			var entry := {"fish": id, "pearls": 6 + (n * 7) % 20, "quality": n % 3, "size_cm": 30.0 + n * 3.0, "streak": 0, "caught_at": "2026-12-%02dT%02d:%02d:00" % [1 + d / 4, 9 + i, (n * 13) % 60], "day": d, "place": "Sanbi", "night": id.begins_with("hash_")}
			save.catches.append(entry)
			Journal.record(save.journal, entry)
	# Balls stored with Forway, on their way, waiting elsewhere, and the
	# stranger's blood contracts (issue #270), so the embassy shows them all.
	save.play.bank = {"stored": 15230.0, "out": [{"amount": 120, "place": "Sanbi", "ready": 13}, {"amount": 75, "place": "Sanbi", "ready": 11}, {"amount": 40, "place": "Deltacross", "ready": 12}],
		"lent": [{"amount": 18, "due": 14, "pays": false}], "back": [54], "broken": []}
	# Hearts with every kind of hint on the Merchants page (issue #462).
	save.play.hearts = {"Sanbi": 750, "Forway": 230, "Deltacross": 1000, "Freeish": 195, "Endlessfog": 420, "Triangle": 15}
	# Every recipe known, cut bait and the gel on (crafting, issue #351).
	for r in Crafting.recipes():
		for item in (r.from as Dictionary):
			if not (Crafting.seen(save) as Array).has(str(item)):
				Crafting.seen(save).append(str(item))
	save.play.crafted = {"bait": 2, "gel": true}
	Trip.start(save, "Sanbi", {"kind": "shore", "spot": "sanbi_docks"})


func _screen(code: String, name: String) -> void:
	var s: Node = load("res://scenes/%s.tscn" % name).instantiate()
	get_tree().root.add_child(s)
	get_tree().current_scene = s
	await _frames()
	var target: Node = s if is_instance_valid(s) else get_tree().current_scene
	if target != null and is_instance_valid(target):
		_check(code, name, target)
		await _popups(code, name, target)
	for n in get_tree().root.get_children():
		if n != self and n.get_parent() == get_tree().root and not _is_autoload(n):
			n.queue_free()
	await get_tree().process_frame


## The pop-ups each screen opens.
func _popups(code: String, name: String, screen: Node) -> void:
	var save: Dictionary = SaveManager.data
	match name:
		"debug":
			# Each group's options (issue #564: the list shows only the groups).
			for g in screen.GROUPS:
				screen.show_group(g)
				await _frames()
				_check(code, "debug › " + str(g), screen)
			screen.show_group("")
		"main":
			await _popup(code, "main › Settings", SettingsPanel.show_for(screen))
			# Each Settings group (#608: the list shows only the groups).
			for g in SettingsPanel.GROUPS:
				if g == "controls":
					continue   # its own panel, below
				var sp := SettingsPanel.show_for(screen)
				sp.show_group(g)
				await _popup(code, "main › Settings › " + str(g), sp)
			await _popup(code, "main › Money", MoneyInfo.show_for(screen, 18273))
			await _popup(code, "main › Report issue", ReportPanel.show_for(screen))   # issue #475
			await _popup(code, "main › Controls", ControlsPanel.show_for(screen))   # issue #528
			await _popup(code, "main › Report issue after a crash", ReportPanel.show_for(screen, true))
			screen.call("_older_save_notice")   # issue #514
			await _frames()
			_check(code, "main › an older save's notice", screen)
			for d in screen.get_children():
				if d is CatchDialog:
					d.queue_free()
			await get_tree().process_frame
			var cards := {
				"money": Explainers.money(), "energy": Explainers.energy(), "backpack": Explainers.backpack(),
				"date": Explainers.date(), "today": Explainers.today(save), "where": Explainers.where(), "when": Explainers.when(),
				"go fishing": Explainers.go_fishing(), "travel": Explainers.travel(), "road": Explainers.road(),
				"all fish": Explainers.all_fish(), "deal": Explainers.deal(), "help box": Explainers.help_box(),
				"danger": Explainers.danger(save), "level": Explainers.level(save),
				"season": Explainers.season(save), "weather": Explainers.weather(save),
				"forway card": ForwayCard.explain(save),   # issue #476
				"shiny fish": Explainers.fish(save, "Forway", {"item": "sabala_young_shiny", "data": {"fish": "sabala", "young": true, "shiny": true, "quality": 2, "size_cm": 18.0, "value": 9}}),   # issue #360
			}
			for card in cards:
				await _popup(code, "explain › " + card, ExplainDialog.show_for(screen, cards[card]))
			for e in FishCatalog.entries():
				await _popup(code, "fish › " + str(e.get("id", "")), FishPopup.show_for(screen, str(e.get("id", "")), {"save": save, "place": "Sanbi"}))
		"journal":
			# The Merchants page: its map and hint chips (issue #462).
			if screen.has_method("_fill_merchants"):
				screen.set("_page", 1)
				screen.call("_fill")
				await _frames()
				_check(code, "journal › Merchants", screen)
		"embassy":
			# Each tile's pop-up (issue #495); then Forway's notice, then the
			# debt called in (issue #327): the flagged badge and only the
			# loan. The save comes back after.
			if screen.has_method("_build"):
				var keep: Dictionary = save.duplicate(true)
				for kind in ["loan", "store", "bounties", "junk"]:
					await _embassy_panel(code, screen, kind, "embassy › " + kind)
				Loans.loans(save).forway = {"owed": 480.0, "since_day": 1, "borrowed": 200.0, "last_paid": 1, "warned_day": 6}
				screen.call("_build")
				await _frames()
				_check(code, "embassy › Forway's notice", screen)
				await _embassy_panel(code, screen, "loan", "embassy › loan › Forway's notice")
				ForwayDebt.call_in(save)
				Loans.loans(save).forway.owed = 4870.0
				screen.call("_build")
				await _frames()
				_check(code, "embassy › debt called in", screen)
				await _embassy_panel(code, screen, "loan", "embassy › loan › debt called in")
				SaveManager.data = keep
		"inn":
			# Away from home, with the lore's names and their levels (issue
			# #360): Freeish has the longest, and all four tiers.
			if screen.has_method("_build"):
				var was := str(save.location)
				save.location = "Freeish"
				var box: Node = screen.get("_box")
				for c in box.get_children():
					c.queue_free()
				screen.call("_build")
				await _frames()
				_check(code, "inn › Freeish", screen)
				save.location = was
			# The craft bench (issue #351), with the longest result line.
			var bench := CraftPanel.open(screen, TranslationServer.translate("At the inn."))
			await _frames()
			bench.set("_note", CraftPanel.result_words(Crafting.recipe("rakuja_gel"), {"won": true, "quality": 3, "value": 8, "packed": true}) + " " + CraftPanel.result_words(Crafting.recipe("white_ink"), {"won": true, "quality": 2, "value": 11, "packed": false}))
			bench.set("_note_value", 11)
			bench.call("_build")
			await _popup(code, "inn › Craft", bench)
			# Nothing known yet: every recipe greyed out, with why.
			var seen_before: Array = (save.play.craft_seen as Array).duplicate()
			save.play.craft_seen = []
			await _popup(code, "inn › Craft, nothing known", CraftPanel.open(screen, TranslationServer.translate("At the inn.")))
			save.play.craft_seen = seen_before
		"boat_chart":
			# The chart with the most zones and the longest names: Triangle,
			# Otherside Strait picked, so its lore line shows (issue #432).
			BoatChart.place = "Triangle"
			Waters.pick_zone(save, "Triangle", "S6")
			var chart: Node = load(BoatChart.SCENE).instantiate()
			get_tree().root.add_child(chart)
			await _frames()
			_check(code, "boat_chart › Triangle", chart)
			chart.queue_free()
			BoatChart.place = ""
		"road_test":
			# The grill's card by a fire (issue #430).
			if screen.has_method("grill"):
				screen.call("grill")
				await _frames()
				_check(code, "road_test › By the fire", screen)
		"trip":
			# The Time Keeper's panel by day and by night, and the sunset card (issue #467).
			for m in [630.0, 1290.0]:
				await _popup(code, "trip › Time Keeper %d" % int(m), OverlayPanel.open(TimeKeeperPanel.new(m), screen))
			if screen.has_method("_toast"):
				screen.call("_toast", TranslationServer.translate("Sunset"), "%s · %s" % [TranslationServer.translate("Monnalow"), TranslationServer.translate("Nighttime")])
				await _frames()
				_check(code, "trip › sunset card", screen)
				# What he carries going to use by itself (issue #508).
				screen.call("_toast", TranslationServer.translate("Rakuja Gel"), TranslationServer.translate("On the reel: snow won't make fights harder this trip."))
				await _frames()
				_check(code, "trip › Rakuja gel card", screen)
				screen.call("_toast", TranslationServer.translate("Cut Bait"), TranslationServer.translate("On the hook: the next 3 bites come sooner."))
				await _frames()
				_check(code, "trip › cut bait card", screen)
			# Food carried from a restaurant (issue #712): the top row's Eat button.
			if screen.has_method("_eat"):
				var trip_bag: Backpack = screen.get("_bag")
				var cakes := trip_bag.add_to_hand(Food.PREFIX + "finger_cake_pack", 0, {"left": 6})
				trip_bag.place(cakes, trip_bag.first_fit(cakes))
				screen.call("_refresh")
				await _frames()
				_check(code, "trip › Eat with food carried", screen)
				trip_bag.remove(cakes)
				screen.call("_refresh")
			# Junk on the line, with its lore line (issue #349).
			if screen.has_method("_on_junk"):
				screen.call("_on_junk", Junk.as_catch(Junk.entry("junk_soggy_forway_and_you"), RandomNumberGenerator.new()))
				await _frames()
				_check(code, "trip › junk", screen)
		"play_map":
			# Each place's pop-up, where Sinoi is and away.
			for p in Travel.places():
				var id := str(p.get("id", ""))
				if id == "" or not screen.has_method("_on_picked"):
					continue
				screen.call("_on_picked", id)
				await _frames()
				_check(code, "play_map › " + id, screen)
			# Sinoi's pop-up by night: Wait until dawn (issue #467).
			if screen.has_method("_on_picked"):
				save.play.clock = 1290.0
				screen.call("_on_picked", "Forway")
				await _frames()
				screen.call("_on_picked", str(save.location))
				await _frames()
				_check(code, "play_map › %s at night" % str(save.location), screen)
				save.play.clock = TimeKeeper.start()
			# The backpack's Pocket (issue #510): Steen, bait and gel, and
			# what's on the line now.
			if screen.has_method("_open_pack"):
				var bag := Bags.backpack(save.play)
				for item in ["junk_cut_bait", "junk_cut_bait", "junk_rakuja_gel"]:
					var piece := bag.add_to_hand(item, 0, Junk.catch_data(Junk.entry(item), 1, "Sanbi"))
					bag.place(piece, bag.first_fit(piece))
				save.play.backpack = bag.to_dict()
				var was_on: Variant = save.play.get("crafted", {})
				save.play.crafted = {"bait": 2, "gel": true}
				screen.call("_open_pack")
				await _frames()
				await _frames()
				_check(code, "play_map › backpack with the Pocket", screen)
				screen.get("_pack").visible = false
				save.play.crafted = was_on
			# A restaurant (issue #712): Waterfall, with its pack to refill and
			# the longest line after a meal; Freeish, with the most dishes.
			if screen.has_method("_open_restaurant"):
				var keep_pearls: Variant = save.pearls
				var keep_pack: Variant = (save.play.backpack as Dictionary).duplicate(true)
				save.pearls = 30
				var food_bag := Bags.backpack(save.play)
				var pack := food_bag.add_to_hand(Food.PREFIX + "finger_cake_pack", 0, {"left": 2})
				food_bag.place(pack, food_bag.first_fit(pack))
				save.play.backpack = food_bag.to_dict()
				var meal := RestaurantPanel.open(screen, "Waterfall")
				await _frames()
				meal.set("_note", TranslationServer.translate("The %s goes in his backpack, for the next fishing trip.") % TranslationServer.translate("Finger Cake Pack"))
				meal.call("_build")
				await _popup(code, "play_map › Waterfall's restaurant", meal)
				await _popup(code, "play_map › Freeish's restaurant", RestaurantPanel.open(screen, "Freeish"))
				save.pearls = keep_pearls
				save.play.backpack = keep_pack
			# Forway's notices (issue #327): behind, called in, then paid off.
			if screen.has_method("_forway_notice"):
				var keep: Dictionary = save.duplicate(true)
				Loans.loans(save).forway = {"owed": 480.0, "since_day": 1, "borrowed": 200.0, "last_paid": 1, "warned_day": 6}
				save.play.egua = {"kind": "child"}
				save.play.trinkets = {"winga_feather": 2}
				for kind in ["warning", "default", "paid"]:
					if kind == "default":
						ForwayDebt.call_in(save)
						Loans.loans(save).forway.owed = 4870.0
					Loans.loans(save)["forway_notice"] = kind
					screen.call("_forway_notice")
					await _frames()
					_check(code, "play_map › Forway " + kind, screen)
					for d in screen.get_children():
						if d is CatchDialog:
							d.queue_free()
					await get_tree().process_frame
				SaveManager.data = keep


## Opens one of the embassy's pop-ups (issue #495) and checks it.
func _embassy_panel(code: String, screen: Node, kind: String, label: String) -> void:
	screen.call("_open", kind)
	await _popup(code, label, screen.get("_panel"))


func _popup(code: String, label: String, panel: Node) -> void:
	await _frames()
	if is_instance_valid(panel):
		_check(code, label, panel)
		panel.queue_free()
	await get_tree().process_frame


func _frames() -> void:
	for i in FRAMES:
		await get_tree().process_frame


func _is_autoload(n: Node) -> bool:
	return ProjectSettings.has_setting("autoload/" + n.name)


func _check(code: String, screen: String, root: Node) -> void:
	var view := get_viewport().get_visible_rect().size
	for c in root.find_children("*", "Control", true, false):
		var ctl := c as Control
		if not ctl.is_visible_in_tree():
			continue
		var text := _text(ctl)
		if text.strip_edges() == "":
			continue
		var r := ctl.get_global_rect()
		var seen := _seen_rect(ctl, Rect2(Vector2.ZERO, view))
		if seen.size.x <= 0.0 or seen.size.y <= 0.0 or not seen.intersects(r):
			continue   # scrolled or slid out of sight (a reel, the map's labels)
		var kind := ""
		if r.position.x < seen.position.x - 1.0 or r.end.x > seen.end.x + 1.0:
			kind = "OFFSCREEN"
		elif _clips(ctl):
			kind = "CLIP"
		elif _ellipsis(ctl):
			kind = "ELLIPSIS"
		elif ctl is Label and (ctl as Label).autowrap_mode == TextServer.AUTOWRAP_OFF:
			var font := ctl.get_theme_font("font")
			var w := FitLabel.widest_line(text, font, ctl.get_theme_font_size("font_size"))
			if w > r.size.x + 1.0:
				kind = "CUT"
		if kind == "":
			continue
		var line := "%s\t%s\t%s\t%s\t%s" % [code, screen, kind, ctl.get_class(), text.replace("\n", " ").left(50)]
		if _seen.has(line):
			continue
		_seen[line] = true
		_problems += 1
		print("TEXT FIT\t" + line + "\t(x %d to %d, screen %d)" % [r.position.x, r.end.x, view.x])


## The part of the screen a control can show in: the screen, cut down by every
## scroll box above it that only scrolls up and down. Text inside something
## that slides sideways on purpose (the travel reel, the map's labels) and
## isn't wholly inside it is a card peeking in: skipped (an empty rect).
static func _seen_rect(ctl: Control, screen: Rect2) -> Rect2:
	var seen := screen
	var r := ctl.get_global_rect()
	var p := ctl.get_parent()
	while p != null:
		if p is Control and (p as Control).clip_contents:
			var box := (p as Control).get_global_rect()
			var up_down := p is ScrollContainer and (p as ScrollContainer).horizontal_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED
			if up_down:
				seen = seen.intersection(box)
			elif not box.encloses(r.grow(-0.5)):
				return Rect2()
		p = p.get_parent()
	return seen


static func _text(ctl: Control) -> String:
	if ctl is Label:
		return (ctl as Label).text
	if ctl is Button:
		return (ctl as Button).text
	if ctl is RichTextLabel:
		return (ctl as RichTextLabel).get_parsed_text()
	return ""


static func _clips(ctl: Control) -> bool:
	if ctl is Label:
		return (ctl as Label).clip_text
	if ctl is Button:
		return (ctl as Button).clip_text
	return false


static func _ellipsis(ctl: Control) -> bool:
	if ctl is Label:
		return (ctl as Label).text_overrun_behavior != TextServer.OVERRUN_NO_TRIMMING
	if ctl is Button:
		return (ctl as Button).text_overrun_behavior != TextServer.OVERRUN_NO_TRIMMING
	return false
