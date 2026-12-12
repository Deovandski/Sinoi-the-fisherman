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

void fragment() {
	vec4 c = COLOR;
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
		vec2 cell = fract(FRAGCOORD.xy / px);
		float edge = (cell.x < 1.0 / px || cell.y < 1.0 / px) ? grid : 0.0;
		float row = cell.y > 0.5 ? scanlines : 0.0;
		vec3 shade = glow ? vec3(0.0) : backdrop.rgb * 0.82;
		rgb = mix(rgb, shade, max(edge, row));
	}
	COLOR = vec4(rgb, c.a);
}
