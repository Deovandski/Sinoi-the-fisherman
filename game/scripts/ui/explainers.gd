class_name Explainers
extends RefCounted
## What hold-to-explain says (issue #247), in one place so the map, the
## trips and the market say it the same way. Plain words, short sentences:
## what it is, then what to do with it. Each returns the dictionary
## ExplainDialog shows.

static func _t(text: String) -> String:
	return TranslationServer.translate(text)


static func _card(title: String, text: String, icon: Texture2D = null) -> Dictionary:
	return {"title": title, "text": text, "icon": icon}


# --- The map and the trips ---------------------------------------------------------------

## The loan sharks' card: the shark and the bar above him.
static func danger(save: Dictionary) -> Dictionary:
	if Loans.threatened(save):
		return _card(TranslationServer.translate("The loan sharks"), TranslationServer.translate("The loan sharks threatened Itanema. Pay back everything you owe before the last day, or they'll take her. The bar shows how many days are left."))
	return _card(TranslationServer.translate("The loan sharks"), TranslationServer.translate("You borrowed from a loan shark. Pay it back at a loan shark in the same region before it's due. Once a loan is late, the bar fills: green, then amber, then red. The fuller it is, the likelier the sharks threaten Itanema at night. Fake Skin, a nari gel, hides Sinoi for a few nights, but it makes them angrier. Tap the card for every loan shark, and to ask one for more time."))


## Asking a loan shark for more time (issue #399).
static func plea() -> Dictionary:
	return _card(TranslationServer.translate("Ask for more time"), TranslationServer.translate("Sinoi can't write, so he draws a plea and sends it by Winga mail, from any Forway embassy. The farther the shark, the longer the answer takes. The sharks are patient at first, but each time they say yes the debt goes up more, and they say yes less often."))


## The journal button on the map (issue #401).
static func journal() -> Dictionary:
	return _card(TranslationServer.translate("Journal"), TranslationServer.translate("Every kind of fish Sinoi has caught: how many, the biggest, the best, and a line about each from the World Lore."), HudIcons.journal())


static func backpack() -> Dictionary:
	return _card(TranslationServer.translate("Backpack"), TranslationServer.translate("Everything Sinoi carries: his fish and his gear. The number is how many fish are in it. Open it to move things around; a better backpack has more tabs."), HudIcons.backpack())


static func level(save: Dictionary) -> Dictionary:
	var waiting := int(Skills.progress(save).points) > 0
	return _card(TranslationServer.translate("Sinoi's level"), TranslationServer.translate("Every fish Sinoi lands gives him experience. Each new level gives a skill point. When the icon is gold, a point is waiting to be spent."), HudIcons.level(waiting))


static func money() -> Dictionary:
	return _card(TranslationServer.translate("Money"), TranslationServer.translate("Sinoi's money, counted in balls: pearls, then amethysts, aquamarines and sapphires. Open it to see what each ball is worth."), Money.icon("pearl", 9))


static func energy(save: Dictionary = {}) -> Dictionary:
	return _card(TranslationServer.translate("Energy"), TranslationServer.translate("Sinoi's battery drains as he fishes: a full one lasts %d timehunks. When it's empty, the trip ends. Sleeping charges it again.") % Skills.max_energy(save) + " " + TranslationServer.translate("%d%% left.") % Battery.percent(Battery.fraction_of(save)), HudIcons.icon("face"))


static func season(save: Dictionary) -> Dictionary:
	var s := Seasons.now(save)
	return _card(Seasons.label(s), TranslationServer.translate("The season changes which fish bite and what the weather is like. It opens the calendar."), Seasons.icon(s))


static func date() -> Dictionary:
	return _card(TranslationServer.translate("Today"), TranslationServer.translate("The date in the Vraki calendar. A new day starts when Sinoi sleeps. It opens the calendar."))


