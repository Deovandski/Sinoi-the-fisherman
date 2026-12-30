extends Node
## Text fits, in every language (issue #346). Opens every screen, and the
## pop-ups on them, at the narrowest phone width (180 wide, the game's base
## size) in each language, and fails if any text:
## - runs past the screen's edge (OFFSCREEN);
## - is a one-line label wider than its box (CUT);
## - is cut on purpose (CLIP: clip_text) or ends in "..." (ELLIPSIS);
## - is drawn over other text (OVERLAP, issue #706): two pieces of text whose
##   letters cover each other, unless something opaque (a panel, a pop-up)
##   is drawn between them.
## Each problem names the language, the screen and the text. Headless:
##   godot --headless --path game res://tests/text_fit.tscn               # all 15
##   godot --headless --path game res://tests/text_fit.tscn -- pt de ar   # some
## Prints TEXT FIT OK and exits 0, or lists the problems and exits 1.
## The kinds of text that pass are in UiParts (Paragraph, Line, Button).

const FRAMES := 4

## What its lines start with (tap_size.gd opens the same screens for its own check).
var title := "TEXT FIT"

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
	print(title + " at %d x %d, %d screens, languages %s" % [view.x, view.y, scenes.size(), " ".join(codes)])
	for code in codes:
		_made_up_save(sm, str(code))
		for name in scenes:
			await _screen(str(code), name)
	if _problems > 0:
		print(title + " FAILED: %d problems" % _problems)
		get_tree().quit(1)
	else:
		print(title + " OK %d languages" % codes.size())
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
	Awake.slept(save)   # rested on that day (#814)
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
	save.play.clock = 1020.0   # after Sunnulow, by day: "Today's Wingas left" (issue #1153)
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
	# The True Sanbi King met (issue #690): his Journal page and the blessing on Sinoi's screen.
	save["true_king"] = {"met_day": 9, "met_at": "2026-12-03T10:00:00"}
	# Five tracked quests (issue #826): the tracker on the map and the trip screen.
	save.play.quests = {"list": [], "next": 1}
	Quests.add_contract(save, 1250, int(save.play.get("day", 1)) + 3)
	ItanemaWish.morning(save)   # day 11: Itanema's wish is a quest (issue #962)
	# Two pictures in the Photo album, one a favourite (issue #952).
	for f in (save.journal as Dictionary).keys().slice(0, 2):
		PhotoAlbum.add(save, str(f), "proud", "", save.journal[f])
	PhotoAlbum.toggle_fav(save, 0)
	# Every faction met on the road (issue #983): their cards on the Journal's Merchants page.
	for f in Factions.factions():
		Factions.meet(save, str(f.id))
	for ach in Quests.achievements_open(save).slice(0, 4):
		Quests.add_achievement(save, str(ach.id))
	Trip.start(save, "Sanbi", {"kind": "shore", "spot": "sanbi_docks"})
	PhotoScreen.fish = "magatum"   # Take a pic (#727): the made-up save's biggest Magatum


func _screen(code: String, name: String) -> void:
	var s: Node = load("res://scenes/%s.tscn" % name).instantiate()
	get_tree().root.add_child(s)
	get_tree().current_scene = s
	await _frames()
	var target: Node = s if is_instance_valid(s) else get_tree().current_scene
	if target != null and is_instance_valid(target):
		_check(code, name, target)
		if target.get("_frame") is ShopFrame:
			await _shop_tabs(code, name, target)
		await _list_rows(code, name, target)
		await _popups(code, name, target)
	for n in get_tree().root.get_children():
		if n != self and n.get_parent() == get_tree().root and not _is_autoload(n):
			n.queue_free()
	await get_tree().process_frame


