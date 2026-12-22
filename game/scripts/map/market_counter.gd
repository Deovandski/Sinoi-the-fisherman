class_name MarketCounter
extends RefCounted
## The market's counter (issue #245): the stall on top, Sinoi's backpack
## below, like Dredge's fishmonger and shipwright. Nothing is sold or bought
## until deal(); until then this only moves pieces between copies.
##
## - The fish stall is the buyer's crate: fish moved up are sold at the deal,
##   fish left in the backpack are kept.
## - The rod, reel and tackle stalls lay their goods out as pieces. One moved
##   down is bought at the deal. A new rod or reel replaces his: the old one
##   is left on the counter (moving either back undoes the swap).
## - A bigger backpack is picked from cards (it can't go in a backpack): the
##   backpack below grows at once, and it's paid for at the deal.
## - Trinkets are picked from cards too, one more per tap.
## - Camps (issue #279) lie on their own stall; he can buy the same one
##   again, and one of his moved up onto the stall is sold back for half.
## - An Egua is picked from cards (issue #279): buying one grows the
##   backpack below by its saddlebag rows; selling his shrinks it.
##
##   var counter := MarketCounter.new(SaveManager.data, "Sanbi")
##   counter.move_up(piece, "fish")       # "" when it moved, or why not
##   counter.deal()                       # sells, buys, saves into the save

const ROWS := 4
const GEAR_TABS := ["rods", "reels", "tackle", "camps"]
## The most bundles of Steen one deal buys: a month's worth (issue #435).
const STEEN_MAX := 30

var save: Dictionary
var place := ""
var day := 1
## Sinoi's backpack, as it will be after the deal.
var mine: Backpack
## Each stall's counter: "fish" (the crate), "rods", "reels", "tackle".
var stalls := {}
## The bigger backpack picked ("" for none).
var bag_id := ""
## Trinkets picked to sell: id -> how many.
var trinkets := {}
## The Egua picked to buy ("" for none), or "sell" to sell his.
var egua := ""
## Bundles of Steen to buy (issue #435).
var steen := 0

var _start_size := Vector2i(9, 9)


func _init(p_save: Dictionary, p_place: String) -> void:
	save = p_save
	place = p_place
	day = int(save.get("play", {}).get("day", 1))
	mine = Bags.backpack(save.play)
	for p in mine.hand():   # anything left in the hand gets a place if there is one
		var cell := mine.first_fit(p)
		if cell.x >= 0:
			mine.place(p, cell)
	_start_size = mine.size
	_stock()


## Lays out every stall: the empty crate and today's gear.
func _stock() -> void:
	var cols := maxi(mine.size.x, 8)
	stalls = {"fish": Backpack.new(Vector2i(cols, ROWS))}
	var offers := Gear.offers(mine, 6, place)
	for tab in GEAR_TABS:
		var stall := Backpack.new(Vector2i(cols, ROWS))
		for e in offers[tab]:
			var piece := stall.add_to_hand(str(e.id))
			piece["for_sale"] = true
			if not _fit_anywhere(stall, piece, [1, 0, 3, 2]):   # rods lie down on the counter
				stall.remove(piece)
		stalls[tab] = stall


## The stall a piece of gear belongs on.
static func tab_of(item: String) -> String:
	match Gear.kind_of(item):
		"rod":
			return "rods"
		"reel":
			return "reels"
		"tackle":
			return "tackle"
		"camp":
			return "camps"
		"net":   # on the tackle stall (issue #349)
			return "tackle"
	return "fish"


static func _fit_anywhere(bag: Backpack, piece: Dictionary, turns: Array) -> bool:
	for t in turns:
		piece.rot = t
		var cell := bag.first_fit(piece)
		if cell.x >= 0:
			return bag.place(piece, cell)
	return false


