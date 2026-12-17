class_name DebugSaves
extends RefCounted
## Debug › Ready-made saves (issue #322; Deovandski, 2026-12-06): games set a
## few days before the big moments and endings, plus one with tons of money
## and one with tons of debt, to load and play-test.
##
## They're built here from a fresh game rather than kept as files, so they
## always match the current save format (it changes freely until the Official Alpha) and
## the current data (dates, loan rules). Loading one keeps the settings and
## the test screens' results, and first copies the player's own save to
## user://save.before_debug.json, once, so Restore brings it back.
##
##   for s in DebugSaves.list(): print(s.id, " ", s.name)
##   DebugSaves.load_into(SaveManager, "threat")
##   DebugSaves.restore(SaveManager)

const BACKUP := "user://save.before_debug.json"
## Every region's loan shark, for the debt-heavy saves.
const REGIONS := ["sanbi", "tolerideme", "freeish", "gandew"]


## [{"id", "name", "about"}] in menu order.
static func list() -> Array:
	return [
		{"id": "good_ending", "name": TranslationServer.translate("3 days before the good ending"), "about": TranslationServer.translate("Asa 1st, 1025 A.G. is three nights away, with no debts and a full purse. Sleep three times.")},
		{"id": "threat", "name": TranslationServer.translate("Before the sharks' threat"), "about": TranslationServer.translate("A shark loan is long overdue and the danger is high: each night the sharks may threaten Itanema.")},
		{"id": "game_over", "name": TranslationServer.translate("3 days before game over"), "about": TranslationServer.translate("The sharks threatened Itanema 8 days ago and he can't pay: three nights left before they take her.")},
		{"id": "shark_due", "name": TranslationServer.translate("3 days before a shark loan is due"), "about": TranslationServer.translate("A 500 pearl shark loan at Sanbi falls due in three days.")},
		{"id": "festival", "name": TranslationServer.translate("3 days before the White Roundie festival"), "about": TranslationServer.translate("At Freeish, three days before the festival starts there.")},
		{"id": "no_steen", "name": TranslationServer.translate("A night before Steen withdrawal"), "about": TranslationServer.translate("Sinoi has gone 6 days without Steen and has none left. One more night and he's withdrawn; buy some at the market to bring him back.")},
		{"id": "forway_call_in", "name": TranslationServer.translate("A night before Forway calls in the debt"), "about": TranslationServer.translate("Sinoi borrowed 200 pearls from Forway 29 days ago and never paid. One more night and the guards come for his belongings.")},
		{"id": "debt_both", "name": TranslationServer.translate("Behind on Forway and a shark"), "about": TranslationServer.translate("Forway's notice has come and a Sanbi shark loan is two days late, with little in the purse: the map shows Sinoi's status and both cards.")},
		{"id": "collapse", "name": TranslationServer.translate("A timehunk before Sinoi collapses"), "about": TranslationServer.translate("Five days without sleep but one timehunk, with energy to fish: one more timehunk on a trip and he collapses.")},
		{"id": "true_king", "name": TranslationServer.translate("Three Sanbi before the True Sanbi King"), "about": TranslationServer.translate("Every species is in the Journal and 97 Sanbi are caught, at Sanbi. Catch three more, then fish the Sanbi ocean: the next bite is the King.")},
		{"id": "rich", "name": TranslationServer.translate("Tons of money"), "about": TranslationServer.translate("A million pearls and no debts.")},
		{"id": "debt", "name": TranslationServer.translate("Tons of debt"), "about": TranslationServer.translate("A big Forway loan and a shark loan in every region, with an empty purse.")},
	]


