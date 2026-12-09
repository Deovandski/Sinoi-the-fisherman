class_name Art
extends RefCounted
## The illustrator's art first, the placeholder after (issue #433; Deovandski,
## 2026-12-08: "From a game standpoint when compiling prefer the Illustrator
## version if it exists over the placeholder").
##
## The illustrator (MorningSaph) puts her version of a picture in
## res://assets/illustrations/ under the same path and name as the
## placeholder in res://assets/placeholder/ (docs/art/ILLUSTRATOR-WORKFLOW.md).
## Every place that loads a placeholder asks Art first:
##
##   Art.find("res://assets/placeholder/characters/sinoi.png")
##   # -> "res://assets/illustrations/characters/sinoi.png" if she drew it
##   Art.tex("res://assets/placeholder/taken/letter_drawing.png")   # its texture, or null
##
## A sheet (Aseprite .json + .png) counts only when both files are there, so
## a half-delivered sheet never breaks the game.

const PLACEHOLDER := "res://assets/placeholder/"
const ILLUSTRATIONS := "res://assets/illustrations/"


## The illustrator's version of a placeholder path if she has delivered it,
## else the path unchanged. Works for a file ("…/sinoi.png") and for a sheet's
## base path without extension ("…/characters/sinoi").
static func find(path: String) -> String:
	if not path.begins_with(PLACEHOLDER):
		return path
	var hers := ILLUSTRATIONS + path.trim_prefix(PLACEHOLDER)
	if path.get_extension() == "":   # a sheet: both halves
		return hers if FileAccess.file_exists(hers + ".json") and ResourceLoader.exists(hers + ".png") else path
	if path.get_extension() == "json":
		return hers if FileAccess.file_exists(hers) else path
	return hers if ResourceLoader.exists(hers) else path


## True if the illustrator has delivered her version of this placeholder path.
static func is_hers(path: String) -> bool:
	return find(path) != path


## The texture for a placeholder path, hers first; null if neither exists.
static func tex(path: String) -> Texture2D:
	var p := find(path)
	return load(p) if ResourceLoader.exists(p) else null


## The illustrator's version of an asset_status key ("characters/sinoi",
## "fish/fish_karkoi"): any file of hers whose name starts with it.
static func has_illustration(key: String) -> bool:
	var dir := (ILLUSTRATIONS + key).get_base_dir()
	var stem := key.get_file()
	var d := DirAccess.open(dir)
	if d == null:
		return false
	for f in d.get_files():
		if f.begins_with(stem) and not f.ends_with(".import"):
			return true
	return false