## The pop-ups each screen opens.
func _popups(code: String, name: String, screen: Node) -> void:
	var save: Dictionary = SaveManager.data
	match name:
		"magazine":
			# Every page of it (issue #1167), turned at once rather than slowly.
			var was_calm: bool = AccessSettings.calm
			AccessSettings.calm = true
			while true:
				for i in 60:
					if not screen.turning and not screen._leaves.is_empty() and screen._making.is_empty():
						break
					await get_tree().process_frame
				await get_tree().process_frame
				_check(code, "magazine › page %d, %d" % [screen.sheet + 1, screen.spread + 1], screen)
				if screen._next.disabled:
					break
				screen.turn(1)
			screen.get_script().last = [0, 0]
			AccessSettings.calm = was_calm
		"debug":
			# Locked (issue #731), then unlocked with each group's options
			# (issue #564: the list shows only the groups).
			var was_dev: bool = DevMode.on(save)
			save.play.dev = false
			screen.show_group("")
			await _frames()
			_check(code, "debug › locked", screen)
			DevMode.unlock(save)
			screen.show_group("")
			await _frames()
			_check(code, "debug › unlocked", screen)
			for g in screen.GROUPS:
				screen.show_group(g)
				await _frames()
				_check(code, "debug › " + str(g), screen)
			screen.show_group("")
			save.play.dev = was_dev
		"main":
			await _popup(code, "main › Settings", SettingsPanel.show_for(screen))
			# Each Settings group (#608: the list shows only the groups).
			for g in SettingsPanel.GROUPS:
				if g == "controls":
					continue   # its own panel, below
				# The Wardrobe with every look bought, its longest.
				var had_styles: Variant = save.get("styles", {}).duplicate(true)
				if g == "wardrobe":
					save.styles = Styles.new_record()
					save.styles.owned = Styles.all().map(func(s): return str(s.id))
				var sp := SettingsPanel.show_for(screen)
				sp.show_group(g)
				await _popup(code, "main › Settings › " + str(g), sp)
				save.styles = had_styles
			await _popup(code, "main › Money", MoneyInfo.show_for(screen, 18273))
			await _popup(code, "main › Report issue", ReportPanel.show_for(screen))   # issue #475
			await _popup(code, "main › Controls", ControlsPanel.show_for(screen))   # issue #528
			await _popup(code, "main › Licenses", LicensesPanel.show_for(screen))
			var forgive := SettingsPanel.show_for(screen)
			await _popup(code, "main › Deo's warning", forgive.warn_forgiveness())   # issue #949
			forgive.queue_free()
			# A fish's records by place (issue #954), three places long.
			var rec := {"places": {"Sanbi": {"caught": 128, "biggest_cm": 142.5, "best_quality": 3}, "Waterfall": {"caught": 7, "biggest_cm": 98.0, "best_quality": 2}, "Tolerideme": {"caught": 1, "biggest_cm": 12.5, "best_quality": 0}}}
			await _popup(code, "main › Records by place", ExplainDialog.show_for(screen, Journal.records_info(FishCatalog.entry("magatum"), rec)))
			# A worn rod held (issue #950): its condition and the warning.
			var had_wear: Variant = save.play.get("gear_wear", {})
			save.play.gear_wear = {"rod_medium_aquamarine": 12.0}
			await _popup(code, "main › A worn rod", ExplainDialog.show_for(screen, Explainers.gear(save, {"item": "rod_medium_aquamarine", "left": true})))
			save.play.gear_wear = had_wear
			# Timing offset's tap test (issue #941): running, a result, too few taps.
			await _popup(code, "main › Timing test", TimingTestPanel.show_for(screen))
			var tt := TimingTestPanel.show_for(screen)
			var late_taps := []
			for b in tt.get("_beats"):
				late_taps.append(float(b) + 0.04)
			tt.set("_taps", late_taps)
			tt.call("_finish")
			await _popup(code, "main › Timing test › result", tt)
			var none := TimingTestPanel.show_for(screen)
			none.call("_finish")
			await _popup(code, "main › Timing test › too few taps", none)
			# The day in review before bed (issue #937): a busy day, and a quiet one.
			var busy := DayLedger.review(SaveManager.data)
			busy["fish"] = 12
			busy["best"] = {"fish": "magatum", "quality": 3, "size_cm": 142.5}
			busy["in"] = 18273
			busy["out"] = 640
			busy["debt_was"] = 250
			busy["debt"] = 1250
			busy["tomorrow"] = [
				TranslationServer.translate("Quest: %s (%d of %d)") % [TranslationServer.translate("A stranger's blood contract"), 3, 10],
				TranslationServer.translate("Starts tomorrow: %s at %s") % [TranslationServer.translate("Sanbi Spring Cast"), "Sanbi"],
				TranslationServer.translate("Last day of the word about %s at %s") % [TranslationServer.translate("Magatum"), "Waterfall"],
				TranslationServer.translate("A loan falls due in %s") % "Freeish",
			]
			await _popup(code, "main › The day in review", DayReviewCard.show_for(screen, busy))
			var quiet := {"day": 3, "fish": 0, "best": {}, "in": 0, "out": 0, "debt_was": 0, "debt": 0, "tomorrow": []}
			await _popup(code, "main › The day in review (quiet)", DayReviewCard.show_for(screen, quiet))
			# The end of trip card: days at sea with a big haul, the road, and nothing caught.
			var haul := {"kind": "fishing", "place": "Waterfall", "to": "Waterfall", "day": 46, "until": 49, "nights": 3, "fish": 23, "best": {"fish": "magatum", "quality": 3, "size_cm": 142.5},
				"kinds": [["hash_magatum", 9], ["magatum", 6], ["bagnazu", 4], ["karkoi", 2], ["sabala", 1], ["sanbi", 1]], "in": 18273, "out": 640, "debt_was": 250, "debt": 1250}
			await _popup(code, "main › End of trip", TripReviewCard.show_trip(screen, haul))
			var road := {"kind": "road", "place": "Sanbi", "to": "Waterfall", "day": 46, "until": 52, "nights": 6, "fish": 0, "best": {}, "kinds": [], "in": 120, "out": 640, "debt_was": 0, "debt": 0}
			await _popup(code, "main › End of trip (the road)", TripReviewCard.show_trip(screen, road))
			await _popup(code, "main › End of trip (nothing caught)", TripReviewCard.show_trip(screen, haul.merged({"fish": 0, "kinds": [], "nights": 0, "until": 46, "in": 0}, true)))
			await _popup(code, "main › Report issue after a crash", ReportPanel.show_for(screen, true))
			screen.call("_older_save_notice")   # issue #514
			await _frames()
			_check(code, "main › an older save's notice", screen)
			for d in screen.get_children():
				if d is CatchDialog:
					d.queue_free()
			await get_tree().process_frame
			var cards := {
				"money": Explainers.money(), "energy": Explainers.energy(save), "backpack": Explainers.backpack(),
				"date": Explainers.date(), "today": Explainers.today(save), "where": Explainers.where(), "when": Explainers.when(),
				"go fishing": Explainers.go_fishing(), "travel": Explainers.travel(), "road": Explainers.road(),
				"all fish": Explainers.all_fish(), "deal": Explainers.deal(), "help box": Explainers.help_box(),
				"danger": Explainers.danger(save), "level": Explainers.level(save),
				"season": Explainers.season(save), "weather": Explainers.weather(save),
				"forway card": ForwayCard.explain(save),   # issue #476
				"awake": Explainers.awake(save),   # issue #814
				"shiny fish": Explainers.fish(save, "Forway", {"item": "sabala_young_shiny", "data": {"fish": "sabala", "young": true, "shiny": true, "quality": 2, "size_cm": 18.0, "value": 9}}),   # issue #360
			}
			for card in cards:
				await _popup(code, "explain › " + card, ExplainDialog.show_for(screen, cards[card]))
			for e in FishCatalog.entries():
				await _popup(code, "fish › " + str(e.get("id", "")), FishPopup.show_for(screen, str(e.get("id", "")), {"save": save, "place": "Sanbi"}))
		"collapse":
			# He wakes, robbed and a fish short, and the soul's game over (issue #814).
			StoryPreview.active = true
			StoryPreview.mode = "wakes"
			screen.call("_roll")
			await _frames()
			_check(code, "collapse › he wakes", screen)
			StoryPreview.mode = "soul"
			var over: Node = load("res://scenes/game_over.tscn").instantiate()
			get_tree().root.add_child(over)
			await _frames()
			_check(code, "game over › his soul left", over)
			over.queue_free()
			StoryPreview.active = false
			StoryPreview.mode = ""
		"photo":
			# After the shutter (#727): Save, Share and its line.
			screen.get("_after").visible = true
			screen.get("_note").text = tr("Picture saved in the game's folder: %s") % "/home/someone/.local/share/godot/app_userdata/Sinoi the Fisherman/sinoi-magatum-20261218-101500.png"
			await _frames()
			_check(code, "photo › taken", screen)
		"journal":
			# The Merchants page: its map and hint chips (issue #462).
			if screen.has_method("_fill_merchants"):
				screen.set("_page", 2)
				screen.call("_fill")
				await _frames()
				_check(code, "journal › Merchants", screen)
				await _list_rows(code, "journal › Merchants", screen)
			# The Quests page and its builder (issues #723, #826): one of each
			# kind, the longest words a contract says, and a finished one.
			var keep_quests: Variant = (save.play.get("quests", {}) as Dictionary).duplicate(true)
			save.play.quests = {"list": [], "next": 1}
			var kept := Quests.add_contract(save, 1250, int(save.play.get("day", 1)) + 3)
			Quests.find(save, kept).back = 3750
			Quests.add_contract(save, 40, int(save.play.get("day", 1)) + 5)
			Quests.add_achievement(save, "trophy_wall")
			var lost := Quests.add_contract(save, 25, 1)
			Quests.contract_due(save, lost, false, 0)
			# The scientist's requests: one to gather, one paid, one too late.
			var asked := Science.requests(save).map(func(r): return Quests.find(save, Science.add_quest(save, r)))
			if not asked.has({}):
				asked[1].merge({"state": Quests.DONE, "paid": 640}, true)
				asked[2].state = Quests.FAILED
			screen.set("_page", 0)
			screen.call("_fill")
			await _frames()
			_check(code, "journal › Quests", screen)
			for page in screen.find_children("*", "QuestsList", true, false):
				page.set("_building", true)
				page.call("_fill")
			await _frames()
			_check(code, "journal › Quests › Toward an achievement", screen)
			save.play.quests = keep_quests
		"journey":
			# On the road (#828): the longest rumour in the footer, then word of
			# a legend's card. Its own journey: the made-up save has none.
			var keep_journey: Variant = save.play.get("journey", {})
			var keep_quests2: Variant = (save.play.get("quests", {}) as Dictionary).duplicate(true)
			save.play.journey = {"from": "Sanbi", "to": "Blood", "day": int(save.play.get("day", 1)), "at": 0, "slips": 0, "nights": 0, "back": false, "walked": 0, "sleep": "", "camp": "", "way": "shared", "slept": {}}
			var road: Node = load("res://scenes/journey.tscn").instantiate()
			get_tree().root.add_child(road)
			await _frames()
			road.set_process(false)
			var longest := ""
			for o in RoadEvents.config().get("omens", []):
				if tr(str(o.text)).length() > longest.length():
					longest = tr(str(o.text))
			road.call("_say", longest)
			await _frames()
			_check(code, "journey › a rumour in the footer", road)
			# A roadside find (issue #747), on a copy so the save keeps its backpack.
			var picked: Dictionary = save.duplicate(true)
			picked.play.backpack = {}
			road.call("_say", RoadEvents.forage_words(picked, {"kind": "forage", "item": "junk_greenbread_beans", "count": 3}))
			await _frames()
			_check(code, "journey › a roadside find", road)
			# A won land game's loot on the road card, one that didn't fit.
			var card := RoadEventCard.new()
			road.add_child(card)
			card.show_result(tr("Made it!"), [{"what": "found", "amount": 3, "name": tr("Greenbread Beans"), "packed": true}, {"what": "found", "amount": 1, "name": tr("Somebody's False Teeth"), "packed": false}])
			await _frames()
			_check(code, "journey › loot on the road card", road)
			card.queue_free()
			# An Emerenthy shaken as a torch (issue #967): the Wood People guide him past.
			var keep_bag: Variant = (save.play.get("backpack", {}) as Dictionary).duplicate(true)
			var em_bag := Bags.backpack(save.play)
			var em := em_bag.add_to_hand("junk_emerenthy", 0, {"value": 1})
			em_bag.place(em, em_bag.first_fit(em))
			save.play.backpack = em_bag.to_dict()
			road.call("_show_event", RoadEvents.event("wood_people"), 0)
			await _frames()
			_check(code, "journey › the Wood People guide him past", road)
			for c in road.get_children():
				if c is RoadEventCard:
					c.queue_free()
			save.play.backpack = keep_bag
			# A faction's event, its longest (issue #983), with a friend's way past first.
			var keep_standing: Variant = (save.play.get("standing", {}) as Dictionary).duplicate(true)
			Factions.add(save, "pps", 3 * int(Factions.rules().per_heart))
			road.call("_show_event", RoadEvents.event("pps"), 0)
			await _frames()
			_check(code, "journey › the PPs, who know him", road)
			for c in road.get_children():
				if c is RoadEventCard:
					c.queue_free()
			save.play.standing = keep_standing
			# The Hash creatures' longest cards (issue #991): the Hash Steen and the Hifuna beast.
			for id in ["hash_steen", "hifuna_beast"]:
				road.call("_show_event", RoadEvents.event(id), 0)
				await _frames()
				_check(code, "journey › %s" % id, road)
				for c in road.get_children():
					if c is RoadEventCard:
						c.queue_free()
			# Perderhora (issue #1090): the picture over the card's words, then what the pointing finger brings.
			road.call("_show_event", RoadEvents.event("perderhora"), 0)
			await _frames()
			_check(code, "journey › perderhora", road)
			for c in road.get_children():
				if c is RoadEventCard:
					var gift: Dictionary = (RoadEvents.event("perderhora").choices[0].do as Dictionary).merged({"leg": {"from": "Forway", "to": "Flatland"}})
					var outcome := RandomNumberGenerator.new()
					outcome.seed = 1090
					c.show_result("", RoadEvents.apply(save.duplicate(true), gift, outcome))
					await _frames()
					_check(code, "journey › perderhora points", road)
					c.queue_free()
			var fish := FishCatalog.at_place("Sanbi").filter(func(f): return FishCatalog.can_be_legend(f))
			road.call("_legend_word", {"kind": "legend", "fish": str(fish[0].id), "place": "Sanbi"}, int(save.play.get("day", 1)), 0)
			await _frames()
			_check(code, "journey › word of a legend", road)
			road.queue_free()
			await get_tree().process_frame
			save.play.journey = keep_journey
			save.play.quests = keep_quests2
		"true_king":
			# Every line of the encounter (issue #690): the longest are the King's.
			if screen.has_method("go_on"):
				for i in TrueKing.lines().size() - 1:
					screen.call("go_on")
					await _frames()
					_check(code, "true_king › line %d" % (i + 2), screen)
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
		"barter":
			# Cruro's barter (issues #958, #959): hearts, junk wanted and gear given (day 3).
			var was_at := str(save.get("location", ""))
			var was_day := int(save.play.get("day", 1))
			save.location = "Cruro"
			save.play.day = 3
			save.play.cruro_hearts = {"Cruro": 340}
			var cruro: Node = load("res://scenes/barter.tscn").instantiate()
			get_tree().root.add_child(cruro)
			await _frames()
			_check(code, "barter › at Cruro, with hearts, junk and gear", cruro)
			await _shop_tabs(code, "barter › at Cruro", cruro)
			await _popup(code, "barter › Cruro hearts", ExplainDialog.show_for(cruro, {"title": TranslationServer.translate("Cruro hearts"), "text": TranslationServer.translate("Every trade makes friends with this Cruro, and his hearts fill up to %d. The more hearts, the fewer things he asks for, the better what he gives, and the more a Hash, shiny or young fish counts.") % Barter.max_hearts()}))
			cruro.queue_free()
			await get_tree().process_frame
			save.location = was_at
			save.play.day = was_day
			save.play.erase("cruro_hearts")
		"guild":
			# The Half-Cruro guild for a friend: every tab, then a parcel handed over.
			save.play.half_cruros = {"points": 9, "met": true}
			var guild: Node = load("res://scenes/guild.tscn").instantiate()
			get_tree().root.add_child(guild)
			await _frames()
			_check(code, "guild › a friend", guild)
			await _shop_tabs(code, "guild › a friend", guild)
			await _popup(code, "guild › hearts", ExplainDialog.show_for(guild, {"title": Factions.name_of(HalfCruros.WHO), "text": Factions.about(HalfCruros.WHO)}))
			await _popup(code, "guild › parcel", OverlayPanel.open(GuildParcelPanel.new({"place": "Tastyleaf", "hearts": 1}), guild))
			guild.queue_free()
			await get_tree().process_frame
			save.play.erase("half_cruros")
		"trip":
			# Every half timehunk's name beside the watch, on one line (issue #1043).
			var was_minute := TimeKeeper.minute(save)
			for i in 16:
				save.play.clock = 360.0 + 90.0 * i + 1.0
				await _frames()
				_check(code, "trip › half timehunk %d" % (i + 1), screen)
			save.play.clock = was_minute
			await _frames()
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
				# The Send Away Collar (issue #749): only "Let it go".
				screen.call("_on_junk", Junk.as_catch(Junk.entry("junk_send_away_collar"), RandomNumberGenerator.new()))
				await _frames()
				_check(code, "trip › the Send Away Collar", screen)
			# After the first fish, three suggestions (issue #724).
			if screen.has_method("_first_catch"):
				screen.get("_dialog").visible = false
				screen.call("_first_catch")
				await _frames()
				_check(code, "trip › first fish suggestions", screen)
				for d in screen.get_children():
					if d is CatchDialog and d != screen.get("_dialog"):
						d.queue_free()
			# From a boat with a net and a line ready (#737): Rod, Run line,
			# Eat and the bag in the top bar.
			var before: Dictionary = (save.play as Dictionary).duplicate(true)
			var pearls := int(save.get("pearls", 0))
			save.pearls = pearls + 1000
			Gear.buy(save, "net_pearl")
			save.play.trip = {"place": "Sanbi", "kind": "ocean", "spot": "sanbi_bay", "night": false}
			Lines.set_here(save, save.play.trip)
			save.play.day = int(save.play.get("day", 1)) + 1
			# Bait (#938): the longest name on the hook, two more kinds carried.
			var bait_bag := Bags.backpack(save.play)
			for item in ["junk_grubs", "junk_magatum_roe", "junk_dock_sanbi_bait"]:
				var piece := bait_bag.add_to_hand(item, 0, Junk.catch_data(Junk.entry(item), 1, "Sanbi"))
				bait_bag.place(piece, bait_bag.first_fit(piece))
			save.play.backpack = bait_bag.to_dict()
			Crafting.effects(save)["bait"] = 3
			Crafting.effects(save)["bait_item"] = "junk_dock_sanbi_bait"
			var boat: Node = load("res://scenes/trip.tscn").instantiate()
			get_tree().root.add_child(boat)
			await _frames()
			_check(code, "trip › from a boat, the net and a line ready", boat)
			# Settings over a fight, and How to play (issue #1064): the longest rules.
			var fight: FightStage = boat.get("_stage")
			for id in ["lighthouse_shift", "slide_guide"]:
				fight.play(FightCatalog.create(id, fight.pad_side()))
				await _popup(code, "fight › Settings", SettingsPanel.show_for(boat))
				await _popup(code, "fight › How to play " + str(id), HowToPlayPanel.show_for(boat, fight))
			fight.clear()
			await _popup(code, "trip › bait", OverlayPanel.open(BaitPanel.make(save, Bags.backpack(save.play), ["bagnazu", "magatum"]), boat))
			# Gear wear (#950): the card when the longest-named rod breaks.
			boat.set("_broken", [Gear.entry("rod_medium_aquamarine")])
			boat.call("_show_broken")
			await _frames()
			_check(code, "trip › the rod broke", boat)
			boat.queue_free()
			await get_tree().process_frame
			save["play"] = before
			save.pearls = pearls
		"play_map":
			# Each place's pop-up, where Sinoi is and away.
			for p in Travel.places():
				var id := str(p.get("id", ""))
				if id == "" or not screen.has_method("_on_picked"):
					continue
				screen.call("_on_picked", id)
				await _frames()
				_check(code, "play_map › " + id, screen)
				# The strip, and its big picture with every way to travel.
				if screen.call("city_on"):
					screen.call("leave_city")
				if not screen.get("_card_open"):
					screen.call("_open_card", true)
				await _frames()
				_check(code, "play_map › the picture of " + id, screen)
				screen.call("_open_card", false)
			await _towns(code, screen, save)
			# His town's pop-up as buttons, by night: Wait until dawn (issue #467).
			if screen.has_method("_on_picked"):
				CityViews.off = true
				save.play.clock = 1290.0
				screen.call("_on_picked", "Forway")
				await _frames()
				screen.call("_on_picked", str(save.location))
				await _frames()
				_check(code, "play_map › %s at night" % str(save.location), screen)
				save.play.clock = TimeKeeper.start()
				CityViews.off = false
			# Waterfall's two halves (issue #848): the docks he's on, the
			# elevator and the Cliff Walk, from below and from above.
			if screen.has_method("_on_picked") and screen.get("_map") != null:
				var was := str(save.location)
				save.location = "Waterfall"
				screen.get("_map").here = "Waterfall"
				for level in ["lower", "upper"]:
					save.play.level = level
					screen.call("_on_picked", "Waterfall")
					screen.call("_open_fishing", 0)
					await _frames()
					_check(code, "play_map › Waterfall's %s docks" % level, screen)
					screen.get("_fishing").close()
					await _frames()
				save.play.level = ""
				save.location = was
				screen.get("_map").here = was
				screen.call("_on_picked", was)
				await _frames()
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
			# The Market's menu (Deovandski, 2026-12-13): Sanbi has every button.
			if screen.has_method("_open_market_menu"):
				var menu := MarketMenu.open(screen, "Sanbi")
				await _popup(code, "play_map › Sanbi's market menu", menu)
				# The fishmonger's three calls on the stall's sign (issue #822), at a long name.
				var keep_day: Variant = save.play.day
				var seen := {}
				for day in range(1, 60):
					var said := MarketMenu.call_line("Tolerideme", day)
					if seen.has(said):
						continue
					seen[said] = true
					save.play.day = day
					var stall := MarketMenu.open(screen, "Tolerideme")
					await _popup(code, "play_map › Tolerideme's market menu, call %d" % seen.size(), stall)
				save.play.day = keep_day
			await _embassy(code, screen, save)
			# Today's fish at a place, as a group (issue #789).
			for place in ["Sanbi", "Hifuna"]:
				var group := OverlayPanel.open(MapFishPanel.new(place), screen)
				await _popup(code, "play_map › today's fish at " + place, group)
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
				await _wheel(code, "play_map › Waterfall's restaurant", RestaurantPanel.open(screen, "Waterfall"),
					TranslationServer.translate("The %s goes in his backpack, for the next fishing trip.") % TranslationServer.translate("Finger Cake Pack"))
				await _wheel(code, "play_map › Freeish's restaurant", RestaurantPanel.open(screen, "Freeish"))
				await _wheels(code, screen, save)
				# Itanema's panel and Forway's toy store (issue #839), sad, owed,
				# a gift on its way and the note after sending one.
				var keep_her: Variant = (ItanemaCare.state(save) as Dictionary).duplicate(true)
				ItanemaCare.state(save).happy = 10
				ItanemaCare.state(save).owed = 6
				ItanemaCare.state(save).mail = [{"gift": "doll_forway", "arrives": int(save.play.day) + 3}]
				var her := ItanemaPanel.open(screen, "Forway")
				await _frames()
				her.set("_note", TranslationServer.translate("Sent by Winga: it reaches her in %d day.").replace("%d", "3"))
				her.call("_build")
				await _popup(code, "play_map › Itanema and Forway's toy store", her)
				# Minala's: no embassy, so gifts can only be carried (issue #1148).
				await _popup(code, "play_map › Minala's toy store", ItanemaPanel.open(screen, "Minala"))
				var keep_at := str(save.location)
				save.location = "Minala"
				Loans.loans(save).pleas = {"sanbi": {"sent": 1, "arrives": 1, "ok": true}}
				await _popup(code, "play_map › letters at an embassy", ExplainDialog.show_for(screen, {"title": TranslationServer.translate("Winga mail"), "text": LettersToSinoi.text(save)}))
				Loans.loans(save).pleas = {}
				save.location = keep_at
				# Home in Sanbi (issue #729), carrying two toys, after giving one.
				var toy_bag := Bags.backpack(save.play)
				for toy in ["junk_toy_doll_tolerideme", "junk_toy_carved_kasabodi"]:
					var tp := toy_bag.add_to_hand(toy, 0, {"value": 0})
					toy_bag.place(tp, toy_bag.first_fit(tp))
				# The tank (issue #951): two fish in the barrel, one to put in.
				var fp := toy_bag.add_to_hand("magatum", 0, {"fish": "magatum", "value": 9})
				toy_bag.place(fp, toy_bag.first_fit(fp))
				save.play.backpack = toy_bag.to_dict()
				HomeShelf.items(save).append({"item": "junk_pearl_ring", "data": {"value": 40}})   # the shelf (issue #960)
				var sp := toy_bag.add_to_hand("junk_gold_nugget", 0, {"fish": "junk_gold_nugget", "junk": true, "value": 60})
				toy_bag.place(sp, toy_bag.first_fit(sp))
				save.play.backpack = toy_bag.to_dict()
				HomeTank.state(save).fish = [{"item": "sanbi", "data": {"fish": "sanbi", "value": 5}}, {"item": "karkoi" + FishCatalog.YOUNG_SUFFIX, "data": {"fish": "karkoi", "young": true, "value": 2}}]
				await _wheel(code, "play_map › Home in Sanbi", HomePanel.open(screen),
					TranslationServer.translate("She hugs the %s. Happier: +%d.") % [TranslationServer.translate("Tolerideme rag doll"), 35])
				# The intro quest line's cards (issue #887): Zico, Itanema's Finger Cakes, the end.
				for card in ["zico", "cakes", "end"]:
					await _popup(code, "play_map › intro card " + card, IntroCard.open(screen, card))
				# Forway's Nari Gel shop (issue #755), with a vine to bring and the note after buying.
				var gel_bag := Bags.backpack(save.play)
				var vine := gel_bag.add_to_hand("junk_rakuja_vine", 0, {"value": 3})
				gel_bag.place(vine, gel_bag.first_fit(vine))
				save.play.backpack = gel_bag.to_dict()
				var gels := GelShopPanel.open(screen, "Forway")
				await _frames()
				gels.set("_note", TranslationServer.translate("There's no room in the backpack."))
				gels.call("_build")
				await _popup(code, "play_map › Forway's Nari Gel shop", gels)
				# Sanbi's goods (issue #753): salt, with the note after buying.
				var goods := GoodsShopPanel.open(screen, "Sanbi")
				await _frames()
				goods.set("_note", TranslationServer.translate("In your backpack: %s.") % TranslationServer.translate("Sanbi Salt"))
				goods.call("_build")
				await _popup(code, "play_map › Sanbi's goods", goods)
				# The pop-up pointing at her handheld, the first time he's away (issue #849).
				await _popup(code, "play_map › Itanema on the go", PointerTip.open(screen, screen.get("_itanema"), TranslationServer.translate("Take care of Itanema on the go!")))
				save.play.itanema = keep_her
				save.pearls = keep_pearls
				save.play.backpack = keep_pack
			# Forway's scientist (issue #721): this month's requests, one ready to hand over.
			if screen.has_method("_open_science"):
				var keep_sci: Variant = (save.play.backpack as Dictionary).duplicate(true)
				var sci_bag := Bags.backpack(save.play)
				var first: Dictionary = Science.requests(save)[0]
				for it in first.items:
					for i in int(it.count):
						var piece := sci_bag.add_to_hand(str(it.id), 0, {"fish": str(it.id), "quality": 0, "size_cm": 30.0, "value": 10})
						sci_bag.place(piece, sci_bag.first_fit(piece))
				save.play.backpack = sci_bag.to_dict()
				var lab := ScientistPanel.open(screen)
				await _frames()
				lab.set("_note", TranslationServer.translate("She takes notes and pays you. +%d XP.") % 12 + " " + TranslationServer.translate("Level up! Level %d") % 9)
				lab.call("_build")
				# One pinned, and one that waits in the Journal, five being tracked.
				var keep_pins: Variant = (save.play.get("quests", {}) as Dictionary).duplicate(true)
				save.play.quests.list = []
				var pins := lab.find_children("*", "Button", true, false).filter(func(b): return b.has_meta("quest_pin"))
				for b in pins.slice(0, 1):
					b.pressed.emit()
				for a in Quests.achievements_open(save).slice(0, Quests.MAX_TRACKED):
					Quests.add_achievement(save, str(a.id))
				for b in pins.slice(1, 2):
					b.pressed.emit()
				await _popup(code, "play_map › Forway's scientist", lab)
				save.play.backpack = keep_sci
				save.play.quests = keep_pins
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


