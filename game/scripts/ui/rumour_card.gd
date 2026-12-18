class_name RumourCard
extends RefCounted
## Word of a legend, as a card (#828 on the road; #728 at an inn and over a
## meal): the quest it became, its legend's crowned picture, and whether it's
## tracked. One card for every place Sinoi hears a rumour.
##
##   RumourCard.open(self, save, quest_id, tr("A rumour on the road"), func(): ...)

## Shows the card for rumour quest `id` over `parent`; `closed` runs once it's
## closed. Returns the card.
static func open(parent: Node, save: Dictionary, id: int, title: String, closed: Callable) -> CatchDialog:
	var q := Quests.find(save, id)
	var v := Quests.view(save, q)
	var lines := [str(v.text), TranslationServer.translate("It's in your quests now.") if bool(q.get("tracked", false)) else TranslationServer.translate("It's in your quests now. Track it in the Journal.")]
	var card := CatchDialog.new()
	parent.add_child(card)
	card.chosen.connect(func(_c: int):
		card.queue_free()
		if closed.is_valid():
			closed.call(), CONNECT_ONE_SHOT)
	card.open(FishCatalog.art(str(q.get("fish", "")) + FishCatalog.LEGEND_SUFFIX, 32), title, lines, [TranslationServer.translate("OK")])   # crowned, as legends are
	return card


## Word heard in town (an inn's night, a meal) at `place` on `day`: adds it as
## a quest and shows the card. Returns false when there's no word, or it's
## already a quest (then `closed` isn't called: carry on yourself).
static func from_town(parent: Node, save: Dictionary, place: String, day: int, source: String, title: String, closed: Callable) -> bool:
	var word := RoadEvents.town_word(place, day, source)
	if word.is_empty() or Quests.heard(save, str(word.fish), str(word.place)):
		return false
	var id := Quests.add_rumour(save, str(word.fish), str(word.place), day + RoadEvents.legend_days(), source)
	open(parent, save, id, title, closed)
	return true
