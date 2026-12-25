class_name TripReviewCard
extends DayReviewCard
## The end of trip card: what Sinoi's trip brought, shown on the map as he
## gets back from fishing or off the road between towns (DayLedger.end_trip).
## Where and how long, the balls in and out over all of it, and what he
## caught. Going straight to bed after a trip of one day shows the day in
## review instead, which tells the same. Don't show again turns it off
## (Settings › Accessibility › End of trip turns it back on).
##
##   TripReviewCard.show_trip(self, DayLedger.trip_review(save), save)

## The kinds of fish listed; the rest are a "+3 more" line.
const KINDS := 4


static func show_trip(from: Node, p_review: Dictionary, p_save: Dictionary = {}) -> TripReviewCard:
	var c := TripReviewCard.new()
	c.review = p_review
	c.save = p_save
	c.border = Color("63c7d8")
	OverlayPanel.open(c, from)
	return c


func _head() -> Array:
	var day := int(review.get("day", 1))
	var until := int(review.get("until", day))
	var when := VrakiDate.text(until)
	if until > day:
		when = "%s – %s" % [VrakiDate.short(day), when]
	return [label(tr("End of trip"), 9, Color("ffd166"), true),
		label(where(review), 8, Color("eef6fa"), true),
		label(when, 7, Color("9fc3d6"), true)]


## Where the trip went: "Fishing at Sanbi", "From Sanbi to Waterfall".
static func where(r: Dictionary) -> String:
	var from := str(r.get("place", ""))
	if str(r.get("kind", "")) == "road":
		var to := str(r.get("to", ""))
		if to == from:
			return TranslationServer.translate("Out from %s and back") % DayLedger._place(from)
		return TranslationServer.translate("From %s to %s") % [DayLedger._place(from), DayLedger._place(to)]
	var name := ""
	for f in Travel.fishing(from):   # a spot with a name of its own (End Lake)
		if str(f.get("spot", "")) == str(r.get("spot", "")):
			name = str(f.get("name", ""))
	return TranslationServer.translate("Fishing at %s") % (TranslationServer.translate(name) if name != "" else DayLedger._place(from))


func _parts() -> Array[Callable]:
	var out: Array[Callable] = [_trip]
	if int(review.get("fish", 0)) > 0:
		out.append(_catch)
	return out


func _ok() -> String:
	return tr("OK")


func _never() -> void:
	DayLedger.set_trip_wanted(save, false)


func _trip(into: VBoxContainer) -> void:
	into.add_child(_heading(tr("The trip")))
	var nights := int(review.get("nights", 0))
	if nights > 0:
		into.add_child(_line(tr_n("%d night away", "%d nights away", nights) % nights))
	if int(review.get("fish", 0)) == 0 and str(review.get("kind", "")) != "road":
		into.add_child(_line(tr("No fish this trip.")))
	_balls(into)


func _catch(into: VBoxContainer) -> void:
	into.add_child(_heading(tr("The catch")))
	var fish := int(review.get("fish", 0))
	into.add_child(_line(tr_n("%d fish caught", "%d fish caught", fish) % fish))
	_best(into)
	var kinds: Array = review.get("kinds", [])
	if kinds.size() < 2:
		return   # the best fish says it already
	for k in kinds.slice(0, KINDS):
		into.add_child(_line("%d × %s" % [int(k[1]), _fish_name(str(k[0]))]))
	if kinds.size() > KINDS:
		into.add_child(_line(tr("+%d more") % (kinds.size() - KINDS)))
