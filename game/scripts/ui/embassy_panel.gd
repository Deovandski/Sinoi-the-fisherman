class_name EmbassyPanel
extends OverlayPanel
## One of the Forway embassy's services in its own pop-up (issue #495): the
## loan, storing balls, today's Hash bounties or cleaning up the waters. The
## embassy screen fills it (its fill()) and fills it again after every deal;
## back or a tap outside closes it.
##
##   OverlayPanel.open(EmbassyPanel.new(embassy, "loan"), embassy)

var kind := ""
var _screen: Node
var _body: VBoxContainer


func _init(screen: Node, p_kind: String) -> void:
	_screen = screen
	kind = p_kind
	border = Color("b55088") if kind == "bounties" else (Color("63c74d") if kind == "junk" else Color("8fd3ff"))


func build() -> void:
	super.build()
	# Wider than most pop-ups: a bounty's fish name and its button side by side.
	_panel.custom_minimum_size.x = maxf(WIDTH, get_viewport_rect().size.x - 16.0)
	var top := HBoxContainer.new()
	var title := UiParts.line(_screen.title(kind), 9, border)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	top.add_child(UiParts.small_button("X", close))
	box.add_child(top)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 3)
	box.add_child(_body)
	refill()


## Builds the service again (after a deal).
func refill() -> void:
	if _body == null:
		return
	for child in _body.get_children():
		_body.remove_child(child)
		child.queue_free()
	_screen.fill(kind, _body)
