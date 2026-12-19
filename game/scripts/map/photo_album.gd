class_name PhotoAlbum
extends RefCounted
## The Photo album (issue #952; Deovandski picked it from Claude's
## proposals): every picture taken with Take a pic (#727) is kept in the
## Journal. It keeps the picture's recipe, not the image, and PhotoCard draws
## it again when it's opened, so saves stay small and the illustrator's art
## shows up in old pictures too. Up to photo.json's `album_max`; past it the
## oldest that isn't a favourite goes. Kept over a new game, like the Journal.
##
## In the save, album: [{"fish", "pose", "spot", "day" (the game day it was
## taken), "entry" (what the card shows of the catch then), "fav"}], oldest first.

const ENTRY_KEYS := ["caught", "biggest_cm", "biggest_quality", "biggest", "first_day"]


static func list(save: Dictionary) -> Array:
	if typeof(save.get("album")) != TYPE_ARRAY:
		save["album"] = []
	return save.album


static func max_photos() -> int:
	return int(PhotoCard.data().get("album_max", 60))


## Keeps a picture just taken. Returns its place in the list.
static func add(save: Dictionary, fish: String, pose: String, spot: String, entry: Dictionary) -> int:
	var keep := {}
	for k in ENTRY_KEYS:
		if entry.has(k):
			keep[k] = entry[k].duplicate(true) if entry[k] is Dictionary else entry[k]
	var photos := list(save)
	photos.append({"fish": fish, "pose": pose, "spot": spot, "day": int(save.get("play", {}).get("day", 1)), "entry": keep, "fav": false})
	while photos.size() > max_photos():
		var drop := -1
		for i in photos.size():
			if not bool(photos[i].get("fav", false)):
				drop = i
				break
		if drop < 0:
			break
		photos.remove_at(drop)
	return photos.size() - 1


static func remove(save: Dictionary, i: int) -> void:
	var photos := list(save)
	if i >= 0 and i < photos.size():
		photos.remove_at(i)


## Favourite or not; returns the new state.
static func toggle_fav(save: Dictionary, i: int) -> bool:
	var photos := list(save)
	if i < 0 or i >= photos.size():
		return false
	photos[i].fav = not bool(photos[i].get("fav", false))
	return bool(photos[i].fav)


## How many pictures of `fish` the album holds.
static func count_of(save: Dictionary, fish: String) -> int:
	return list(save).filter(func(p): return str(p.get("fish", "")) == fish).size()


## The newest picture of `fish`, or of anything when `fish` is "" (-1: none).
static func newest(save: Dictionary, fish := "") -> int:
	var photos := list(save)
	for i in range(photos.size() - 1, -1, -1):
		if fish == "" or str(photos[i].get("fish", "")) == fish:
			return i
	return -1