## The city view (issue #1103): the card of every pin of every town, the same
## words once; the docks' panel by night; and his town's pop-up on the map.
func _towns(code: String, screen: Node, save: Dictionary) -> void:
	var was := str(save.location)
	var city: CityView = screen.get("_city")
	var seen := {}
	InsideFixture.on()   # two towns of several views, with every kind of door and floor (issue #1123)
	for p in Travel.places():
		var id := str(p.id)
		save.location = id
		screen.get("_map").here = id
		for view in CityViews.all(id):
			city.place = ""
			CityView.last = {"place": id, "view": view, "trail": [] if view == CityViews.entry(id) else [{"view": CityViews.entry(id), "pin": ""}]}
			screen.call("enter_city")
			await _frames()
			for i in city.pins.size():
				var pin: Dictionary = city.pins[i]
				var words := str([pin.title, pin.sub, pin.tier, pin.line, pin.shut, pin.go])
				if seen.has(words):
					continue
				seen[words] = true
				city.pick(i, true)
				await _frames()
				_check(code, "play_map › %s, %s" % [view, pin.id], screen)
	InsideFixture.off()
	CityView.last = {}
	save.location = was
	screen.get("_map").here = was
	screen.call("enter_city")
	save.play.clock = 1290.0
	screen.call("_open_fishing", 0)
	await _frames()
	_check(code, "play_map › the docks' panel at night", screen)
	screen.get("_fishing").close()
	save.play.clock = TimeKeeper.start()
	await _frames()
	screen.call("leave_city")
	await _frames()
	_check(code, "play_map › the way into town", screen)