## The ready-made game `id`, built on `base` (the current save: its settings
## and test results are kept). {} for an unknown id.
static func build(id: String, base: Dictionary) -> Dictionary:
	var save: Dictionary = base.duplicate(true)
	CatchLog.clear(save)
	save.journal = {}
	Trip.begin_game(save)
	var play: Dictionary = save.play
	play.intro_seen = true
	play.guide = FirstCatch.DONE   # no first-catch nudge in a ready-made game (#724)
	play.dev = true   # a ready-made game earns no achievements (#731)
	play.ready_made = true   # and starting it again erases everything (#726)
	var l: Dictionary = play.loans
	match id:
		"good_ending":
			play.day = GoodEnding.day() - 3
			save.pearls = 20000
		"threat":
			play.day = 40
			save.pearls = 30
			# Borrowed on day 20 and 10 days late: the danger is high (Loans.danger).
			l.sharks["sanbi"] = {"owed": 2500.0, "due_day": 30, "late": 10}
		"game_over":
			play.day = 40
			save.pearls = 30
			l.sharks["sanbi"] = {"owed": 2500.0, "due_day": 25, "late": 15}
			l.threatened = play.day - (Loans.threat_days() - 2)   # paid by the day after tomorrow, or lost
		"shark_due":
			play.day = 20
			save.pearls = 150
			l.sharks["sanbi"] = {"owed": 500.0, "due_day": play.day + 3, "late": 0}
		"festival":
			play.day = maxi(Roundies.next_festival(1) - 3, 1)
			save.location = Roundies.festival_place()
			save.pearls = 300
		"no_steen":
			# Issue #435: the craving's last day, one night from the plateau.
			save.pearls = 100
			play.steen = {"sticks": 0, "without": int(Steen.stage_for(99).get("from", 7)) - 1}
		"forway_call_in":
			# Issue #327: warned, and one night short of the 30 days unpaid.
			play.day = 40
			save.pearls = 80
			var idle := int(ForwayDebt.rules().get("default_days", 30)) - 1
			var since: int = int(play.day) - idle
			l.forway = {"owed": 290.0, "since_day": since, "borrowed": 200, "last_paid": since, "warned_day": since + 15}
			# At Forway, so the guards' letter lands that night (Winga mail, issue #680).
			save.location = "Forway"
		"debt_both":
			# Issue #476: debt to both at once, both behind.
			play.day = 30
			save.pearls = 40
			l.forway = {"owed": 460.0, "since_day": 10, "borrowed": 200, "last_paid": 12, "warned_day": 27}
			l.sharks["sanbi"] = {"owed": 650.0, "due_day": play.day - 2, "late": 2}
		"collapse":
			# Issue #814: up for five days but one timehunk (180 minutes).
			play.day = 20
			save.pearls = 120
			play.energy = Skills.max_energy(save)
			play.woke = Awake.now(save) - (Awake.collapse_days() * TimeKeeper.DAY - 180.0)
		"true_king":
			# Issue #690: one of every species in the Journal, three Sanbi short of 100.
			save.location = "Sanbi"
			save.pearls = 500
			save["true_king"] = {}
			var now := Time.get_datetime_string_from_system(true)
			for f in TrueKing.species():
				var n: int = int(TrueKing.config().get("sanbi_needed", 100)) - 3 if str(f.id) == "sanbi" else 1
				for i in n:
					Journal.record(save.journal, {"fish": str(f.id), "quality": 0, "size_cm": float((f.size_cm as Array)[0]), "caught_at": now})
		"rich":
			save.pearls = 1000000
		"debt":
			save.pearls = 0
			l.forway = {"owed": 50000.0, "since_day": 1}
			for region in REGIONS:
				l.sharks[region] = {"owed": 500.0, "due_day": play.day + 10, "late": 0}
		_:
			return {}
	# He wakes rested on the day the save starts (issue #814), except in the
	# one that's about him collapsing.
	if id != "collapse":
		Awake.slept(save)
	Achievements.add_to_set(save, "places", str(save.location))
	return save


## Loads ready-made game `id` (backing up the player's own save first, once).
static func load_into(manager: Node, id: String) -> bool:
	var fresh := build(id, manager.data)
	if fresh.is_empty():
		return false
	if not FileAccess.file_exists(BACKUP) and FileAccess.file_exists(manager.save_path):
		DirAccess.copy_absolute(manager.save_path, BACKUP)
	manager.data = fresh
	manager.save_local()
	manager.changed.emit()
	return true


static func has_backup() -> bool:
	return FileAccess.file_exists(BACKUP)


## Brings the player's own save back (from before the first ready-made one).
static func restore(manager: Node) -> bool:
	if not has_backup():
		return false
	var result: Dictionary = manager.apply_json(FileAccess.get_file_as_string(BACKUP), 0)
	if not result.ok:
		return false
	manager.save_local()
	DirAccess.remove_absolute(BACKUP)
	return true
