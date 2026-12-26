extends SceneTree
## Hash finds on the line and Forway's scientist (issue #721; Deovandski on
## #691). Hash finds come up only on Hash water, no market buys them, the Hash
## pieces are proof for an embassy's bounty, and the scientist's requests are
## the same in every game, monthly, closed on Forrday, paid three times the
## market, with XP.
##   godot --headless --path game -s res://tests/test_scientist.gd

const SaveManagerScript := preload("res://scripts/autoload/save_manager.gd")

var _failures := 0


func _init() -> void:
	_test_finds_data()
	_test_finds_roll()
	_test_not_sold()
	_test_proof()
	_test_requests()
	_test_hand_over()
	_test_forrday()
	_test_quest()
	_test_quest_ends()
	_check(SaveManagerScript.VERSION >= 61, "the save knows the scientist (version 61)")
	if _failures == 0:
		print("SCIENTIST OK")
	quit(1 if _failures > 0 else 0)


func _finds() -> Array:
	return Junk.items().filter(func(e): return bool(e.get("hash", false)))


func _test_finds_data() -> void:
	var ids := _finds().map(func(e): return str(e.id))
	for id in ["junk_hash_rakuja_vine", "junk_hash_cocona", "junk_hash_steen_stick", "junk_hash_lakata_cap", "junk_hash_wooly_tuft", "junk_hash_winga_feather", "junk_hash_egua_hoof"]:
		_check(ids.has(id), "%s is a Hash find (the lore's Q16)" % id)
		_check(FishCatalog.art(id, 16) != null and FishCatalog.art(id, 32) != null, "%s has its pictures" % id)
	var glow := Junk.entry("junk_kumurso_glow")
	_check(not glow.is_empty() and (glow.places as Array) == ["Flatland"] and not Junk.sold_at_markets("junk_kumurso_glow"), "the Kumurso glow: only at Flatland's lake, only the scientist buys it")
	_check(Junk.is_proof("junk_hash_wooly_tuft") and not Junk.is_proof("junk_hash_cocona"), "the pieces are proof; the flora isn't")


func _test_finds_roll() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var finds := 0
	var plain := 0
	for i in 3000:
		var j := Junk.roll("ocean", "Sanbi", "summer", rng, {"junk": 1.0}, 1.0, 1)
		if j.is_empty():
			continue
		if bool(j.get("hash", false)):
			finds += 1
		else:
			plain += 1
	_check(finds > 0 and plain > finds, "on band-1 water, some of the junk is a Hash find (%d of %d)" % [finds, finds + plain])
	rng.seed = 7
	var none := 0
	for i in 2000:
		var j := Junk.roll("ocean", "Sanbi", "summer", rng, {"junk": 1.0}, 1.0, 4)
		if bool(j.get("hash", false)):
			none += 1
	_check(none == 0, "never on band-4 water")
	rng.seed = 7
	var plain_pool := 0
	for i in 2000:
		var e := Junk.pick_item("junk", "ocean", "Sanbi", "summer", rng)
		if bool(e.get("hash", false)):
			plain_pool += 1
	_check(plain_pool == 0, "Hash finds never come up in the plain junk")


func _test_not_sold() -> void:
	var data := Junk.catch_data(Junk.entry("junk_hash_cocona"), 10, "Sanbi")
	_check(not Market.buys_piece("Sanbi", data), "no market buys a Hash find")
	var bag := Backpack.new(Vector2i(9, 9))
	bag.place(bag.add_to_hand("junk_hash_cocona", 0, data), Vector2i(0, 0))
	_check(Junk.pieces(bag).is_empty(), "the cleanup bounty doesn't take Hash flora")


func _test_proof() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	save.pearls = 0
	var bag := Bags.backpack(save.play)
	for i in 3:
		var p := bag.add_to_hand("junk_hash_wooly_tuft", 0, Junk.catch_data(Junk.entry("junk_hash_wooly_tuft"), 6, "Sanbi"))
		bag.place(p, bag.first_fit(p))
	_check(Junk.proofs(bag).size() == 3, "three Hash pieces carried")
	_check(Junk.hand_in_proof(save, bag, "Sanbi") == Junk.proof_pearls() and int(save.pearls) == Junk.proof_pearls(), "an embassy pays the proof bounty")
	Junk.hand_in_proof(save, bag, "Sanbi")
	_check(Junk.proof_left(save, "Sanbi") == 0 and Junk.hand_in_proof(save, bag, "Sanbi") == -1, "two a day at each embassy")
	_check(Junk.hand_in_proof(save, bag, "Forway") > 0, "another embassy still pays")