## Moves `piece` from `from` into `to`: at `cell` turned `rot` when given and
## it fits there, else (a backpack in tabs) wherever it first fits in that
## cell's tab, else wherever it first fits. Returns the piece as it is in
## `to`, or {} (and nothing moved) if there's no room. A tab's top-left cell
## works as "into this tab" (issues #307, #309).
static func carry(from: Backpack, piece: Dictionary, to: Backpack, cell := Vector2i(-1, -1), rot := -1) -> Dictionary:
	var moved := to.add_to_hand(str(piece.item), int(piece.rot) if rot < 0 else rot, piece.get("data", {}))
	for k in piece:
		if not ["id", "item", "rot", "cell", "data"].has(k):
			moved[k] = piece[k]
	var placed := cell.x >= 0 and to.place(moved, cell)
	if not placed and cell.x >= 0 and to.page_rows > 0:
		var spot := to.first_fit_in(moved, to.page_of(cell))
		placed = spot.x >= 0 and to.place(moved, spot)
	if not placed:
		var turns := [int(moved.rot)]
		for t in 4:
			if not turns.has(t):
				turns.append(t)
		placed = _fit_anywhere(to, moved, turns)
	if not placed:
		to.remove(moved)
		return {}
	from.remove(piece)
	return moved


# --- Prices ------------------------------------------------------------------------------

## What a fish piece sells for here today (0: not bought here).
func fish_price(piece: Dictionary) -> int:
	var data: Dictionary = (piece.get("data", {}) as Dictionary).duplicate()
	data["fish"] = str(data.get("fish", piece.item))
	return Market.price_today(save, data, place)


## What a piece of gear costs.
static func gear_price(item: String) -> int:
	return int(Gear.entry(item).get("pearls", 0))


## What a camp of his fetches back on the stall: half its price.
static func camp_refund(item: String) -> int:
	return gear_price(item) / 2


## His camps put up on the stall to sell back, at half price.
func camps_back() -> int:
	var total := 0
	for p in stalls.get("camps", Backpack.new(Vector2i(1, 1))).pieces:
		if p.get("selling", false):
			total += camp_refund(str(p.item))
	return total


## What the picked Egua costs here (negative: what his fetches).
func egua_cost() -> int:
	if egua == "sell":
		return -Egua.sell_price(save)
	if egua == "":
		return 0
	# Swapping Eguas: his own goes in part payment, at the selling price.
	var trade_in := Egua.sell_price(save) if Egua.owns(save) else 0
	return Egua.price_at(place, day, egua) - trade_in


## The fish on the crate, at today's prices.
func fish_total() -> int:
	var total := 0
	for p in stalls.fish.pieces:
		total += fish_price(p)
	return total


func trinket_total() -> int:
	var total := 0
	for id in trinkets:
		total += int(Roundies.trinket(id).get("pearls", 0)) * int(trinkets[id])
	return total


## Everything bought: gear moved into the backpack and a bigger backpack.
func cost() -> int:
	var total := 0
	for p in mine.pieces:
		if p.get("for_sale", false):
			total += gear_price(str(p.item))
	if bag_id != "":
		total += int(Bags.entry(bag_id).get("pearls", 0))
	total += maxi(egua_cost(), 0)
	total += steen_cost()
	return total


## The bundles of Steen on the counter, at this market's price (issue #435).
func steen_cost() -> int:
	return steen * Steen.price(place)


## `n` more bundles of Steen on the counter (negative takes some back).
func pick_steen(n: int) -> void:
	steen = clampi(steen + n, 0, STEEN_MAX)


## What Sinoi keeps of the sales (Forway takes its share while he owes it,
## issue #84), worked out the way deal() will pay it.
func kept() -> int:
	return int(_split().kept)


## What Forway would take of the sales on the counter, paying off that much
## of his loan (issue #373; 0 when he owes Forway nothing).
func forway_share() -> int:
	return int(_split().forway)


func _split() -> Dictionary:
	var owed := Loans.forway_owed(save)
	var share := Loans.garnish_share(save)
	var out := {"kept": 0, "forway": 0}
	var chunks := [fish_total(), camps_back(), maxi(-egua_cost(), 0)]
	for id in trinkets:
		for i in int(trinkets[id]):
			chunks.append(int(Roundies.trinket(id).get("pearls", 0)))
	for amount in chunks:
		var cut := mini(owed, roundi(amount * share)) if owed > 0 and amount > 0 else 0
		owed -= cut
		out.kept = int(out.kept) + amount - cut
		out.forway = int(out.forway) + cut
	return out


