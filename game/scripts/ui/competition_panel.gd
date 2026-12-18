class_name CompetitionPanel
extends OverlayPanel
## A fishing competition on the map (issue #725): the heads-up before it
## (Competitions.due_notice, like the White Roundie festival's), or where
## Sinoi placed once it's over (Competitions.due_result: his result, the other
## fishermen's, the prize).
##
##   OverlayPanel.open(CompetitionPanel.notice(due), self)
##   OverlayPanel.open(CompetitionPanel.result(res), self)

var _due := {}
var _result := {}


static func notice(due: Dictionary) -> CompetitionPanel:
	var p := CompetitionPanel.new()
	p._due = due
	return p


static func result(res: Dictionary) -> CompetitionPanel:
	var p := CompetitionPanel.new()
	p._result = res
	return p


func _init() -> void:
	border = Color("ffd166")


func build() -> void:
	super.build()
	if not _result.is_empty():
		_build_result()
	else:
		_build_notice()
	var ok := UiParts.button(tr("OK"), close)
	box.add_child(ok)


func _build_notice() -> void:
	var c := Competitions.entry(str(_due.get("id", "")))
	var days := int(_due.get("days", 0))
	box.add_child(label(tr("Word from %s") % tr(str(c.get("place", ""))), 10, Color("ffd166"), true))
	box.add_child(label(tr("A fishing competition: the %s.") % tr(str(c.get("name", ""))), 8, Color("eef6fa"), true))
	box.add_child(label(Competitions.when_text(c, int(_due.get("start", 0))), 8, Color("d7e6ec"), true))
	box.add_child(label(Competitions.type_text(str(c.get("type", ""))), 8, Color("9fc3d6"), true))
	box.add_child(label(tr_n("%d day to go.", "%d days to go.", days) % days, 9, Color("63c74d"), true))
	box.add_child(label(tr("To take part, fish there on the day. No sign-up, no fee."), 7, Color("9fc3d6"), true))


func _build_result() -> void:
	var id := str(_result.get("id", ""))
	var c := Competitions.entry(id)
	var type := str(c.get("type", ""))
	var place := int(_result.get("rank", 0))
	box.add_child(label(tr(str(c.get("name", ""))), 10, Color("ffd166"), true))
	var words := tr("No ribbon this time.")
	match place:
		1:
			words = tr("Sinoi won!")
		2:
			words = tr("Sinoi came second.")
		3:
			words = tr("Sinoi came third.")
	if type == "legend":
		words = tr("Sinoi landed a legend: he won!") if place == 1 else tr("No legend landed in time.")
	box.add_child(label(words, 9, Color("63c74d") if place >= 1 and place <= 3 else Color("eef6fa"), true))
	if type != "legend":
		box.add_child(label(tr("His result: %s.") % _value(type, float(_result.get("mine", 0.0))), 8, Color("d7e6ec"), true))
		var rivals: Array = _result.get("rivals", [])
		if not rivals.is_empty():
			box.add_child(label(tr("The best of the other fishermen: %s.") % _value(type, float(rivals[0])), 8, Color("9fc3d6"), true))
	var prize := int(_result.get("prize", 0))
	if prize > 0:
		box.add_child(Money.text(tr("Prize: %s."), [prize], 8, Color("ffd166")))


## A result in its own words: "84 cm", "9 fish", "4 kinds", "2 timehunks".
func _value(type: String, v: float) -> String:
	match type:
		"biggest":
			return tr("%d cm") % roundi(v)
		"most":
			return tr_n("%d fish", "%d fish", roundi(v)) % roundi(v)
		"kinds":
			return tr_n("%d kind", "%d kinds", roundi(v)) % roundi(v)
		"fastest":
			if v < 0.0:
				return tr("no fish")
			var hunks := v / (TimeKeeper.half_minutes() * 2.0)
			return tr("%.1f timehunks after sunrise") % hunks
	return str(v)