func _test_requests() -> void:
	var a: Dictionary = SaveManagerScript.default_data()
	var b: Dictionary = SaveManagerScript.default_data()
	a.play.day = 30
	b.play.day = 30
	b.pearls = 99999
	_check(Science.requests(a) == Science.requests(b), "the same requests in every game")
	var reqs := Science.requests(a)
	_check(reqs.size() == int(Science.config().requests), "this month's requests (%d)" % reqs.size())
	for r in reqs:
		_check(not (r.items as Array).is_empty(), "%s asks for something" % r.id)
	var later: Dictionary = SaveManagerScript.default_data()
	later.play.day = 30
	var d := VrakiDate.of(30)
	var month_days := int(VrakiDate.months()[int(d.month_index)].days)
	later.play.day = 30 + month_days
	_check(Science.requests(later) != reqs, "next month, new requests")
	_check(Science.month_key(30) == Science.month_key(31) or int(VrakiDate.of(31).day) == 1, "a month's requests last the month")
	var kinds := []
	for r in reqs:
		for it in r.items:
			if Junk.is_junk(str(it.id)):
				kinds.append("find")
			elif FishCatalog.entry(str(it.id)).has("hash_of"):
				kinds.append("hash")
	_check(kinds.has("find") and kinds.has("hash"), "the requests ask for Hash fish and Hash finds too")


func _test_hand_over() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	save.play.day = 30
	if VrakiDate.is_rest_day(30):
		save.play.day = 31
	save.pearls = 0
	var bag := Bags.backpack(save.play)
	bag.size = Vector2i(14, 16)
	var r: Dictionary = Science.requests(save)[0]
	_check(not Science.can_hand_over(save, bag, r), "nothing carried: can't hand it over")
	for it in r.items:
		for i in int(it.count):
			var id := str(it.id)
			var data := {"fish": id, "quality": 0, "size_cm": 30.0, "value": 10, "place": "Forway"}
			var p := bag.add_to_hand(id, 0, data)
			_check(bag.place(p, bag.first_fit(p)), "%s fits" % id)
	_check(Science.can_hand_over(save, bag, r), "all of it carried: ready")
	var xp_before := int(Skills.progress(save).xp) + int(Skills.progress(save).level) * 1000
	var got := Science.hand_over(save, bag, r)
	_check(not got.is_empty() and int(got.pearls) > 0 and int(save.pearls) == int(got.kept), "paid (%s)" % str(got))
	_check(int(got.xp) > 0 and int(Skills.progress(save).xp) + int(Skills.progress(save).level) * 1000 > xp_before, "and XP (Deovandski: \"Yes\")")
	_check(Science.done(save, r) and not Science.can_hand_over(save, bag, r), "once a month")
	_check(bag.fish().is_empty(), "the pieces left the backpack")


func _test_forrday() -> void:
	var day := 1
	while not VrakiDate.is_rest_day(day):
		day += 1
	_check(not Science.open_on(day) and Science.open_on(day + 1), "closed on Forrday (Deovandski: \"Yes\")")