## What the deal adds to the purse (negative: what it takes).
func net() -> int:
	return kept() - cost()


## True if he can pay for everything (and `extra` more) with his purse and the sales.
func can_afford(extra := 0) -> bool:
	return int(save.get("pearls", 0)) + kept() >= cost() + extra


func pending() -> bool:
	return not stalls.fish.pieces.is_empty() or cost() > 0 or trinket_total() > 0 or camps_back() > 0 or egua != ""


func fish_count() -> int:
	return stalls.fish.pieces.size()


# --- Moving pieces -------------------------------------------------------------------------

## Moves a piece from Sinoi's backpack up onto the stall `tab`. Returns ""
## when it moved, or why not, in words for the player.
func move_up(piece: Dictionary, tab: String, cell := Vector2i(-1, -1), rot := -1) -> String:
	var item := str(piece.item)
	if piece.get("for_sale", false):   # changed his mind: it goes back on its stall
		return _return_gear(piece, cell if tab == tab_of(item) else Vector2i(-1, -1), rot)
	if Gear.kind_of(item) == "camp":   # sold back for half at the deal (issue #279)
		var up := carry(mine, piece, stalls.camps, cell if tab == "camps" else Vector2i(-1, -1), rot)
		if up.is_empty():
			return TranslationServer.translate("No room on the counter")
		up["selling"] = true
		return ""
	if Gear.kind_of(item) == "food":   # issue #712
		return TranslationServer.translate("Sinoi eats his food, he doesn't sell it")
	if Gear.is_gear(item):
		return TranslationServer.translate("Sinoi keeps his gear")
	if tab != "fish":
		return TranslationServer.translate("Fish go to the fish buyer")
	var fish := str(piece.get("data", {}).get("fish", item))
	if Junk.is_junk(fish) and not Market.buys_piece(place, piece.get("data", {})):
		return TranslationServer.translate("Nobody buys that: toss it")
	if not Market.buys(place, fish):
		return TranslationServer.translate("This market doesn't buy Hash fish")
	if carry(mine, piece, stalls.fish, cell, rot).is_empty():
		return TranslationServer.translate("The crate is full: sell these first")
	return ""


## True for a piece that's one of his fish (in his backpack or on the crate).
func is_his_fish(piece: Dictionary) -> bool:
	var item := str(piece.get("item", ""))
	return not Gear.is_gear(item) and (piece.get("data", {}) as Dictionary).has("fish") \
			and (mine.pieces.has(piece) or (stalls.fish as Backpack).pieces.has(piece))


## Throws one of his fish away (issue #374): it's gone at once, from the
## counter and from the saved backpack, whatever else is still on the
## counter. Returns the fish's name, or "" if it isn't one of his fish.
func throw_away(piece: Dictionary) -> String:
	if not is_his_fish(piece):
		return ""
	var name := FishCatalog.piece_name(piece)
	if mine.pieces.has(piece):
		mine.remove(piece)
	else:
		(stalls.fish as Backpack).remove(piece)
	var saved := Bags.backpack(save.play)
	for p in saved.pieces:
		if str(p.item) == str(piece.item) and p.get("data", {}) == piece.get("data", {}):
			saved.remove(p)
			break
	save.play.backpack = saved.to_dict()
	return name