## The embassy (EmbassyDesk): the guard at its door, each desk, Forway's notice,
## then the debt called in (issue #327): the flagged badge and only the loan.
## The save comes back after.
func _embassy(code: String, screen: Node, save: Dictionary) -> void:
	var keep: Dictionary = save.duplicate(true)
	await _popup(code, "embassy", EmbassyDesk.open(screen))
	for kind in EmbassyDesk.SERVICES:
		await _popup(code, "embassy › " + kind, EmbassyDesk.open(screen, kind))
	ForwayEscort.book(save, true)   # a Forway escort booked (issue #968)
	await _popup(code, "embassy › escort › booked", EmbassyDesk.open(screen, "escort"))
	Loans.loans(save).forway = {"owed": 480.0, "since_day": 1, "borrowed": 200.0, "last_paid": 1, "warned_day": 6}
	await _popup(code, "embassy › loan › Forway's notice", EmbassyDesk.open(screen, "loan"))
	ForwayDebt.call_in(save)
	Loans.loans(save).forway.owed = 4870.0
	await _popup(code, "embassy › debt called in", EmbassyDesk.open(screen))
	await _popup(code, "embassy › loan › debt called in", EmbassyDesk.open(screen, "loan"))
	while not VrakiDate.is_rest_day(int(save.play.day)):
		save.play.day += 1
	await _popup(code, "embassy › Forrday", EmbassyDesk.open(screen))
	save.clear()
	save.merge(keep)


