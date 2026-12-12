// The world map's paper (issue #632, a tailor's skin): the map's picture
// redone as old parchment (warm sepia), a night sky (dark blue), a
// blueprint (white lines on blue) or pixels (#660). Only the picture: the
// places, icons and words on top keep their colours. MapView sets `paper`
// (0 plain, 1 parchment, 2 night, 3 blueprint, 4 pixel).
//
// Parchment (#660; Deovandski: "can you add a paper texture on it as well?")
// multiplies a tiling paper (ui/map_paper_texture, a placeholder the
// illustrator can replace) over the sepia, and darkens the edges a little.
// Pixel (#660; Deovandski: "offer a pixaleted version") samples the picture
// in square blocks of `block` of its own pixels and keeps fewer colours.
shader_type canvas_item;

uniform int paper = 0;
uniform sampler2D paper_tex : repeat_enable, filter_linear;
uniform vec2 paper_tiles = vec2(1.2, 0.6);
uniform float block = 12.0;
uniform float levels = 7.0;

void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	if (paper == 4) {
		vec2 cell = block / vec2(textureSize(TEXTURE, 0));
		vec2 uv = (floor(UV / cell) + 0.5) * cell;
		c = textureLod(TEXTURE, uv, log2(block)) * COLOR;
		c.rgb = floor(c.rgb * levels + 0.5) / levels;
	}
	float luma = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	if (paper == 1) {
		c.rgb = mix(c.rgb, vec3(luma * 1.05 + 0.08, luma * 0.92 + 0.05, luma * 0.7), 0.85);
		// The paper's grain and fibres, then the same tile far bigger and
		// offset for broad, faded stains, then darker edges.
		float grain = texture(paper_tex, UV * paper_tiles).r;
		float stains = texture(paper_tex, UV * 0.7 + vec2(0.37, 0.61)).r;
		vec2 edge = min(UV, 1.0 - UV);
		float vignette = smoothstep(0.0, 0.08, min(edge.x * 0.5, edge.y));
		c.rgb *= mix(0.78, 1.0, vignette) * pow(grain, 2.4) * mix(1.0, stains, 0.8) * 1.12;
	} else if (paper == 2) {
		c.rgb = mix(c.rgb, vec3(luma * 0.35, luma * 0.45, luma * 0.75 + 0.06), 0.9);
	} else if (paper == 3) {
		float lines = smoothstep(0.05, 0.25, abs(dFdx(luma)) + abs(dFdy(luma)));
		c.rgb = mix(vec3(0.07, 0.24, 0.48), vec3(0.85, 0.93, 1.0), clamp(lines + luma * 0.25, 0.0, 1.0));
	}
	COLOR = c;
}