## Pinned as a quest (Deovandski, 2026-12-26): it says what she wants and how
## much of it he carries, and handing it over finishes it.
func _test_quest() -> void:
	var save := _quest_save()
	var requests := Science.requests(save)
	var r: Dictionary = requests[0]
	_check(Science.quest_of(save, r).is_empty(), "a request isn't a quest by itself")
	var id := Science.add_quest(save, r)
	var q := Quests.find(save, id)
	_check(bool(q.tracked) and not bool(q.news), "pinned: a tracked quest, with no gold dot for his own press")
	_check(Science.add_quest(save, r) == id and Quests.list(save).size() == 1, "pinned twice, it's one quest")
	var all := 0
	for it in r.items:
		all += int(it.count)
	var v := Quests.view(save, q)
	_check(r.items.all(func(it): return Science.item_name(str(it.id)) in str(v.title)), "its title names what she wants (%s)" % v.title)
	_check(v.progress == [0, all] and str(v.text).count("%s") == (v.amounts as Array).size(), "nothing carried yet (%s)" % str(v.progress))
	var bag := Bags.backpack(save.play)
	bag.size = Vector2i(14, 16)
	_carry(bag, str(r.items[0].id), int(r.items[0].count) + 1)
	_check(Science.carried(bag, str(r.items[0].id)).size() == int(r.items[0].count) + 1, "one more than she asks for fits")
	save.play.backpack = bag.to_dict()
	save.play.bag = str(Bags.all().back().id)
	_check(int(Quests.view(save, q).progress[0]) == int(r.items[0].count), "more than she asks for doesn't count (%s)" % str(Quests.view(save, q).progress))
	for it in (r.items as Array).slice(1):
		_carry(bag, str(it.id), int(it.count))
	save.play.backpack = bag.to_dict()
	v = Quests.view(save, q)
	_check(v.progress == [all, all] and str(q.state) == Quests.OPEN, "all of it carried: full, and still open until she has it (%s)" % str(v.progress))
	var got := Science.hand_over(save, bag, r)
	_check(str(q.state) == Quests.DONE and not bool(q.tracked) and int(q.paid) == int(got.kept), "handed over: done, off the map, with what she paid")
	_check(Science.add_quest(save, r) == -1, "a request handed over can't become a quest")
	_check(Science.hand_over(save, bag, requests[1]).is_empty() and Science.quest_of(save, requests[1]).is_empty(), "the other requests stay as they were")
	# Five tracked already: a quest all the same, waiting in the Journal.
	for a in Quests.achievements_open(save).slice(0, Quests.MAX_TRACKED):
		Quests.add_achievement(save, str(a.id))
	var sixth := Science.add_quest(save, requests[1])
	_check(sixth > 0 and not bool(Quests.find(save, sixth).tracked), "with five tracked, it's a quest but not tracked")


## It lasts until her last open day of the month, then it's over.
func _test_quest_ends() -> void:
	var save := _quest_save()
	var day := int(save.play.day)
	var last := Science.last_day(day)
	_check(Science.month_key(last) == Science.month_key(day) and Science.open_on(last), "its last day is in the month, and she's open")
	var after := last + 1
	while Science.month_key(after) == Science.month_key(day):
		_check(not Science.open_on(after), "she's closed every day after it, to the month's end")
		after += 1
	var forrday_ends := 0
	for m in range(1, 1200):
		if Science.month_key(m) != Science.month_key(m + 1):
			_check(Science.last_day(m) <= m and Science.open_on(Science.last_day(m)), "month ending on day %d has a last open day" % m)
			forrday_ends += 1 if VrakiDate.is_rest_day(m) else 0
	print("  months ending on Forrday: %d" % forrday_ends)
	var r: Dictionary = Science.requests(save)[0]
	var q := Quests.find(save, Science.add_quest(save, r))
	save.play.day = last
	Quests.refresh(save)
	_check(str(q.state) == Quests.OPEN, "still open on its last day")
	save.play.day = last + 1
	Quests.refresh(save)
	_check(str(q.state) == Quests.FAILED and not bool(q.tracked) and bool(q.news), "the day after, it's over, and the Journal says so")
	_check(str(Quests.view(save, q).title) != "" and not "%s" in str(Quests.view(save, q).text), "and it still reads")


func _quest_save() -> Dictionary:
	var save: Dictionary = SaveManagerScript.default_data()
	save.play.quests.intro = {"stage": IntroQuests.stages().size(), "end": true}
	save.play.day = 30
	while VrakiDate.is_rest_day(int(save.play.day)):
		save.play.day += 1
	return save


func _carry(bag: Backpack, id: String, n: int) -> void:
	for i in n:
		var p := bag.add_to_hand(id, 0, {"fish": id, "quality": 0, "size_cm": 10.0, "value": 10, "place": "Forway"})
		bag.place(p, bag.first_fit(p))


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: " + what)
