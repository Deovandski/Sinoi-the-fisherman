class_name ConfirmPanel
extends OverlayPanel
## "Are you sure?" over the screen (issue #648; Deovandski: "On reset also open
## a dialog asking the user if they are sure of it"): a title, a sentence, then
## the action (red when it can't be undone) and Cancel. Cancel, a tap outside
## and back all close it without doing anything.
##
##   ConfirmPanel.ask(self, tr("Reset save?"), tr("Your whole game is erased."),
##       tr("Reset save"), func(): SaveManager.reset(), true)

const DANGER_TINT := Color(1.0, 0.45, 0.42)   # SettingsPanel.QUIT_TINT, Dev Mode's Crash: change together

var title := ""
var text := ""
var action := ""
var danger := false
var on_yes := Callable()


static func ask(from: Node, title_text: String, sentence: String, action_text: String, yes: Callable, is_danger := false) -> ConfirmPanel:
	var panel := ConfirmPanel.new()
	panel.title = title_text
	panel.text = sentence
	panel.action = action_text
	panel.on_yes = yes
	panel.danger = is_danger
	return OverlayPanel.open(panel, from) as ConfirmPanel


func build() -> void:
	if danger:
		border = DANGER_TINT
	super.build()
	box.add_child(label(title, 10, Color("f3e3b3"), true))
	box.add_child(label(text, 8, Color("d7e6ec"), true))
	var row := UiParts.flow_row()
	var yes := UiParts.small_button(action, func():
		close()
		if on_yes.is_valid():
			on_yes.call())
	if danger:
		yes.self_modulate = DANGER_TINT
	var no := UiParts.small_button(tr("Cancel"), close)
	no.add_to_group("close_button")
	# Cancel first, so a stray tap or a controller's first focus is the safe one.
	row.add_child(no)
	row.add_child(yes)
	box.add_child(row)
	var pad := get_node_or_null("/root/PadInput")
	if pad != null and pad.uses_buttons():
		(func(): if is_instance_valid(no): no.grab_focus()).call_deferred()
