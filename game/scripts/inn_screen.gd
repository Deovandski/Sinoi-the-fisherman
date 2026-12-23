class_name InnScreen
extends Control
## Where Sinoi sleeps tonight (issue #126). At home in Sanbi he just sleeps
## (free, full energy): InnScreen.go_to_bed() does that without this screen.
## Anywhere else this screen lists the inns, from the pearl inn to the
## sapphire inn (data/inns.json): price, the energy he wakes with, and the
## buff for his next trips, plus sleeping outside for free. By day it also
## offers resting until dusk (paid, his energy back; issue #482, moved here
## from the map's When row), so at home by day it opens too.
##
##   InnScreen.go_to_bed(self)   # from the map, the market, a trip's end

const SCENE := "res://scenes/inn.tscn"

var _save: Dictionary
var _box: VBoxContainer
var _purse: Money


## Home by night: sleep now. By day, or elsewhere: open this screen.
static func go_to_bed(from: Node) -> void:
	var save: Dictionary = from.get_node("/root/SaveManager").data
	if Inn.at_home(save) and TimeKeeper.is_night(save):
		_sleep(from, save, Inn.HOME)
	else:
		from.get_tree().change_scene_to_file(SCENE)


static func _sleep(from: Node, save: Dictionary, id: String) -> void:
	var place := str(save.get("location", ""))
	var day := int(save.get("play", {}).get("day", 1))
	var outcome := Inn.stay(save, id)
	if outcome == "poor" or outcome == "nowhere":
		return
	from.get_node("/root/SaveManager").save_local()
	Market.after_trip = false
	# He spits his Steen stick out, gets into bed and snores (issue #171).
	var to_bed := func(): Bedtime.start(from, id, Trip.scene_after_sleep(outcome), Inn.lore_name(place, id))
	# Word of a legend at the inn's table (#728), before he goes up: an inn
	# in town, not home or sleeping rough, and only after a quiet night.
	if id != Inn.HOME and id != Inn.ROUGH and outcome == "" \
			and RumourCard.from_town(from, save, place, day, "inn", TranslationServer.translate("A rumour at the inn"), to_bed):
		from.get_node("/root/SaveManager").save_local()
		Sound.play("ui_tap")
		return
	to_bed.call()


func _ready() -> void:
	theme = UiTheme.build()
	_save = get_node("/root/SaveManager").data
	# The inn's music: the inn and road screen's tags (issues #182, #498, music.json).
	Sound.music_for("inn", TimeKeeper.is_night(_save))
	var bg := ColorRect.new()
	bg.color = Color("1a1426")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var top := HBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 2
	top.offset_right = -2
	top.offset_top = 2
	top.offset_bottom = 15
	top.add_theme_constant_override("separation", 4)
	add_child(top)
	top.add_child(UiParts.back_button(tr("< Map"), func(): get_tree().change_scene_to_file("res://scenes/play_map.tscn")))
	var title := UiParts.line(tr("Sleep"), 9, Color("f3e3b3"))
	top.add_child(title)
	_purse = Money.new(int(_save.get("pearls", 0)), 8, Color("ffd166"))
	top.add_child(_purse)

	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.offset_left = 4
	scroll.offset_right = -4
	scroll.offset_top = 18
	scroll.offset_bottom = -2
	TapSize.under_bar(scroll)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	_box = VBoxContainer.new()
	_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_box.add_theme_constant_override("separation", 4)
	scroll.add_child(_box)
	_build()


func _build() -> void:
	var place := str(_save.get("location", ""))
	var full := Skills.max_energy(_save)
	var now := int(_save.play.get("energy", 0))
	_box.add_child(_label(tr("A bed for the night in %s. Energy now: %d%%.") % [tr(place), Battery.percent(Battery.fraction_of(_save))], 8, Color("d7e6ec")))
	var buff := Inn.buff_name(_save)
	if buff != "":
		# As a chip, like the map's (issue #305): tap or hold for the sentence.
		var row := NoticeChips.new(HudIcons.icon("face"))
		row.chip(HudIcons.icon("buff"), {"tone": "gold"}, {"title": tr(buff), "text": tr("%s lasts until he sleeps again.") % tr(buff)})
		_box.add_child(row)
	if not TimeKeeper.is_night(_save):
		_box.add_child(_rest_card(full))
	for id in Inn.options(_save):
		if id == Inn.HOME:
			var home := Button.new()
			home.text = tr("Sleep at home (free)")
			home.pressed.connect(func(): _sleep(self, _save, Inn.HOME))
			home.set_meta("pad_start", true)   # a controller starts on the free bed, not the paid rest
			_box.add_child(home)
		elif id == Inn.ROUGH:
			_box.add_child(_rough(full, now))
		else:
			_box.add_child(_inn_card(Inn.tier(str(id)), full, now))
	# The tavern's games (#744), wherever there's an inn to pay for.
	if Tavern.here(_save):
		_box.add_child(_tavern_card())
	_box.add_child(_label(tr("Back home in %s, Sinoi sleeps for free and wakes with full energy.") % tr(Inn.home()), 7, Color("8b9bb4")))