## The map footer's day button: the season and the day in one (issue #490).
static func today(save: Dictionary) -> Dictionary:
	var s := Seasons.now(save)
	var day := int(save.get("play", {}).get("day", 1))
	return _card("%s - %s" % [Seasons.label(s), VrakiDate.short(day)], TranslationServer.translate("The season and the date in the Vraki calendar. A new day starts when Sinoi sleeps, and the season changes which fish bite and what the weather is like. It opens the calendar."), Seasons.icon(s))


static func weather(save: Dictionary) -> Dictionary:
	var day := int(save.get("play", {}).get("day", 1))
	var kind := Weather.at(day, str(save.get("location", "")))
	return _card(Weather.label(kind), TranslationServer.translate("Today's weather where Sinoi is. It changes which fish bite and how hard they fight. Open it to see more."), Weather.icon(kind))


## The place pop-up's buttons: "market", "inn", "home", "embassy", "shark", "barter", "guild", "styles", "eat", "craft".
static func place(kind: String) -> Dictionary:
	match kind:
		"market":
			return _card(TranslationServer.translate("Market"), TranslationServer.translate("The town's market: sell fish, buy gear, camps, Steen and Eguas, see the tailor or eat. A ! means it buys Hash fish."), HudIcons.icon("market"))
		"inn":
			return _card(TranslationServer.translate("Inn"), TranslationServer.translate("Sleep here to end the day and fill your energy. Better rooms cost more and give more."), HudIcons.icon("inn"))
		"home":
			return _card(TranslationServer.translate("Home"), TranslationServer.translate("Sinoi's home in Sanbi: Itanema, the toys you carry to give her, and his bed, free, to end the day and fill your energy."), HudIcons.icon("home"))
		"embassy":
			return _card(TranslationServer.translate("Forway embassy"), TranslationServer.translate("Borrow money from Forway, with no deadline. While you owe it, Forway takes part of every sale. You can also pay it back here, and hand in Hash fish for bounties. Closed on Forrday."), HudIcons.icon("embassy"))
		"shark":
			return _card(TranslationServer.translate("Loan shark"), TranslationServer.translate("Borrow money fast. Pay it back on time, or the sharks get dangerous."), HudIcons.icon("shark"))
		"barter":
			return _card(TranslationServer.translate("Barter with a Cruro"), TranslationServer.translate("There's no market here. A Cruro trades fish for other fish or treasures, a few offers a day."), HudIcons.icon("barter"))
		"guild":
			return _card(TranslationServer.translate("Half-Cruro guild"), TranslationServer.translate("Kiko and Zico's house for Cruros who left the swamp. They always need something, and they remember who helps."), HudIcons.icon("guild"))
		"styles":
			return _card(TranslationServer.translate("Tailor shop"), TranslationServer.translate("The kingdom's tailors dress up the game: new looks bought with balls, for the buttons and the mini-games. They don't take up backpack space, and you can switch back any time. Each kingdom sells its own."), HudIcons.icon("styles"))
		"science":
			return _card(TranslationServer.translate("Scientist"), TranslationServer.translate("Forway's scientist posts a few requests each month: a combo of fish or Hash finds. Bring all of one at once and she pays three times Forway's market for them, and you learn from it. Closed on Forrday."), HudIcons.icon("science"))
		"eat":
			return _card(TranslationServer.translate("Restaurant"), TranslationServer.translate("The town's own dishes, from the World Lore. A meal here gives energy back now; a snack taken away is eaten during the next fishing trip."), HudIcons.icon("eat"))
		"prayer":
			return _card(TranslationServer.translate("Safe Fishing Prayer"), TranslationServer.translate("Every day people drum and chant on the Sanbi docks so the sea listens. Join in once a day: drum the village's call back, and if the sea hears, every fish fight that day starts a little fuller."), HudIcons.icon("prayer"))
		"craft":
			return _card(TranslationServer.translate("Craft"), TranslationServer.translate("Make something out of the junk that comes up on the line: rope, ink, bait, a ring. Each craft takes a timehunk of his time and energy, and a mini-game decides how it comes out."), HudIcons.icon("craft"))
	return {}


static func where() -> Dictionary:
	return _card(TranslationServer.translate("Where"), TranslationServer.translate("The kind of water to fish in. Each one has its own fish."))


