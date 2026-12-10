class_name BatterySaver
extends RefCounted
## Battery saver (issue #451): a switch in Settings, off by default. On, the
## game draws at most FPS frames a second; off, as many as the phone shows (a
## 120 Hz phone draws twice as many). A 180 x 320 pixel game looks the same at
## 60, so the cap mostly saves battery on fast screens. The mini-games' own
## clock (FightClock, #449) works at any frame rate.
##
## The save's settings.battery_saver holds it. SaveManager applies it whenever
## a save loads; the Settings switch applies it at once.
##
##   BatterySaver.apply(save.data.settings)

const FPS := 60


## Whether the battery saver is on in these settings (off when missing).
static func is_on(settings: Dictionary) -> bool:
	return bool(settings.get("battery_saver", false))


## Sets the engine's frame cap from these settings.
static func apply(settings: Dictionary) -> void:
	Engine.max_fps = FPS if is_on(settings) else 0