## The places that are wheels (WheelMenu): the tailor, the loan shark, the beds
## and the craft bench.
func _wheels(code: String, screen: Node, save: Dictionary) -> void:
	var was: Dictionary = save.duplicate(true)
	# The two tailors with the most kinds of look, and one with a single kind.
	for at in ["Forway", "Flatland", "Sundeath"]:
		await _wheel(code, "play_map › %s's tailor" % at, TailorMenu.open(screen, at))
	# A shark who lends, one he owes (late, with a deal for another's debt),
	# and the threat.
	Loans.loans(save).sharks = {}
	await _wheel(code, "play_map › loan shark", SharkMenu.open(screen, "Sanbi"))
	save.pearls = 300
	Loans.borrow_shark(save, Market.region("Sanbi"), Loans.shark_amounts()[0])
	Loans.borrow_shark(save, Market.region("Forway"), Loans.shark_amounts()[0])
	await _wheel(code, "play_map › loan shark, owed", SharkMenu.open(screen, "Sanbi"))
	# Away from home, with the lore's names and their levels (issue #360):
	# Freeish has the longest, and all four tiers. Then home, by day.
	for at in ["Freeish", "Sanbi"]:
		save.location = at
		await _wheel(code, "play_map › sleep in " + at, SleepMenu.open(screen))
		if at == "Freeish":
			await _wheel(code, "play_map › Freeish's beds", SleepMenu.open(screen, SleepMenu.BEDS))
	# The craft bench (issue #351) with the longest result line; on a deck,
	# with the longest "only by a fire" lines (issue #753); and with nothing
	# known yet, every recipe greyed out with why.
	var inn := TranslationServer.translate("At the inn.")
	await _wheel(code, "play_map › Craft", CraftPanel.open(screen, inn, "deck"),
		CraftPanel.result_words(Crafting.recipe("braided_rope"), {"won": true, "quality": 3, "value": 6, "packed": true}) + " " + CraftPanel.result_words(Crafting.recipe("white_ink"), {"won": true, "quality": 2, "value": 11, "packed": false}))
	save.play.craft_seen = []
	await _wheel(code, "play_map › Craft, nothing known", CraftPanel.open(screen, inn))
	# Clean the Catch (issue #745): a fish to clean, Prime, the longest
	# cleaning line, and Take It Apart (issue #960).
	var bag := Bags.backpack(save.play)
	for f in ["botoruka", "tainhamu"]:
		var p := bag.add_to_hand(f, 0, {"fish": f, "value": 40, "quality": 3, "size_cm": 80})
		bag.place(p, bag.first_fit(p))
	for t in ["junk_pearl_ring", "junk_jewelry"]:
		var p := bag.add_to_hand(t, 0, {"fish": t, "junk": true, "value": 50})
		bag.place(p, bag.first_fit(p))
	save.play.backpack = bag.to_dict()
	await _wheel(code, "play_map › Craft, a catch to clean", CraftPanel.open(screen, inn),
		CraftPanel.clean_words({"fish": "botoruka"}, {"won": true, "packed": false, "items": [{"item": "junk_fish_meal"}, {"item": "junk_somebodys_false_teeth"}, {"item": "junk_botoruka_frills"}]}))
	for key in was:
		save[key] = was[key]


