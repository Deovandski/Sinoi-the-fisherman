// The world map's paper (issue #632, a tailor's skin): the map's picture
// redone as old parchment (warm sepia), a night sky (dark blue), a
// blueprint (white lines on blue) or pixels (#660). Only the picture: the
// places, icons and words on top keep their colours. MapView sets `paper`
// (0 plain, 1 parchment, 2 night, 3 blueprint, 4 pixel, 5 treasure, 6 ink,
// 7 watercolour, 8 lcd, 9 contour, 10 stained glass; MapView.PAPERS).
//
// Parchment (#660; Deovandski: "can you add a paper texture on it as well?")
// multiplies a tiling paper (ui/map_paper_texture, a placeholder the
// illustrator can replace) over the sepia, and darkens the edges a little.
// Pixel (#660; Deovandski: "offer a pixaleted version") samples the picture
// in square blocks of `block` of its own pixels and keeps fewer colours.
// The rest (#660; Deovandski: "add those options for shaders on the world map
// as well", Claude's proposal): Treasure map (scorched parchment, burnt
// edges), Ink sketch (pen lines and hatching on cream), Watercolour (soft
// washes, darker where colours meet), Old LCD (Pocket LCD's greens), Contour
// lines (the land as height rings) and Stained glass (flat colours in dark
// lead lines).
shader_type canvas_item;

uniform int paper = 0;
uniform sampler2D paper_tex : repeat_enable, filter_linear;
uniform vec2 paper_tiles = vec2(1.2, 0.6);
uniform float block = 12.0;
uniform float levels = 7.0;

// The picture softened: nine taps `r` of its own pixels apart (the map's
// picture has no mipmaps to blur with).
vec4 soft(sampler2D tex, vec2 uv, float r) {
	vec2 d = r / vec2(textureSize(tex, 0));
	vec4 sum = vec4(0.0);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			sum += texture(tex, uv + vec2(float(x), float(y)) * d);
		}
	}
	return sum / 9.0;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	if (paper == 4) {
		vec2 cell = block / vec2(textureSize(TEXTURE, 0));
		vec2 uv = (floor(UV / cell) + 0.5) * cell;
		c = textureLod(TEXTURE, uv, log2(block)) * COLOR;
		c.rgb = floor(c.rgb * levels + 0.5) / levels;
	}
	if (paper == 6 || paper == 9 || paper == 10) {
		// Ink sketch, Contour lines and Stained glass read a softer picture
		// (a lower mip), so their lines follow the land's shapes, not every leaf.
		c = soft(TEXTURE, UV, paper == 6 ? 3.0 : (paper == 9 ? 16.0 : 7.0)) * COLOR;
	}
	if (paper == 7) {
		// Watercolour: the picture blurred, then
		// softened into fewer, lighter washes.
		vec4 w = soft(TEXTURE, UV, 4.0);
		c.rgb = floor(w.rgb * 5.0 + 0.5) / 5.0;
		c.rgb = mix(c.rgb, vec3(1.0), 0.18);
	}
	float luma = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	float grain = texture(paper_tex, UV * paper_tiles).r;
	vec2 edge = min(UV, 1.0 - UV);
	float lines = smoothstep(0.04, 0.2, abs(dFdx(luma)) + abs(dFdy(luma)));
	if (paper == 1) {
		c.rgb = mix(c.rgb, vec3(luma * 1.05 + 0.08, luma * 0.92 + 0.05, luma * 0.7), 0.85);
		// The paper's grain and fibres, then the same tile far bigger and
		// offset for broad, faded stains, then darker edges.
		float stains = texture(paper_tex, UV * 0.7 + vec2(0.37, 0.61)).r;
		float vignette = smoothstep(0.0, 0.08, min(edge.x * 0.5, edge.y));
		c.rgb *= mix(0.78, 1.0, vignette) * pow(grain, 2.4) * mix(1.0, stains, 0.8) * 1.12;
	} else if (paper == 2) {
		c.rgb = mix(c.rgb, vec3(luma * 0.35, luma * 0.45, luma * 0.75 + 0.06), 0.9);
	} else if (paper == 3) {
		float bp = smoothstep(0.05, 0.25, abs(dFdx(luma)) + abs(dFdy(luma)));
		c.rgb = mix(vec3(0.07, 0.24, 0.48), vec3(0.85, 0.93, 1.0), clamp(bp + luma * 0.25, 0.0, 1.0));
	} else if (paper == 5) {
		// Treasure map: deep sepia on paper, scorched toward the edges along a
		// ragged line (the paper's own grain makes it ragged).
		c.rgb = vec3(luma * 1.0 + 0.16, luma * 0.82 + 0.09, luma * 0.5 + 0.02) * pow(grain, 2.0);
		float burn = min(edge.x * 0.5, edge.y) * 14.0 - texture(paper_tex, UV * 2.3).r * 0.9;
		c.rgb *= smoothstep(-0.25, 0.35, burn);
		c.rgb = mix(vec3(0.08, 0.04, 0.02), c.rgb, smoothstep(-0.4, -0.1, burn));
	} else if (paper == 6) {
		// Ink sketch: pen lines where the picture changes, hatching in the
		// dark parts (two directions for the darkest), all on cream.
		vec2 f = FRAGCOORD.xy;
		float hatch = 0.0;
		if (luma < 0.32 && mod(f.x + f.y, 4.0) < 1.0) hatch = 1.0;
		if (luma < 0.18 && mod(f.x - f.y, 4.0) < 1.0) hatch = 1.0;
		float ink = max(lines, hatch * 0.8);
		c.rgb = mix(vec3(0.95, 0.91, 0.8) * mix(1.0, grain, 0.5), vec3(0.12, 0.1, 0.12), ink);
	} else if (paper == 7) {
		// Watercolour: the washes darken where they meet, on paper.
		c.rgb = (c.rgb - lines * 0.22) * mix(1.0, grain, 0.6);
	} else if (paper == 8) {
		// Old LCD: four of Pocket LCD's greens, in blocks.
		vec2 cell = 6.0 / vec2(textureSize(TEXTURE, 0));
		float l = dot(textureLod(TEXTURE, (floor(UV / cell) + 0.5) * cell, log2(6.0)).rgb, vec3(0.299, 0.587, 0.114));
		float k = floor(clamp(l, 0.0, 0.999) * 4.0) / 3.0;
		c.rgb = mix(vec3(0.137, 0.169, 0.137), vec3(0.639, 0.706, 0.608), k);
	} else if (paper == 9) {
		// Contour lines: brightness as height, a ring every tenth of it, on
		// pale survey paper; the sea a flat blue.
		float h = luma * 26.0;
		float ring = smoothstep(0.4, 0.4 + fwidth(h), abs(fract(h) - 0.5));
		vec3 base = (c.b > c.r * 1.15 && c.b > c.g) ? vec3(0.74, 0.85, 0.92) : vec3(0.95, 0.93, 0.86);
		c.rgb = mix(base, vec3(0.45, 0.3, 0.2), clamp(ring, 0.0, 1.0));
	} else if (paper == 10) {
		// Stained glass: three bright levels a colour, dark lead lines where
		// the flat colours change, and light through it (brighter middles).
		vec3 glass = floor(c.rgb * 2.0 + 0.5) / 2.0;
		float lead = step(0.01, length(dFdx(glass)) + length(dFdy(glass)));
		c.rgb = mix(glass * 1.15 + 0.05, vec3(0.06, 0.05, 0.08), lead);
	}
	COLOR = c;
}
