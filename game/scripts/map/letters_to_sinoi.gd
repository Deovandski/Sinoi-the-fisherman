class_name LettersToSinoi
extends RefCounted
## Letters flown to Sinoi (issue #1148). Winga mail lands only at a town with a
## Forway embassy (Deovandski, 2026-12-26, in the World Lore: a letter to a
## place without one waits at the nearest embassy town, and somebody has to
## pick it up there). In a town with an embassy a letter reaches him as it
## lands; anywhere else, or on the road, it waits until he's next in one. That's
## a loan shark's answer, the sharks' threat, Forway's warning and its calling
## in of his debt, and Itanema's wish. Nothing counts against him before he has
## the letter (Deovandski, 2026-12-31, #1176: "Make it official that sinoi has to
## receive the letter (Forway officials can be paid to deliver the letter and the
## sender is notified.) This adds a better "hiding away" mechanic"): so the
## sharks and Forway, tired of waiting, pay a Forway official to bring theirs.
##
##   LettersToSinoi.pick_up(save)   # the map opens: hands over what waited
##   LettersToSinoi.waiting(save)   # how many wait while he's somewhere with no embassy
##   LettersToSinoi.office(save)    # and at which town's embassy
##   LettersToSinoi.served(save, letter)   # "" not yet, "embassy", or "hand": an official brought it


static func here(save: Dictionary) -> String:
	return str(save.get("location", ""))


static func can_get(save: Dictionary) -> bool:
	return Winga.has_embassy(here(save)) and (save.get("play", {}).get("journey", {}) as Dictionary).is_empty()


## How a letter to him ({"arrives": day}) reaches him today: "embassy" (it has
## landed, and he's in a town with one), "hand" (it waited so long that an
## official has been paid and has walked to him) or "" (not yet).
static func served(save: Dictionary, letter: Dictionary) -> String:
	if letter.is_empty():
		return ""
	var waited := int(save.play.get("day", 1)) - int(letter.get("arrives", 0))
	if waited < 0:
		return ""
	if can_get(save):
		return "embassy"
	return "hand" if waited >= by_hand_days(save) else ""


## The days a landed letter waits before an official hands it to him: the
## sender's patience (loans.json "letters"), then a day a circle on the road
## from the embassy that keeps it.
static func by_hand_days(save: Dictionary) -> int:
	var walk := int(Travel.find(office(save), here(save)).get("circles", 0))
	return int(Loans.config().get("letters", {}).get("by_hand_after", 3)) + walk


static func office(save: Dictionary) -> String:
	return Winga.office(here(save))


## Hands over what waited for him (a shark's answer opens on a screen of its
## own: Loans.replies_due). Returns whether anything did.
static func pick_up(save: Dictionary) -> bool:
	var warned := ForwayDebt.pick_up(save)
	var wished := ItanemaWish.pick_up(save)
	var threatened := Loans.pick_up_threat(save)
	return warned or wished or threatened


static func waiting(save: Dictionary) -> int:
	if can_get(save):
		return 0
	return Loans.answers_landed(save).size() + int(Loans.threat_waits(save)) + int(ForwayDebt.landed(save)) + int(not ItanemaWish.unread(save).is_empty())


## What the map's chip and the loan sharks' screen say about them.
static func text(save: Dictionary) -> String:
	var n := waiting(save)
	var town := TranslationServer.translate(str(Travel.place(office(save)).get("name", office(save))))
	return TranslationServer.translate_plural("%d letter waits for Sinoi at a Forway embassy. The nearest is in %s.", "%d letters wait for Sinoi at a Forway embassy. The nearest is in %s.", n) % [n, town]