## Moves a piece from the stall `tab` down into Sinoi's backpack.
func move_down(piece: Dictionary, tab: String, cell := Vector2i(-1, -1), rot := -1) -> String:
	var stall: Backpack = stalls[tab]
	if tab == "fish":
		return "" if not carry(stall, piece, mine, cell, rot).is_empty() else TranslationServer.translate("No room in the backpack for it.")
	if piece.get("selling", false):   # his own camp: he keeps it after all
		var back := carry(stall, piece, mine, cell, rot)
		if back.is_empty():
			return TranslationServer.translate("No room in the backpack for it.")
		back.erase("selling")
		return ""
	if piece.get("left", false):   # his old one: taking it back undoes the swap
		for p in mine.pieces:
			if p.get("for_sale", false) and tab_of(str(p.item)) == tab and p.has("replaced"):
				return _return_gear(p)
		return ""
	var item := str(piece.item)
	var price := gear_price(item)
	var kind := Gear.kind_of(item)
	var old := {}
	if kind == "rod" or kind == "reel" or kind == "net":
		for p in mine.pieces.duplicate():   # another one picked today goes back first
			if p.get("for_sale", false) and Gear.kind_of(str(p.item)) == kind:
				var why := _return_gear(p)
				if why != "":
					return why
		for p in mine.pieces:
			if Gear.kind_of(str(p.item)) == kind:
				old = p
				break
	if not can_afford(price):
		return TranslationServer.translate("Not enough money for it yet")
	var old_cell := Vector2i(-1, -1)
	if not old.is_empty():
		old_cell = old.cell
		mine.lift(old)   # its room is free for the new one
	var bought := carry(stall, piece, mine, cell, rot)
	if bought.is_empty():
		if not old.is_empty():
			mine.place(old, old_cell)
		return TranslationServer.translate("No room in the backpack for it.")
	if not old.is_empty():
		bought["replaced"] = {"item": str(old.item), "rot": int(old.rot), "cell": old_cell, "data": old.get("data", {})}
		mine.remove(old)
		var left := stall.add_to_hand(str(old.item), int(old.rot))
		left["left"] = true
		if not _fit_anywhere(stall, left, [1, 0, 3, 2]):
			stall.remove(left)
	return ""


## Puts a piece picked today back on its stall, and his old rod or reel back
## where it was.
func _return_gear(piece: Dictionary, cell := Vector2i(-1, -1), rot := -1) -> String:
	var item := str(piece.item)
	var stall: Backpack = stalls[tab_of(item)]
	var from := Vector2i(piece.cell)
	var back := carry(mine, piece, stall, cell, rot)
	if back.is_empty():
		return TranslationServer.translate("No room on the counter")
	var old: Dictionary = back.get("replaced", {})
	back.erase("replaced")
	if old.is_empty():
		return ""
	for p in stall.pieces.duplicate():
		if p.get("left", false) and str(p.item) == str(old.item):
			stall.remove(p)
	var again := mine.add_to_hand(str(old.item), int(old.rot), old.get("data", {}))
	if mine.place(again, old.cell) or _fit_anywhere(mine, again, [int(old.rot), 0, 1, 2, 3]):
		return ""
	# No room for the old one any more: the swap stays.
	mine.remove(again)
	var undo := carry(stall, back, mine, from)
	undo["replaced"] = old
	var left := stall.add_to_hand(str(old.item), int(old.rot))
	left["left"] = true
	if not _fit_anywhere(stall, left, [1, 0, 3, 2]):
		stall.remove(left)
	return TranslationServer.translate("No room to put his old one back")


## Every fish the market buys, up onto the crate (as many as fit).
func all_fish_up() -> int:
	var n := 0
	for p in mine.fish().duplicate():
		if mine.in_grid(p) and move_up(p, "fish") == "":
			n += 1
	return n


## Picks a bigger backpack (or puts it back when it's the one picked).
func pick_bag(id: String) -> String:
	if id == bag_id:
		# Back to his own bag, with the saddlebags as the Egua stands now
		# (bought or sold since the bag was picked: issue #309).
		return _resize(Bags.size_of(Bags.current(save.play)) + Vector2i(0, _rows_after()), "")
	var b := Bags.entry(id)
	if b.is_empty() or not Bags.better(save.play).has(b):
		return TranslationServer.translate("Not sold here")
	var was := int(Bags.entry(bag_id).get("pearls", 0)) if bag_id != "" else 0
	if not can_afford(int(b.get("pearls", 0)) - was):
		return TranslationServer.translate("Not enough money for it yet")
	return _resize(Bags.size_of(b) + Vector2i(0, _rows_after()), id)


## The saddlebag rows (tabs x a tab's rows) he'll have after the deal
## (issues #279, #307).
func _rows_after() -> int:
	if egua == "sell":
		return 0
	if egua != "":
		return int(Egua.entry(egua).get("tabs", 0)) * Bags.tab_size().y
	return Egua.rows(save.play)


