// The mini-games' look (issue #576; data/styles.json, kind "minigames"):
// every fish game and land game drawn through one shader on the fight box,
// so they all change look together and no mode is redrawn. The box's water
// becomes the screen's backdrop; everything else becomes ink, as strong as it
// stands out from the water, in three steps, like segments on a handheld's
// LCD ("lcd": dark ink on a pale screen) or a glowing monitor ("glow": bright
// ink on a dark screen). The fight's own signal colours (FightMode's GOLD,
// GREEN, RED, CYAN, WHITE) each become an ink of their own, so good, bad and
// the target still read apart. FightStage sets the uniforms.
shader_type canvas_item;

#include "res://shaders/box_style.gdshaderinc"

void fragment() {
	COLOR = vec4(box_style(COLOR, FRAGCOORD.xy), COLOR.a);
}
