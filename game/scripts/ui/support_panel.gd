class_name SupportPanel
extends OverlayPanel
## Support us (issue #96): the credits behind the home screen's "Support
## us" button. The words and links come from data/credits.json, the one
## source shared with the website (CLAUDE.md, "One source").
##
##   SupportPanel.show_for(some_control)


static func show_for(from: Node) -> SupportPanel:
	return OverlayPanel.open(SupportPanel.new(), from) as SupportPanel


func build() -> void:
	border = Color("feae34")
	super.build()
	box.add_child(label(tr("Support us"), 10, Color("f3e3b3")))
	var text := label(tr(Credits.support_text()), 7, Color("d7e6ec"), true)
	box.add_child(text)
	for pair in [[tr("eBooks on Amazon"), "amazon"], [tr("World Lore"), "world_lore"]]:
		var b := Button.new()
		b.text = pair[0]
		var url := Credits.link(str(pair[1]))
		b.pressed.connect(func(): OS.shell_open(url))
		box.add_child(b)
	var done := Button.new()
	done.text = tr("Close")
	done.pressed.connect(close)
	box.add_child(done)