static func when() -> Dictionary:
	return _card(TranslationServer.translate("When"), TranslationServer.translate("The Time Keeper tells the time in half timehunks. It moves as you fish and wait for a bite: from Monnalow it's night, with harder fish, like the Hash fish, that pay more. Open the watch for more."), HudIcons.icon("night"))


static func go_fishing() -> Dictionary:
	return _card(TranslationServer.translate("Go fishing"), TranslationServer.translate("Pay the fee and fish here until your energy runs out."))


## Waterfall's elevator and Cliff Walk (issue #848; City.md › Waterfall).
static func elevator() -> Dictionary:
	return _card(TranslationServer.translate("Elevator"), TranslationServer.translate("The Elevator Guild's elevators run up and down the cliff in about 12 minutes. 20 pearls a person, and the fish in your backpack ride as goods: a pearl for every 3 kg."))


static func cliff_walk(cost: Dictionary) -> Dictionary:
	return _card(TranslationServer.translate("Cliff Walk"), TranslationServer.translate("10,764 steps carved into the cliff, 20 cm each. Free, but it takes about %d minutes and %s energy bars.") % [int(cost.get("minutes", 0)), String.num(float(cost.get("bars", 0.0)), 1)])


static func travel() -> Dictionary:
	return _card(TranslationServer.translate("Travel"), TranslationServer.translate("Go to this place. Turn the reel to pick how: the kingdom's Shared Wagon (or Shared Boat at sea) for the plain fare, walking for free but slower, a Private Wagon with a bunk and an escort, or, with an Egua, riding it. Sometimes merchants offer a free ride. The fare counts every circle on the way."))


## The road (issue #253): the journey screen's Turn back button and the trip's days.
## Merchant hearts (issue #282).
static func hearts(place_name: String, hearts: int, chance: float) -> Dictionary:
	return _card(TranslationServer.translate("Merchant hearts"), TranslationServer.translate("Every pearl of fish Sinoi sells here makes friends with %s's merchants, and every 100 pearls fill a heart, up to 10. Hearts never go away. The more hearts, the likelier the merchants offer him a free ride in town: %d%% a day here now.") % [place_name, roundi(chance * 100.0)])


## His energy on the road (#783).
static func road_energy(save: Dictionary) -> Dictionary:
	return _card(TranslationServer.translate("Energy"), TranslationServer.translate("Each circle of the road drains %d%% of Sinoi's battery. Where he sleeps sets how full he wakes: the better the bed, the more.") % maxi(Battery.share(Travel.energy_per_circle(), save), 1) + " " + TranslationServer.translate("%d%% left.") % Battery.percent(Battery.fraction_of(save)), HudIcons.icon("face"))


static func road() -> Dictionary:
	return _card(TranslationServer.translate("On the road"), TranslationServer.translate("Each circle is a day on the road and a night: by a campfire, at a road inn or under the stars. Main roads between the kingdoms are cheaper and have more inns. Things happen on the road, good and bad. Danger sense warns you ahead. Turn back if you change your mind."))


# --- The market ------------------------------------------------------------------------------

## The Market's menu (Deovandski, 2026-12-13): what each section sells.
static func market_section(id: String) -> Dictionary:
	match id:
		"fishing_store":
			return _card(MarketMenu.section_name(id), TranslationServer.translate("Rods, reels and tackle, from the town's merchants: the ones Sinoi makes friends with by selling his fish here (the hearts)."), MarketMenu.section_icon(id))
		"camping":
			return _card(MarketMenu.section_name(id), TranslationServer.translate("Camps to sleep in on the road, and bigger backpacks."), MarketMenu.section_icon(id))
		"steen", "eguas":
			var card := stall(id)
			card["title"] = MarketMenu.section_name(id)
			card["icon"] = MarketMenu.section_icon(id)
			return card
	return _card(MarketMenu.section_name(id), TranslationServer.translate("Sell fish here, and the treasures and gifts he's found. Prices change every day, and every market pays its own. A ! means it buys Hash fish."), MarketMenu.section_icon(id))


