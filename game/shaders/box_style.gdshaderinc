// The look's colouring (issue #576), shared by box_style.gdshader (drawn on
// each thing as it's drawn) and box_style_baked.gdshader (on the finished
// box, once: issue #965). FightStage sets the uniforms.

uniform bool glow = false;
uniform vec4 backdrop : source_color = vec4(0.64, 0.71, 0.61, 1.0);
uniform vec4 ink : source_color = vec4(0.14, 0.17, 0.14, 1.0);
uniform vec4 water : source_color = vec4(0.086, 0.196, 0.29, 1.0);
uniform vec4 keep[5];
uniform vec4 keep_to[5];
uniform int keep_count = 0;
// A gap between the screen's pixels (dot matrix), and dark lines between rows.
uniform float grid = 0.0;
uniform float scanlines = 0.0;
// How many window pixels one game pixel takes (the screen's whole scale).
uniform float px = 1.0;

// A signal colour drawn see-through over the water (issue #965): on the
// finished picture it's a blend of the two, on the line from the water to
// the signal. Returns the signal's index (-1: none) and in `t` how much of
// it shows, so the baked look can colour it as the drawn-on one did.
int faded_signal(vec3 c, out float t) {
	int best = -1;
	float best_r = 0.035;
	t = 0.0;
	for (int i = 0; i < keep_count; i++) {
		vec3 d = keep[i].rgb - water.rgb;
		float dd = dot(d, d);
		if (dd < 0.0001) {
			continue;
		}
		float k = clamp(dot(c - water.rgb, d) / dd, 0.0, 1.0);
		float r = distance(c, water.rgb + k * d);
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
	vec3 v = c - water.rgb;
	j = -1;
	a = 0.0;
	b = 0.0;
	for (int p = 0; p < keep_count; p++) {
		for (int q = p + 1; q < keep_count; q++) {
			vec3 d1 = keep[p].rgb - water.rgb;
			vec3 d2 = keep[q].rgb - water.rgb;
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

vec3 box_style(vec4 c, vec2 fragcoord) {

	vec3 rgb = c.rgb;
	bool kept = false;
	for (int i = 0; i < keep_count; i++) {
		if (distance(c.rgb, keep[i].rgb) < 0.04) {
			rgb = keep_to[i].rgb;
			kept = true;
		}
	}
	if (!kept) {
		// How much it stands out from the water, in three steps.
		float stand = smoothstep(0.04, 0.42, distance(c.rgb, water.rgb));
		float luma = dot(c.rgb, vec3(0.299, 0.587, 0.114));
		// A glowing screen lights what's bright; an LCD inks what stands out.
		float amount = glow ? max(pow(luma, 1.6) * 1.1, stand * 0.3) : stand;
		amount = ceil(amount * 3.0 - 0.15) / 3.0;
		if (distance(c.rgb, water.rgb) < 0.03) {
			amount = 0.0;   // the water itself is the screen
		}
		rgb = mix(backdrop.rgb, ink.rgb, clamp(amount, 0.0, 1.0));
	}
	if (px >= 2.0) {
		vec2 cell = fract(fragcoord / px);
		float edge = (cell.x < 1.0 / px || cell.y < 1.0 / px) ? grid : 0.0;
		float row = cell.y > 0.5 ? scanlines : 0.0;
		vec3 shade = glow ? vec3(0.0) : backdrop.rgb * 0.82;
		rgb = mix(rgb, shade, max(edge, row));
	}
	return rgb;
}
