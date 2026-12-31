class_name CastleMood
extends RefCounted
## The mood of Bahyum's Moody Castle on a day, the World Lore's Bahyum-meter:
## worked out from the Vraki date alone, so it's the same in every game and on
## the series' website. The steps are the lore's (HusbandOutWorld
## tools/castle_mood.py, mood()): every Vraki week has a value from a fixed
## hash of its number, and the days between ease from one to the next.
##
##   CastleMood.band(day)   # 1 Good Mood, 2 Restless, 3 Moody, 4 Bad Mood, 5 Furious
##   CastleMood.calm(day)   # the castle isn't moody: the road past it is open

const WEEK := 5
const BANDS := 5
const MOODY := 3


static func _hash(x: int) -> int:
	x &= 0xffffffff
	x ^= x >> 16
	x = (x * 0x7feb352d) & 0xffffffff
	x ^= x >> 15
	x = (x * 0x846ca68b) & 0xffffffff
	return x ^ (x >> 16)


## From 0, calmest, to 1, on a day counted from Asa 1st of year 0.
static func at_ordinal(n: int) -> float:
	var k := floori(float(n) / WEEK)
	var f := float(n - k * WEEK) / WEEK
	var a := _hash(k) / 4294967296.0
	var b := _hash(k + 1) / 4294967296.0
	return a + (b - a) * f * f * (3.0 - 2.0 * f)


## The status on game day `day`, 1 (Good Mood) to 5 (Furious).
static func band(day: int) -> int:
	return mini(BANDS, int(at_ordinal(VrakiDate.day_number(day)) * BANDS) + 1)


static func calm(day: int) -> bool:
	return band(day) < MOODY