static func stall(tab: String) -> Dictionary:
	match tab:
		"fish":
			return _card(TranslationServer.translate("Fish"), TranslationServer.translate("Move fish up onto the buyer's crate to sell them. The chips show today's prices here. Fish left in your backpack are kept."))
		"rods":
			return _card(TranslationServer.translate("Rods"), TranslationServer.translate("Move a rod down into your backpack to buy it. It replaces yours. Heavier rods land bigger fish; better balls make fights easier."))
		"reels":
			return _card(TranslationServer.translate("Reels"), TranslationServer.translate("A reel gives every hooked fish a head start. Move one down to buy it; it replaces yours."))
		"tackle":
			return _card(TranslationServer.translate("Tackle"), TranslationServer.translate("Small extras: better fish, more money, rarer fish. Sinoi can carry one of each."))
		"bags":
			return _card(TranslationServer.translate("Backpacks"), TranslationServer.translate("A better backpack has more tabs, each the same size: more room for fish. Pick one and your backpack gets its tabs."))
		"camps":
			return _card(TranslationServer.translate("Camps"), TranslationServer.translate("What Sinoi sleeps in on the road. Move one down to buy it; a better camp means more energy in the morning. Move one of yours up to sell it back for half."))
		"eguas":
			return _card(TranslationServer.translate("Eguas"), TranslationServer.translate("An Egua carries Sinoi and his things: cheaper trips, saddlebags for the backpack, and less trouble on the road. Keeping one costs a pearl a night."))
		"steen":
			return _card(TranslationServer.translate("Steen"), TranslationServer.translate("Sinoi chews a bundle of Steen every morning by himself. Without it he gets worse each day: harder fights, bad sleep, then poor prices. It costs more the farther a market is from Sanbi."))
		"trinkets":
			return _card(TranslationServer.translate("Trinkets"), TranslationServer.translate("Gifts and treasures you've found. Pick one to add it to the sale."))
	return {}


## Sinoi's Steen habit (issue #435): how far gone he is and what he carries.
static func steen(save: Dictionary) -> Dictionary:
	var n := Steen.sticks(save)
	var left: String = TranslationServer.translate_plural("He has Steen for %d more day.", "He has Steen for %d more days.", n) % n if n > 0 else TranslationServer.translate("He has no Steen left: buy some at a market.")
	return _card(Steen.stage_name(save), Steen.stage_about(save) + " " + left, HudIcons.icon("steen"))


## How long Sinoi has been up (issue #814): the stage, and how long until he collapses.
static func awake(save: Dictionary) -> Dictionary:
	var st := Awake.stage(save)
	var left := maxf(Awake.collapse_days() - Awake.days(save), 0.0)
	var text := TranslationServer.translate(str(st.get("about", "")))
	if left < Awake.collapse_days():
		text += " " + TranslationServer.translate("He collapses in about %s days without sleep.") % String.num(snappedf(left, 0.5), 1)
	return _card(TranslationServer.translate(str(st.get("name", ""))), text, HudIcons.icon("zzz"))


static func all_fish() -> Dictionary:
	return _card(TranslationServer.translate("All fish"), TranslationServer.translate("Moves every fish this market buys onto the crate."))


static func deal() -> Dictionary:
	return _card(TranslationServer.translate("Deal"), TranslationServer.translate("Sells and buys everything on the counter at once. Nothing happens until you press it."))


## Forway's line in the market (issue #373).
static func forway_cut(share: float) -> Dictionary:
	return _card(TranslationServer.translate("Forway's cut"), TranslationServer.translate("While Sinoi owes Forway, Forway takes %d%% of everything he sells, and it pays off the loan. The bar shows how much is paid. With something on the counter, the green part is what selling it would pay off.") % roundi(share * 100.0))


## The market's trash can (issue #374).
static func trash() -> Dictionary:
	return _card(TranslationServer.translate("Throw away"), TranslationServer.translate("Put one of Sinoi's fish on the red square to throw it away for good: handy for fish no market here wants. Gear can't be thrown away."))


