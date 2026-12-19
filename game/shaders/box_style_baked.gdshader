// The mini-games' look (issue #576) on the finished fight box, once (issue
// #965; Deovandski: "apply the season colours once to the finished fight box
// image"): FightStage draws the box into a CanvasGroup and this colours the
// picture it made, so every pixel is coloured once instead of every thing
// drawn over it. The colouring is box_style.gdshaderinc's.
shader_type canvas_item;

#include "res://shaders/box_style.gdshaderinc"

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;

void fragment() {
	vec4 c = textureLod(screen_texture, SCREEN_UV, 0.0);
	if (c.a > 0.0001) {
		c.rgb /= c.a;
	}
	// A see-through signal over the water: the water's colour and the
	// signal's, mixed as much as it showed (as when each was coloured apart).
	float t;
	int i = faded_signal(c.rgb, t);
	vec3 rgb = box_style(c, FRAGCOORD.xy);
	vec3 under = box_style(vec4(water.rgb, 1.0), FRAGCOORD.xy);
	if (i >= 0 && t < 0.97) {
		rgb = mix(under, box_style(vec4(keep[i].rgb, 1.0), FRAGCOORD.xy), t);
	} else if (i < 0) {
		int j;
		float x;
		float y;
		int k = faded_pair(c.rgb, j, x, y);
		if (k >= 0) {
			rgb = clamp(under + x * (box_style(vec4(keep[k].rgb, 1.0), FRAGCOORD.xy) - under) + y * (box_style(vec4(keep[j].rgb, 1.0), FRAGCOORD.xy) - under), 0.0, 1.0);
		}
	}
	COLOR *= vec4(rgb, c.a);
}
