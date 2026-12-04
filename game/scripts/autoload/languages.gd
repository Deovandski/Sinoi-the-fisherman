extends Node
## The game's language (issue #212): English, or one of the series' fourteen
## translations (game/i18n/<code>.po, written with tools/game_i18n.py).
## settings.language in the save is "" (follow the device's language) or a
## code; Settings lists them by their own names. Fonts: Godot's default font
## covers the Latin languages; Noto Sans fallbacks, cut down to the characters
## the game uses (tools/game_fonts.py), cover Chinese, Japanese, Korean,
## Arabic, Thai and Hindi. The chosen language's font goes first, so Japanese
## gets Japanese kanji shapes and Chinese gets Chinese ones.
##
##   Languages.choose("ja")      # saves, switches and reloads the screen
##   Languages.current()         # "ja", or "en"

## code -> [Godot locale, its own name]. The same list as tools/game_i18n.py.
const LIST := {
	"en": ["en", "English"],
	"zh": ["zh_CN", "中文（简体）"],
	"ja": ["ja", "日本語"],
	"pt": ["pt_BR", "Português (Brasil)"],
	"es": ["es_ES", "Español (España)"],
	"ar": ["ar", "العربية"],
	"ko": ["ko", "한국어"],
	"ms": ["ms", "Bahasa Melayu"],
	"th": ["th", "ไทย"],
	"de": ["de", "Deutsch"],
	"vi": ["vi", "Tiếng Việt"],
	"it": ["it", "Italiano"],
	"fr": ["fr", "Français"],
	"hi": ["hi", "हिन्दी"],
	"id": ["id", "Bahasa Indonesia"],
}
const FONT_DIR := "res://assets/fonts/"
## code -> its fallback font (the others still follow it).
const FONTS := {
	"zh": "noto_sans_sc.otf",
	"ja": "noto_sans_jp.otf",
	"ko": "noto_sans_kr.otf",
	"ar": "noto_sans_arabic.ttf",
	"th": "noto_sans_thai.ttf",
	"hi": "noto_sans_devanagari.ttf",
}
## The order fallbacks are tried in for every other language.
const FONT_ORDER := ["zh", "ja", "ko", "ar", "th", "hi"]

var _fonts := {}


func _ready() -> void:
	for code in FONTS:
		var path: String = FONT_DIR + FONTS[code]
		if ResourceLoader.exists(path):
			_fonts[code] = load(path)
	apply()
	var save := get_node_or_null("/root/SaveManager")
	if save != null:
		save.changed.connect(apply)


## The language in use: the save's choice, or the device's when it has none
## (and we have it), or English.
func current() -> String:
	var chosen := chosen_code()
	if chosen != "":
		return chosen
	return device()


## What Settings shows as picked: "" (the device's language) or a code.
func chosen_code() -> String:
	var save := get_node_or_null("/root/SaveManager")
	if save == null:
		return ""
	var code := str(save.data.get("settings", {}).get("language", ""))
	return code if LIST.has(code) else ""


## The device's language, if the game has it; English otherwise.
func device() -> String:
	var lang := OS.get_locale_language()
	return lang if LIST.has(lang) else "en"


## Sets the locale and the fonts for the language in use.
func apply() -> void:
	var code := current()
	TranslationServer.set_locale(str(LIST[code][0]))
	_set_fonts(code)


## Picks a language ("" = the device's), saves it and redraws the screen in it.
func choose(code: String) -> void:
	var save := get_node_or_null("/root/SaveManager")
	if save == null:
		return
	if not save.data.has("settings"):
		save.data["settings"] = {}
	save.data.settings["language"] = code if LIST.has(code) else ""
	save.save_local()
	apply()
	if get_tree().current_scene != null:
		get_tree().reload_current_scene()


func _set_fonts(code: String) -> void:
	var base := ThemeDB.fallback_font
	if base == null:
		return
	var order: Array[Font] = []
	if _fonts.has(code):
		order.append(_fonts[code])
	for other in FONT_ORDER:
		if other != code and _fonts.has(other):
			order.append(_fonts[other])
	base.fallbacks = order