## Picks an Egua to buy, "sell" to sell his, or the same again to put it
## back. The backpack below grows or shrinks by the saddlebag rows at once.
func pick_egua(id: String) -> String:
	var was := egua
	var bag_size := Bags.size_of(Bags.entry(bag_id) if bag_id != "" else Bags.current(save.play))
	egua = "" if id == was else id
	if egua != "" and egua != "sell":
		if Egua.entry(egua).is_empty() or Egua.kind(save) == egua:
			egua = was
			return TranslationServer.translate("Not sold here")
		if not can_afford():
			egua = was
			return TranslationServer.translate("Not enough money for it yet")
	var why := _resize(bag_size + Vector2i(0, _rows_after()), bag_id)
	if why != "":
		egua = was
		return TranslationServer.translate("Take things out of the saddlebags first")
	return ""


func _resize(to: Vector2i, id: String) -> String:
	for p in mine.placed():
		for c in mine.cells_of(p):
			var at: Vector2i = p.cell + c
			if at.x >= to.x or at.y >= to.y:
				return TranslationServer.translate("Take things out of the new room first")
	mine.size = to
	bag_id = id
	return ""


## One more of trinket `id` to sell (back to none after the last one).
func pick_trinket(id: String) -> void:
	var have := int(Roundies.owned(save).get(id, 0))
	var n := int(trinkets.get(id, 0)) + 1
	if n > have:
		trinkets.erase(id)
	else:
		trinkets[id] = n


# --- The deal ------------------------------------------------------------------------------

## Sells and buys everything on the counter, into the save. Returns
## {"earned", "kept", "forway", "paid"}, or {} when there's nothing to do
## or he can't pay.
func deal() -> Dictionary:
	if not pending() or not can_afford():
		return {}
	var paid := cost()
	var out := {"earned": 0, "kept": 0, "forway": 0, "paid": paid, "hearts": 0}
	if not stalls.fish.pieces.is_empty():
		var sold := Backpack.new(Vector2i(30, 30))
		for p in stalls.fish.pieces:
			sold.add_to_hand(str(p.item), int(p.rot), p.get("data", {}))
		var sale := Market.sell(save, sold, sold.pieces.duplicate(), place)
		for k in ["earned", "kept", "forway", "hearts"]:
			out[k] = int(out[k]) + int(sale.get(k, 0))
	for id in trinkets:
		var price := int(Roundies.trinket(id).get("pearls", 0))
		for i in int(trinkets[id]):
			var k := Roundies.sell(save, id)
			if k >= 0:
				out.earned = int(out.earned) + price
				out.kept = int(out.kept) + k
				out.forway = int(out.forway) + price - k
	save.pearls = int(save.get("pearls", 0)) - paid
	if bag_id != "":
		save.play.bag = bag_id
	# Camps sold back, and his Egua sold (issue #279): paid like a sale.
	for back in [camps_back(), maxi(-egua_cost(), 0)]:
		if back > 0:
			var split := Loans.garnish(save, back)
			save.pearls = int(save.get("pearls", 0)) + int(split.kept)
			out.earned = int(out.earned) + back
			out.kept = int(out.kept) + int(split.kept)
			out.forway = int(out.forway) + int(split.forway)
	if egua == "sell":
		save.play.egua = {}
	elif egua != "":
		save.play.egua = {"kind": egua}
	out["chewed"] = Steen.add(save, steen)   # he chews one at once if he went without (issue #488)
	var gear := []
	for p in mine.pieces:
		if p.get("for_sale", false):
			gear.append(str(p.item))
		p.erase("for_sale")
		p.erase("replaced")
	save.play.backpack = mine.to_dict()
	for id in gear:   # Top Rod, Fully Rigged, A Good Tent (issue #513)
		Achievements.bought(save, id)
	if paid > 0:
		Achievements.purse(save)
	bag_id = ""
	trinkets = {}
	egua = ""
	steen = 0
	_start_size = mine.size
	_stock()
	return out