## A wheel: each slice picked, with its sign and its middle, and each dialog
## in it, with `note` on top as after a deal.
func _wheel(code: String, label: String, menu: WheelMenu, note := "") -> void:
	while not menu.wheel._wheel.scale.is_equal_approx(Vector2.ONE):
		await get_tree().process_frame   # it grows out of its pin
	await _frames()
	_check(code, label, menu)
	for id in menu.wheel.options.map(func(o): return str(o.id)):
		if menu.dialog == null:
			menu.wheel.pick(menu.wheel.index(id), true)
			await _frames()
			_check(code, "%s › %s" % [label, id], menu)
			if menu is SleepMenu or menu is HomePanel and id == "bed" or RadialMenu.off(menu.wheel.options[menu.wheel.index(id)]) != "":
				continue
			menu.show_dialog(id)
		if note != "":
			menu.note = note
			menu.dialog.refill()
		await _frames()
		_check(code, "%s › %s's dialog" % [label, id], menu)
		menu.dialog.close()
		await _frames()
	if is_instance_valid(menu) and not menu.is_queued_for_deletion():
		menu.queue_free()
		await get_tree().process_frame


## Every other tab of a shop (ShopFrame, issue #1070).
func _shop_tabs(code: String, label: String, panel: Node) -> void:
	var frame: Variant = panel.get("_frame")
	if not frame is ShopFrame:
		return
	for id in (frame as ShopFrame).ids().slice(1):
		frame.open_tab(id)
		await _frames()
		_check(code, "%s › %s" % [label, id], panel)