## The Tavern card (#744): its games, played for a small prize, once a night.
func _tavern_card() -> PanelContainer:
	var card := _card(Color("8f563b"))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 1)
	card.add_child(col)
	col.add_child(_label(tr("Tavern"), 9, Color("f3e3b3")))
	col.add_child(_label(tr("Tavern games, played for a small prize. Each one once a night."), 7, Color("c0cbdc")))
	col.add_child(UiParts.button(tr("Go to the tavern"), func(): get_tree().change_scene_to_file(TavernScreen.SCENE)))
	return card


func _inn_card(t: Dictionary, full: int, now: int) -> PanelContainer:
	var id := str(t.id)
	var card := _card(Color("5a6988"))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 1)
	card.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 3)
	var pic := TextureRect.new()
	pic.texture = Money.icon(id)
	pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(pic)
	var name_label := _label(tr(Inn.name_at(str(_save.get("location", "")), id)), 9, Color("f3e3b3"))
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(name_label)
	col.add_child(head)
	# Its level by the name (issue #360), beside the ball's icon.
	if Inn.lore_name(str(_save.get("location", "")), id) != "":
		col.add_child(_label(tr(str(t.get("name", id))), 7, Color("9fc3d6")))
	col.add_child(_label(tr(str(t.get("about", ""))), 7, Color("c0cbdc")))
	var wake := Inn.wake_energy(id, full, now)
	col.add_child(_label(tr("Wake with %d%% energy.") % Battery.share(wake, _save), 7, Color("63c74d")))
	var b: Dictionary = t.get("buff", {})
	if not b.is_empty():
		var what := Inn.describe_buff(b)
		col.add_child(_label(tr(str(b.get("name", ""))) + (": " + what if what != "" else ""), 7, Color("b55088")))
	var stay := Money.button(tr("Stay: %s"), [Inn.price(id, str(_save.get("location", "")))], func(): _sleep(self, _save, id), 8)
	stay.disabled = not Inn.can_afford(_save, id)
	stay.set_meta("pad_start", true)   # a controller starts on the first bed he can pay for
	col.add_child(stay)
	return card


## By day (issue #482): rest until dusk, paid, and wake with full energy
## (TimeKeeper.rest_until_dusk). The day goes on; no new morning.
func _rest_card(full: int) -> PanelContainer:
	var card := _card(Color("ffd166"))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 1)
	card.add_child(col)
	col.add_child(_label(tr("Rest until dusk"), 9, Color("f3e3b3")))
	col.add_child(_label(tr("A nap through the day: wake at Monnalow with %d%% energy, and fish tonight.") % Battery.share(maxi(full, int(_save.play.get("energy", 0))), _save), 7, Color("c0cbdc")))
	var rest := Money.button(tr("Rest until dusk: %s"), [TimeKeeper.rest_price()], _rest, 8)
	rest.disabled = int(_save.get("pearls", 0)) < TimeKeeper.rest_price()
	col.add_child(rest)
	return card


func _rest() -> void:
	if TimeKeeper.rest_until_dusk(_save) != "":
		return
	get_node("/root/SaveManager").save_local()
	Sound.play("coins")
	Market.after_trip = false
	get_tree().change_scene_to_file("res://scenes/play_map.tscn")


func _rough(full: int, now: int) -> PanelContainer:
	var card := _card(Color("3a4466"))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 1)
	card.add_child(col)
	col.add_child(_label(tr("Sleep outside"), 9, Color("c0cbdc")))
	col.add_child(_label(tr("Free, cold and hungry. Wake with %d%% energy.") % Battery.share(Inn.wake_energy(Inn.ROUGH, full, now), _save), 7, Color("8b9bb4")))
	var b := Button.new()
	b.text = tr("Sleep outside")
	b.add_theme_font_size_override("font_size", 8)
	b.pressed.connect(func(): _sleep(self, _save, Inn.ROUGH))
	col.add_child(b)
	return card


func _card(border: Color) -> PanelContainer:
	var card := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("241c33")
	style.border_color = border
	style.set_border_width_all(1)
	style.set_content_margin_all(4)
	card.add_theme_stylebox_override("panel", style)
	return card


func _label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(100, 0)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l
