class_name GuildParcelPanel
extends OverlayPanel
## The Half-Cruro guild's parcel, handed over as he gets to its town
## (HalfCruros.deliver). The map shows it once.
##
##   var got := HalfCruros.deliver(save)
##   if not got.is_empty():
##       OverlayPanel.open(GuildParcelPanel.new(got), self)

var _got := {}


func _init(got: Dictionary = {}) -> void:
	_got = got
	border = Color("e8c04a")


func build() -> void:
	super.build()
	box.add_child(label(tr("Parcel delivered"), 10, Color("ffd166"), true))
	box.add_child(label(tr("A Half-Cruro in %s takes Zico's parcel, checks the knots and nods.") % tr(str(_got.get("place", ""))), 8, Color("eef6fa"), true))
	if int(_got.get("hearts", 0)) > 0:
		box.add_child(label(tr("+♥ The Half-Cruros like Sinoi more."), 8, Color("ff8fa8"), true))
	box.add_child(UiParts.button(tr("OK"), close))