## On a wide screen, what a list's rows explain beside them (ListPair): the
## first eight, and the last.
func _list_rows(code: String, label: String, screen: Node) -> void:
	for pair in screen.find_children("*", "ListPair", true, false):
		if not (pair as ListPair).is_visible_in_tree() or not pair.wide():
			continue
		var ids: Array = pair._makes.keys()
		for i in ids.size():
			if i > 0 and (i < 8 or i == ids.size() - 1):
				pair.pick(ids[i])
				await get_tree().process_frame
				await get_tree().process_frame
				_check(code, "%s › %s" % [label, ids[i]], screen)


func _popup(code: String, label: String, panel: Node) -> void:
	await _frames()
	if is_instance_valid(panel):
		_check(code, label, panel)
		await _shop_tabs(code, label, panel)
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
		elif ctl is FitLabel and (ctl as FitLabel).one_line and (ctl as FitLabel).get_line_count() > 1:
			kind = "WRAPS"   # a short name that keeps to one line (issue #1043)
		elif ctl is Label and (ctl as Label).autowrap_mode == TextServer.AUTOWRAP_OFF:
			var font := ctl.get_theme_font("font")
			var w := FitLabel.widest_line(text, font, ctl.get_theme_font_size("font_size"))
			if w > r.size.x + 1.0:
				kind = "CUT"
		if kind == "":
			continue
		_report(code, screen, kind, ctl.get_class(), text, "(x %d to %d, screen %d)" % [r.position.x, r.end.x, view.x])
	_check_overlaps(code, screen, root, view)


