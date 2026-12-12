// The world map's paper (issue #632, a tailor's skin): the map's picture
// redone as old parchment (warm sepia), a night sky (dark blue) or a
// blueprint (white lines on blue). Only the picture: the places, icons and
// words on top keep their colours. MapView sets `paper` (0 plain, 1
// parchment, 2 night, 3 blueprint).
shader_type canvas_item;

uniform int paper = 0;

void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	float luma = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	if (paper == 1) {
		c.rgb = mix(c.rgb, vec3(luma * 1.05 + 0.08, luma * 0.92 + 0.05, luma * 0.7), 0.85);
	} else if (paper == 2) {
		c.rgb = mix(c.rgb, vec3(luma * 0.35, luma * 0.45, luma * 0.75 + 0.06), 0.9);
	} else if (paper == 3) {
		float lines = smoothstep(0.05, 0.25, abs(dFdx(luma)) + abs(dFdy(luma)));
		c.rgb = mix(vec3(0.07, 0.24, 0.48), vec3(0.85, 0.93, 1.0), clamp(lines + luma * 0.25, 0.0, 1.0));
	}
	COLOR = c;
}