static func help_box() -> Dictionary:
	return _card("?", TranslationServer.translate("Put a fish or a piece of gear here to learn about it. Gear is compared with what Sinoi carries."))


## A piece on the counter or in the backpack: a fish's stats and today's
## price, or a piece of gear compared with the one Sinoi carries.
static func piece(save: Dictionary, place: String, p: Dictionary) -> Dictionary:
	var item := str(p.get("item", ""))
	if Gear.is_gear(item):
		return gear(save, p)
	return fish(save, place, p)


static func fish(save: Dictionary, place: String, p: Dictionary) -> Dictionary:
	var data: Dictionary = p.get("data", {})
	var id := str(data.get("fish", p.get("item", "")))
	var f := FishCatalog.entry(id)
	var item := FishCatalog.plain_item(str(p.get("item", "")))
	if bool(data.get("young", false)) or item.ends_with(FishCatalog.YOUNG_SUFFIX):
		f = FishCatalog.young(f)
	elif bool(data.get("legend", false)) or item.ends_with(FishCatalog.LEGEND_SUFFIX):
		f = FishCatalog.entry(id + FishCatalog.LEGEND_SUFFIX)
	var names: Array = FishCatalog.rewards().get("quality_names", ["Normal"])
	var rows := []
	rows.append([TranslationServer.translate("Quality"), _t(str(names[clampi(int(data.get("quality", 0)), 0, names.size() - 1)]))])
	rows.append([TranslationServer.translate("Size"), "%.0f cm" % float(data.get("size_cm", 0))])
	var weight := Gear.fish_weight(f)
	var rod := Gear.effects(Bags.backpack(save.play))
	rows.append([TranslationServer.translate("Weight"), _t(Gear.weight_name(weight))])
	rows.append([TranslationServer.translate("Your rod"), TranslationServer.translate("lands it") if Gear.can_land(rod, f) else TranslationServer.translate("too heavy")])
	var out := {"title": FishCatalog.piece_name(p), "icon": FishCatalog.art(str(p.get("item", id)), 16), "text": _t(str(f.get("lore", ""))), "rows": rows}
	if Pocket.is_auto(id):   # used by himself (issue #510)
		out.text = Pocket.when(id) + " " + str(out.text)
	if bool(data.get("shiny", false)) or str(p.get("item", "")).ends_with(FishCatalog.SHINY_SUFFIX):   # issue #360
		out.text = TranslationServer.translate("A shiny one from Fost Run: the same fish, but some markets pay more for its looks, and Cruros like it less.") + " " + str(out.text)
	if Market.has_market(place):
		var d := data.duplicate()
		d["fish"] = id
		var price := Market.price_today(save, d, place)
		if price <= 0:
			rows.append([TranslationServer.translate("Here"), TranslationServer.translate("not wanted")])
		else:
			var change := roundi((Market.swing(int(save.play.get("day", 1)), place, id) - 1.0) * 100.0)
			rows.append([TranslationServer.translate("Today here"), ("+%d%%" % change) if change >= 0 else ("%d%%" % change)])
			out["price"] = price
	return out


