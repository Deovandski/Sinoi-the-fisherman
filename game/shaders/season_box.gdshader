// The fight box in the season's colours (issue #173): the minigames follow
// the season like the fishing backgrounds do. Leafy greens turn to the
// season's colour, colours fade (winter) and a light tint goes over the
// rest; the box's water gets the season's own colour. The fight's own signal colours (good, bad, the target, touches:
// FightMode's GOLD, GREEN, RED, CYAN, WHITE) are left exactly as they are,
// so play reads the same all year. The numbers come from fight_modes.json
// ("box" > "seasons"); FightStage sets them.
shader_type canvas_item;

#include "res://shaders/season_box.gdshaderinc"

void fragment() {
	COLOR = season_box(COLOR);
}
