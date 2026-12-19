// The season's colouring (issue #173), shared by season_box.gdshader (drawn
// on each thing as it's drawn) and season_box_baked.gdshader (on the
// finished box, once: issue #965). FightStage sets the uniforms.

uniform vec4 green_to : source_color = vec4(0.39, 0.78, 0.3, 1.0);
uniform float green_amount = 0.0;
uniform float saturation = 1.0;
uniform vec4 tint : source_color = vec4(1.0);
uniform float tint_amount = 0.0;
uniform vec4 water_from : source_color = vec4(0.086, 0.196, 0.29, 1.0);
uniform vec4 water_to : source_color = vec4(0.086, 0.196, 0.29, 1.0);
uniform vec4 keep[6];
uniform int keep_count = 0;

vec3 to_hsv(vec3 c) {
	vec4 k = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, k.wz), vec4(c.gb, k.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	float e = 1.0e-10;
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}

// A signal colour drawn see-through over the water (issue #965), as in
// box_style.gdshaderinc: the signal's index (-1: none), and how much shows.
int faded_signal(vec3 c, out float t) {
	int best = -1;
	float best_r = 0.035;
	t = 0.0;
	for (int i = 0; i < keep_count; i++) {
		vec3 d = keep[i].rgb - water_from.rgb;
		float dd = dot(d, d);
		if (dd < 0.0001) {
			continue;
		}
		float k = clamp(dot(c - water_from.rgb, d) / dd, 0.0, 1.0);
		float r = distance(c, water_from.rgb + k * d);
		if (k > 0.08 && r < best_r) {
			best = i;
			best_r = r;
			t = k;
		}
	}
	return best;
}

// Two signal colours drawn see-through over each other on the water (issue
// #965), like a meter's gold over its white: the two signals' indexes (-1:
// not two signals) and in `a` and `b` how much of each shows.
int faded_pair(vec3 c, out int j, out float a, out float b) {
	vec3 v = c - water_from.rgb;
	j = -1;
	a = 0.0;
	b = 0.0;
	for (int p = 0; p < keep_count; p++) {
		for (int q = p + 1; q < keep_count; q++) {
			vec3 d1 = keep[p].rgb - water_from.rgb;
			vec3 d2 = keep[q].rgb - water_from.rgb;
			float m11 = dot(d1, d1);
			float m12 = dot(d1, d2);
			float m22 = dot(d2, d2);
			float det = m11 * m22 - m12 * m12;
			if (abs(det) < 0.0001) {
				continue;
			}
			float r1 = dot(d1, v);
			float r2 = dot(d2, v);
			float x = (r1 * m22 - r2 * m12) / det;
			float y = (r2 * m11 - r1 * m12) / det;
			if (x > 0.04 && y > 0.04 && x <= 1.0 && y <= 1.0 && distance(v, x * d1 + y * d2) < 0.03) {
				j = q;
				a = x;
				b = y;
				return p;
			}
		}
	}
	return -1;
}

vec4 season_box(vec4 c) {

	bool kept = false;
	for (int i = 0; i < keep_count; i++) {
		if (distance(c.rgb, keep[i].rgb) < 0.04) {
			kept = true;
		}
	}
	if (distance(c.rgb, water_from.rgb) < 0.02) {
		// The box's own water takes the season's colour.
		c.rgb = water_to.rgb;
		kept = true;
	}
	if (!kept) {
		vec3 hsv = to_hsv(c.rgb);
		// How "leafy green" this is: green to teal hues, not grey.
		float leaf = smoothstep(0.14, 0.2, hsv.x) * (1.0 - smoothstep(0.46, 0.52, hsv.x)) * smoothstep(0.12, 0.3, hsv.y);
		vec3 swapped = green_to.rgb * (hsv.z / max(to_hsv(green_to.rgb).z, 0.01));
		vec3 rgb = mix(c.rgb, clamp(swapped, 0.0, 1.0), leaf * green_amount);
		float grey = dot(rgb, vec3(0.299, 0.587, 0.114));
		rgb = mix(vec3(grey), rgb, saturation);
		rgb = mix(rgb, rgb * tint.rgb * 1.25, tint_amount);
		c.rgb = clamp(rgb, 0.0, 1.0);
	}
	return c;
}
