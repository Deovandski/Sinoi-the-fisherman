// The season's colours (issue #173) on the finished fight box, once (issue
// #965): see box_style_baked.gdshader. The colouring is
// season_box.gdshaderinc's.
shader_type canvas_item;

#include "res://shaders/season_box.gdshaderinc"

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;

void fragment() {
	vec4 c = textureLod(screen_texture, SCREEN_UV, 0.0);
	if (c.a > 0.0001) {
		c.rgb /= c.a;
	}
	// A see-through signal over the water, mixed as when each was coloured apart.
	float t;
	int i = faded_signal(c.rgb, t);
	vec4 out_c = season_box(c);
	vec3 under = season_box(vec4(water_from.rgb, 1.0)).rgb;
	if (i >= 0 && t < 0.97) {
		out_c = vec4(mix(under, keep[i].rgb, t), c.a);
	} else if (i < 0) {
		int j;
		float x;
		float y;
		int k = faded_pair(c.rgb, j, x, y);
		if (k >= 0) {
			out_c = vec4(clamp(under + x * (keep[k].rgb - under) + y * (keep[j].rgb - under), 0.0, 1.0), c.a);
		}
	}
	COLOR *= out_c;
}
