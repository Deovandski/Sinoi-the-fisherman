shader_type canvas_item;
// A town's picture by night (CityView): everything turns blue and dark, and
// the windows, which the drawn pictures paint in one colour of their own, light
// up. A picture whose type has no such colour only darkens.
// On the way in and out (TownZoom) it lies on the world map, and `soft` fades
// it towards a rounded border, the curve The Lenders of Vraki uses.

uniform float night : hint_range(0.0, 1.0) = 0.0;
uniform float soft : hint_range(0.0, 1.0) = 0.0;
uniform bool has_windows = false;
uniform vec3 windows = vec3(0.255, 0.345, 0.478);
uniform vec3 lit = vec3(0.957, 0.984, 1.0);   // Fost stone lamps are white (#1173)
uniform vec3 dark = vec3(0.34, 0.42, 0.66);

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	bool window = has_windows && distance(c.rgb, windows) < 0.02;
	vec2 d = abs(UV * 2.0 - 1.0);
	float edge = 1.0 - pow(d.x * d.x * d.x * d.x + d.y * d.y * d.y * d.y, 0.25);
	COLOR = vec4(mix(c.rgb, window ? lit : c.rgb * dark, night), c.a * COLOR.a * mix(1.0, smoothstep(0.0, 0.32, edge), soft));
}
