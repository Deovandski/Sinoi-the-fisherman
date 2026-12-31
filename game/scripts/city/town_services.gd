class_name TownServices
extends RefCounted
## What Sinoi can do in a town, in one list: the city view puts each one on a
## spot of the town (CityPoints), and the pop-up of a town without a view
## shows them as tiles (PlayMap). What opens each is PlayMap.open_service().
##
##   TownServices.at(save, "Sanbi")
##   # [{"id": "market", "name": "Market", "caption": "Market", "group": "town",
##   #   "shut": "", "done": false}, …]
##   # a shop (TownShops) also has its own "icon"
##
## 'shut' says why it's closed today ("" when open); 'done' is a once-a-day (or
## once-a-year) thing done already: it still opens, to say so. 'group': "town"
## for its services, "stop" for where he sleeps, eats, crafts and works, and
## "stall" for a shop the market square sells for too: where a town has no
## picture, the Market's button is enough for those.


static func at(save: Dictionary, place: String) -> Array:
	var out := []
	var here := place == str(save.get("location", ""))
	var today := int(save.get("play", {}).get("day", 1))
	var rest := VrakiDate.is_rest_day(today)
	if Market.has_market(place):
		out.append(_one("market", TranslationServer.translate("Market"), TranslationServer.translate("Market")))
	# No market at Cruro: a Cruro barters instead (issue #206).
	if Barter.at(place):
		out.append(_one("barter", TranslationServer.translate("Barter with a Cruro"), TranslationServer.translate("Trader")))
	if Loans.has_embassy(place):
		# Forrday, the rest day: embassies are closed to the public (issue #144).
		out.append(_one("embassy", TranslationServer.translate("Forway embassy"), TranslationServer.translate("Embassy"), TranslationServer.translate("Forway embassy: closed on Forrday") if rest else ""))
	# The loan shark (issue #85): one in every region with a market.
	if Loans.has_shark(place):
		out.append(_one("shark", TranslationServer.translate("Loan shark"), TranslationServer.translate("Loans")))
	# Each shop in a building of its own (TownShops): the market's stalls, the
	# tailor (issues #576, #581), the toy store (issue #839), the Nari Gel shop
	# (issue #755), Sanbi's goods (issue #753) and the restaurant (issue #712).
	for id in TownShops.at(place):
		var name := TownShops.called(id)
		var caption: String = {"styles": TranslationServer.translate("Tailor"), "gels": TranslationServer.translate("Nari gels"), "eat": TranslationServer.translate("Eat")}.get(id, name)
		var shop := _one(id, name, caption)
		shop.icon = TownShops.icon(id, place)
		shop.group = "stall" if TownShops.on_square(id) else "stop" if id == "eat" else "town"
		out.append(shop)
	# The Half-Cruro guild's house in Sanbi (HalfCruros).
	if HalfCruros.here(place):
		out.append(_one("guild", TranslationServer.translate("Half-Cruro guild"), TranslationServer.translate("Guild")))
	# Forway's scientist (issue #721): monthly requests, closed on Forrday too.
	if here and Science.is_here(place):
		out.append(_one("science", TranslationServer.translate("Forway's scientist"), TranslationServer.translate("Scientist"), "" if Science.open_on(today) else TranslationServer.translate("Forway's scientist: closed on Forrday")))
	# A festival on here today (#765): its three games, once a year.
	var festival := Festival.on_today(save, place)
	if here and festival != "":
		out.append(_one("festival", TranslationServer.translate(str(Festival.entry(festival).get("name", ""))), TranslationServer.translate("Festival"), "", not Festival.can_play(save, festival)))
	# At home in Sanbi, Home (issue #729); an inn anywhere else (issue #126).
	if Inn.at_home(save):
		out.append(_stop("home", TranslationServer.translate("Home"), TranslationServer.translate("Home")))
	else:
		out.append(_stop("inn", TranslationServer.translate("Inn"), TranslationServer.translate("Sleep")))
	out.append(_stop("craft", TranslationServer.translate("Craft"), TranslationServer.translate("Craft")))   # issue #351
	# Once a day each: a shift at Forway's lighthouse (#758), a day at the fish
	# ball stall (#763) and the Safe Fishing Prayer (#752) in Sanbi.
	if here and Lighthouse.here(place):
		out.append(_stop("lighthouse", TranslationServer.translate("Lighthouse Keeper Shift"), TranslationServer.translate("Lighthouse"), Lighthouse.done_today(save)))
	if here and FishBallStall.here(place):
		out.append(_stop("fish_balls", TranslationServer.translate("Fish Ball Stall"), TranslationServer.translate("Stall"), FishBallStall.done_today(save)))
	if here and Prayer.here(place):
		out.append(_stop("prayer", TranslationServer.translate("Safe Fishing Prayer"), TranslationServer.translate("Pray"), Prayer.done_today(save)))
	return out



static func _one(id: String, name: String, caption: String, shut := "", done := false) -> Dictionary:
	return {"id": id, "name": name, "caption": caption, "group": "town", "shut": shut, "done": done}


static func _stop(id: String, name: String, caption: String, done := false) -> Dictionary:
	return {"id": id, "name": name, "caption": caption, "group": "stop", "shut": "", "done": done}