## A piece of gear. A rod or reel is compared with the one Sinoi carries;
## tackle shows what his tackle adds up to now and with it.
static func gear(save: Dictionary, p: Dictionary) -> Dictionary:
	var item := str(p.get("item", ""))
	var e := Gear.entry(item)
	var kind := Gear.kind_of(item)
	if kind == "food":   # take-away food (issue #712): what it gives, and what's left
		var left := int((p.get("data", {}) as Dictionary).get("left", 1))
		return {"title": _t(str(e.name)), "icon": Gear.icon(item), "text": Gear.about(e),
			"rows": [[TranslationServer.translate("Bites left"), str(left)]]}
	var carried := Gear.carried(Bags.backpack(save.play))
	var out := {"title": _t(str(e.name)), "icon": Gear.icon(item), "text": Gear.about(e)}
	var room := Backpack.shape_of(item).size()
	var mine: Dictionary = {}
	match kind:
		"rod":
			mine = carried.rod
		"reel":
			mine = carried.reel
	var is_his: bool = not p.get("for_sale", false) and not p.get("left", false) and (str(mine.get("id", "")) == item or kind == "tackle" and (carried.tackle as Array).has(e))
	if p.get("left", false):
		out.text = TranslationServer.translate("Sinoi's old one, left on the counter. Take it back to keep it.") + " " + str(out.text)
	if is_his or p.get("left", false):
		out["head"] = ["", TranslationServer.translate("Yours")]
		out["rows"] = _stats(e, room)
		if Wear.wears(item):   # issue #950
			(out.rows as Array).append([TranslationServer.translate("Condition"), Wear.percent(save, item), Wear.condition(save, item)])
			if Wear.is_worn(save, item):
				out.text = TranslationServer.translate("Worn: fights are harder with it, and it breaks at 0%. The Rods and Reels stalls repair it.") + " " + str(out.text)
		return out
	if p.get("for_sale", false):
		out["price"] = MarketCounter.gear_price(item)
	if kind == "tackle":
		var now := {"quality": 0.0, "pearls_bonus": 0.0, "rarity": 0.0}
		for t in carried.tackle:
			for k in now:
				now[k] = float(now[k]) + float(t.get(k, 0.0))
		var rows := []
		for k in _extras():
			var add := float(e.get(k[0], 0.0))
			if add > 0.0:
				rows.append([k[1], _pct(now[k[0]]), _pct(float(now[k[0]]) + add), 1])
		rows.append([TranslationServer.translate("Room"), "", str(room), 0])
		out["head"] = ["", TranslationServer.translate("Now"), TranslationServer.translate("With it")]
		out["rows"] = rows
		return out
	var rows := []
	var their := _stats(mine, Backpack.shape_of(str(mine.get("id", ""))).size() if not mine.is_empty() else 0)
	var this := _stats(e, room)
	for i in this.size():
		var label: String = this[i][0]
		var theirs := "-"
		var them := 0.0
		for r in their:
			if r[0] == label:
				theirs = r[1]
				them = r[2]
		rows.append([label, theirs, this[i][1], _better(label, them, this[i][2])])
	out["head"] = ["", TranslationServer.translate("Yours"), TranslationServer.translate("This")]
	out["rows"] = rows
	return out


## A gear entry's stats: [label, shown, value to compare].
static func _stats(e: Dictionary, room: int) -> Array:
	var rows := []
	if e.is_empty():
		return rows
	if e.has("weight"):
		rows.append([TranslationServer.translate("Lands up to"), _t(Gear.weight_name(str(e.weight))), float(Gear.weight_rank(str(e.weight)))])
		rows.append([TranslationServer.translate("Fights easier"), _pct(float(e.get("ease", 0.0))), float(e.get("ease", 0.0))])
	if e.has("head_start"):
		rows.append([TranslationServer.translate("Head start"), _pct(float(e.head_start)), float(e.head_start)])
	for k in _extras():
		if float(e.get(k[0], 0.0)) > 0.0:
			rows.append([k[1], _pct(float(e[k[0]])), float(e[k[0]])])
	rows.append([TranslationServer.translate("Room"), str(room), float(room)])
	return rows


## Tackle's three effects, with their names.
static func _extras() -> Array:
	return [
		["quality", TranslationServer.translate("Better fish")],
		["pearls_bonus", TranslationServer.translate("More money")],
		["rarity", TranslationServer.translate("Rarer fish")],
	]


## 1 when `b` is better than `a` for this stat, -1 worse, 0 the same (more
## room taken is worse).
static func _better(label: String, a: float, b: float) -> int:
	if is_equal_approx(a, b):
		return 0
	var more_is_better := label != TranslationServer.translate("Room")
	return 1 if (b > a) == more_is_better else -1


static func _pct(v: float) -> String:
	return "+%d%%" % roundi(v * 100.0) if v > 0.0 else "0%"