func _report(code: String, screen: String, kind: String, what: String, text: String, where: String) -> void:
	var line := "%s\t%s\t%s\t%s\t%s" % [code, screen, kind, what, text.replace("\n", " ").left(50)]
	if _seen.has(line):
		return
	_seen[line] = true
	_problems += 1
	print(title + "\t" + line + "\t" + where)


## Text over text (issue #706; Deovandski: "YES!" to a test that catches it).
## Every piece of text on the screen gets the rect its letters take (not its
## box, which is often wider); two that cover each other by more than a pixel
## fail, unless one is inside the other (a button's own label), they're on
## different canvas layers, or something opaque is drawn between them (a
## panel or a pop-up over the screen's text).
func _check_overlaps(code: String, screen: String, root: Node, view: Vector2) -> void:
	var texts: Array = []      # [control, ink rect, order]
	var covers: Array = []     # [control, rect, order]: opaque things
	var order := 0
	for c in root.find_children("*", "Control", true, false):
		order += 1
		var ctl := c as Control
		if not ctl.is_visible_in_tree():
			continue
		if _opaque(ctl):
			covers.append([ctl, ctl.get_global_rect(), order])
		if _text(ctl).strip_edges() == "":
			continue
		var seen := _seen_rect(ctl, Rect2(Vector2.ZERO, view))
		var ink := _ink_rect(ctl).intersection(seen)
		if ink.size.x > 0.0 and ink.size.y > 0.0:
			texts.append([ctl, ink, order])
	for i in texts.size():
		for j in range(i + 1, texts.size()):
			var a: Control = texts[i][0]
			var b: Control = texts[j][0]
			var both: Rect2 = (texts[i][1] as Rect2).intersection(texts[j][1])
			if both.size.x < 2.0 or both.size.y < 2.0:
				continue
			if a.is_ancestor_of(b) or b.is_ancestor_of(a) or _layer(a) != _layer(b):
				continue
			if _covered_between(covers, texts[i], texts[j], both):
				continue
			_report(code, screen, "OVERLAP", a.get_class() + "/" + b.get_class(), "%s | %s" % [_text(a).left(24), _text(b).left(24)],
				"(at %d,%d, %dx%d)" % [both.position.x, both.position.y, both.size.x, both.size.y])


## Whether something opaque is drawn after the first text and under the
## second, covering where they meet.
static func _covered_between(covers: Array, first: Array, second: Array, where: Rect2) -> bool:
	var top: Control = second[0]
	for k in covers:
		var o: Control = k[0]
		if int(k[2]) <= int(first[2]) or (first[0] as Control) == o or o.is_ancestor_of(first[0]):
			continue
		if int(k[2]) > int(second[2]) and not o.is_ancestor_of(top):
			continue
		if (k[1] as Rect2).encloses(where):
			return true
	return false


## Draws over what's behind it: a panel with a solid background or a solid
## colour.
static func _opaque(ctl: Control) -> bool:
	if ctl is ColorRect:
		return (ctl as ColorRect).color.a >= 0.8
	if ctl is PanelContainer or ctl is Panel:
		var box := ctl.get_theme_stylebox("panel")
		return box is StyleBoxFlat and (box as StyleBoxFlat).bg_color.a >= 0.8 or box is StyleBoxTexture
	return false


static func _layer(ctl: Control) -> int:
	var p := ctl.get_parent()
	while p != null:
		if p is CanvasLayer:
			return (p as CanvasLayer).layer
		p = p.get_parent()
	return 0


## Where a control's letters are, roughly: its lines' width and height, placed
## by its alignment inside its box.
static func _ink_rect(ctl: Control) -> Rect2:
	var r := ctl.get_global_rect()
	if ctl is RichTextLabel:
		var rt := ctl as RichTextLabel
		return Rect2(r.position, Vector2(minf(rt.get_content_width(), r.size.x), minf(rt.get_content_height(), r.size.y)))
	var font := ctl.get_theme_font("font")
	var fs := ctl.get_theme_font_size("font_size")
	var text := _text(ctl)
	var w := 0.0
	var h := 0.0
	var halign := HORIZONTAL_ALIGNMENT_CENTER
	var valign := VERTICAL_ALIGNMENT_CENTER
	if ctl is Label:
		var l := ctl as Label
		var lines := maxi(l.get_visible_line_count(), 1)
		h = lines * font.get_height(fs) + (lines - 1) * l.get_theme_constant("line_spacing")
		w = minf(FitLabel.widest_line(text, font, fs), r.size.x)
		halign = l.horizontal_alignment
		valign = l.vertical_alignment
	elif ctl is Button:
		var bt := ctl as Button
		w = minf(FitLabel.widest_line(text, font, fs), r.size.x)
		h = minf(font.get_height(fs) * maxf(1.0, text.count("\n") + 1), r.size.y)
		halign = bt.alignment
	var x := r.position.x
	match halign:
		HORIZONTAL_ALIGNMENT_CENTER, HORIZONTAL_ALIGNMENT_FILL:
			x += (r.size.x - w) / 2.0
		HORIZONTAL_ALIGNMENT_RIGHT:
			x += r.size.x - w
		_:
			pass
	if ctl.is_layout_rtl() and halign in [HORIZONTAL_ALIGNMENT_LEFT, HORIZONTAL_ALIGNMENT_RIGHT]:
		x = r.position.x + r.end.x - x - w   # mirrored
	var y := r.position.y
	match valign:
		VERTICAL_ALIGNMENT_CENTER, VERTICAL_ALIGNMENT_FILL:
			y += (r.size.y - h) / 2.0
		VERTICAL_ALIGNMENT_BOTTOM:
			y += r.size.y - h
		_:
			pass
	return Rect2(x, y, w, minf(h, r.size.y))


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
