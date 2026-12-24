shader_type canvas_item;
// A town's picture by night (CityView): everything turns blue and dark, and
// the windows, which the drawn pictures paint in one colour of their own, light
// up. A picture whose type has no such colour only darkens.

uniform float night : hint_range(0.0, 1.0) = 0.0;
uniform bool has_windows = false;
uniform vec3 windows = vec3(0.255, 0.345, 0.478);
uniform vec3 lit = vec3(1.0, 0.80, 0.42);
uniform vec3 dark = vec3(0.34, 0.42, 0.66);

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	bool window = has_windows && distance(c.rgb, windows) < 0.02;
	COLOR = vec4(mix(c.rgb, window ? lit : c.rgb * dark, night), c.a);
}
