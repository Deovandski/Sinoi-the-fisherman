class_name LettersToSinoi
extends RefCounted
## Letters flown to Sinoi (issue #1148). Winga mail lands only at a town with a
## Forway embassy (Deovandski, 2026-12-26, in the World Lore: a letter to a
## place without one waits at the nearest embassy town, and somebody has to
## pick it up there). In a town with an embassy a letter reaches him as it
## lands; anywhere else it waits until he's next in one. That's a loan shark's
## answer, Forway's warning and Itanema's wish. The sharks' threat isn't one of
## them: it always finds him, because a letter he never sees mustn't end the
## game.
##
##   LettersToSinoi.pick_up(save)   # the map opens: hands over what waited
##   LettersToSinoi.waiting(save)   # how many wait while he's somewhere with no embassy
##   LettersToSinoi.office(save)    # and at which town's embassy


static func here(save: Dictionary) -> String:
	return str(save.get("location", ""))


static func can_get(save: Dictionary) -> bool:
	return Winga.has_embassy(here(save))


static func office(save: Dictionary) -> String:
	return Winga.office(here(save))


## Hands over what waited for him (a shark's answer opens on a screen of its
## own: Loans.replies_due). Returns whether anything did.
static func pick_up(save: Dictionary) -> bool:
	var warned := ForwayDebt.pick_up(save)
	var wished := ItanemaWish.pick_up(save)
	return warned or wished


static func waiting(save: Dictionary) -> int:
	if can_get(save):
		return 0
	return Loans.answers_landed(save).size() + int(ForwayDebt.warning_landed(save)) + int(not ItanemaWish.unread(save).is_empty())


## What the map's chip and the loan sharks' screen say about them.
static func text(save: Dictionary) -> String:
	var n := waiting(save)
	var town := TranslationServer.translate(str(Travel.place(office(save)).get("name", office(save))))
	return TranslationServer.translate_plural("%d letter waits for Sinoi at a Forway embassy. The nearest is in %s.", "%d letters wait for Sinoi at a Forway embassy. The nearest is in %s.", n) % [n, town]
