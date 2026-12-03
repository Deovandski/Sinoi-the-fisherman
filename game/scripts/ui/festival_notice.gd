class_name FestivalNotice
extends OverlayPanel
## A heads-up about the White Roundie festival in Freeish (issue #164;
## Deovandski: "give a heads up for the player 20 days before it happens then
## again at 10"). The map shows it once per heads-up (Roundies.due_notice).
##
##   var due := Roundies.due_notice(save)
##   if not due.is_empty():
##       OverlayPanel.open(FestivalNotice.new(due), self)

var _due := {}


func _init(due: Dictionary = {}) -> void:
	_due = due
	border = Color("ffd166")


func build() -> void:
	super.build()
	var start := int(_due.get("start", 1))
	var days := int(_due.get("days", 0))
	var place := tr(Roundies.festival_place())
	box.add_child(label(tr("Word from %s") % place, 10, Color("ffd166"), true))
	box.add_child(label(tr("The White Roundies are coming up from Whiteland, and %s holds a festival for their arrival.") % place, 8, Color("eef6fa"), true))
	box.add_child(label(tr("From %s, for %d days.") % [VrakiDate.text(start), Roundies.festival_days()], 8, Color("d7e6ec"), true))
	box.add_child(label(tr_n("%d day to go.", "%d days to go.", days) % days, 9, Color("63c74d"), true))
	box.add_child(label(tr("During the festival a White Roundie is always on the shore there, eats more fish, and pays you back more often."), 7, Color("9fc3d6"), true))
	var ok := Button.new()
	ok.text = tr("Got it")
	ok.add_theme_font_size_override("font_size", 9)
	ok.pressed.connect(close)
	box.add_child(ok)
