// The fight box in the season's colours (issue #173): the minigames follow
// the season like the fishing backgrounds do. Leafy greens turn to the
// season's colour, colours fade (winter) and a light tint goes over the
// rest; the box's water gets the season's own colour. The fight's own signal colours (good, bad, the target, touches:
// FightMode's GOLD, GREEN, RED, CYAN, WHITE) are left exactly as they are,
// so play reads the same all year. The numbers come from fight_modes.json
// ("box" > "seasons"); FightStage sets them.
shader_type canvas_item;

uniform vec4 green_to : source_color = vec4(0.39, 0.78, 0.3, 1.0);
uniform float green_amount = 0.0;
uniform float saturation = 1.0;
uniform vec4 tint : source_color = vec4(1.0);
uniform float tint_amount = 0.0;
uniform vec4 water_from : source_color = vec4(0.086, 0.196, 0.29, 1.0);
uniform vec4 water_to : source_color = vec4(0.086, 0.196, 0.29, 1.0);
uniform vec4 keep[6];
uniform int keep_count = 0;
// Issue #965: the work this shader does for every pixel is kept small. The
// season's green is read once (its brightness is its largest channel, as
// to_hsv() would give), and a season that turns no greens (summer) skips the
// hue test. Each pixel comes out exactly as before.

vec3 to_hsv(vec3 c) {
	vec4 k = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, k.wz), vec4(c.gb, k.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	float e = 1.0e-10;
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}

void fragment() {
	vec4 c = COLOR;
	bool kept = false;
	for (int i = 0; i < keep_count; i++) {
		if (distance(c.rgb, keep[i].rgb) < 0.04) {
			kept = true;
			break;
		}
	}
	if (distance(c.rgb, water_from.rgb) < 0.02) {
		// The box's own water takes the season's colour.
		c.rgb = water_to.rgb;
		kept = true;
	}
	if (!kept) {
		vec3 rgb = c.rgb;
		if (green_amount > 0.0) {
			vec3 hsv = to_hsv(c.rgb);
			// How "leafy green" this is: green to teal hues, not grey.
			float leaf = smoothstep(0.14, 0.2, hsv.x) * (1.0 - smoothstep(0.46, 0.52, hsv.x)) * smoothstep(0.12, 0.3, hsv.y);
			float green_value = max(green_to.r, max(green_to.g, green_to.b));
			vec3 swapped = green_to.rgb * (hsv.z / max(green_value, 0.01));
			rgb = mix(c.rgb, clamp(swapped, 0.0, 1.0), leaf * green_amount);
		}
		float grey = dot(rgb, vec3(0.299, 0.587, 0.114));
		rgb = mix(vec3(grey), rgb, saturation);
		rgb = mix(rgb, rgb * tint.rgb * 1.25, tint_amount);
		c.rgb = clamp(rgb, 0.0, 1.0);
	}
	COLOR = c;
}
