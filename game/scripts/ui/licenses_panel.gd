class_name LicensesPanel
extends OverlayPanel
## Settings › About › Licenses: the notices of the software and fonts the game
## is built with. Godot's license asks for its notice to come with every copy
## of the game, and so do the parts inside Godot. The engine gives them all, so
## nothing here is typed twice and a new Godot brings its own list.
##
## The notices are legal texts: they stay in English in every language.
##
##   LicensesPanel.show_for(some_control)

const DIM := Color("9fc3d6")
const TITLE := Color("ffd166")
const PLAIN := Color("eef6fa")


static func show_for(from: Node) -> LicensesPanel:
	return OverlayPanel.open(LicensesPanel.new(), from) as LicensesPanel


func build() -> void:
	super.build()
	var head := HBoxContainer.new()
	var title := UiParts.line(tr("Licenses"), 10, Color("f3e3b3"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var x := Button.new()
	x.text = "X"
	x.tooltip_text = tr("Close")
	x.add_theme_font_size_override("font_size", 7)
	x.custom_minimum_size = Vector2(12, 11)
	x.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	x.pressed.connect(close)
	x.add_to_group("close_button")
	head.add_child(x)
	pin_header(head)   # stays at the top while the rest scrolls
	box.add_child(label("Godot Engine", 8, TITLE, true))
	box.add_child(label(reflowed(godot_text()), 7, PLAIN, true))
	box.add_child(label(tr("The full license texts"), 8, TITLE, true))
	var texts := UiParts.flow_row()
	var all := license_texts()
	for id in all:
		var b := UiParts.small_button(str(id), show_text.bind(str(id)))
		if texts.get_child_count() == 0:
			b.set_meta("pad_start", true)
		texts.add_child(b)
	box.add_child(texts)
	box.add_child(label(tr("Also inside the game"), 8, TITLE, true))
	for part in parts():
		box.add_child(label(str(part.name), 7, PLAIN, true))
		box.add_child(label(str(part.notice), 7, DIM, true))


## One license in full.
func show_text(id: String) -> ExplainDialog:
	return ExplainDialog.show_for(self, {"title": id, "text": reflowed(license_texts().get(id, ""))})


## Godot's own notice and license, as the engine gives them.
static func godot_text() -> String:
	return Engine.get_license_text().strip_edges()


## A license written in lines of about 75 letters, with each paragraph on one
## line, so it wraps to the panel instead of breaking twice. The words stay.
static func reflowed(text: String) -> String:
	var out := ""
	var last := ""
	for line in text.split("\n"):
		var on := last.length() > 50 and line.strip_edges() != "" and not last.contains("====") and not last.contains("----")
		out += (" " + line.strip_edges()) if on else (("\n" if out != "" else "") + line)
		last = line
	return out


## License name -> its full text.
static func license_texts() -> Dictionary:
	var out := {}
	var info := Engine.get_license_info()
	for id in info:
		out[id] = str(info[id]).strip_edges()
	return out


## Everything else in the game with a notice of its own: the Noto fonts
## (assets/fonts/, their license in OFL.txt), then the parts inside Godot. Each
## is {name, notice}: who holds the copyright, and under which license.
static func parts() -> Array:
	var out: Array = [
		{"name": "Noto Sans Arabic, Devanagari, Thai", "notice": "© 2022 The Noto Project Authors\nOFL-1.1"},
		{"name": "Noto Sans CJK JP, KR, SC", "notice": "© 2014-2021 Adobe\nOFL-1.1"},
	]
	for c in Engine.get_copyright_info():
		if str(c.name) == "Godot Engine":
			continue
		var who: PackedStringArray = []
		var under: PackedStringArray = []
		for p in c.parts:
			for holder in p.copyright:
				if not who.has("© " + str(holder)):
					who.append("© " + str(holder))
			if not under.has(str(p.license)):
				under.append(str(p.license))
		out.append({"name": str(c.name), "notice": "\n".join(who) + "\n" + ", ".join(under)})
	return out
