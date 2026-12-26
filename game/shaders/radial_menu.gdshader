shader_type canvas_item;
// The ring of a radial menu (RadialMenu), one slice per option, drawn in whole
// game pixels like the rest of the art. The middle is left open.

uniform vec2 px = vec2(200.0);      // the control's size in game pixels
uniform float hub = 35.0;           // the open middle's radius
uniform float rim = 96.0;           // the ring's outer radius
uniform int n = 8;                  // how many options
uniform int on = -1;                // the picked one, or -1
uniform int lit = -1;               // the one that glows ("press this"), or -1
uniform float pulse = 1.0;          // the glow, 0 to 1
uniform vec4 ink : source_color = vec4(0.059, 0.086, 0.133, 1.0);
uniform vec4 fill : source_color = vec4(0.133, 0.220, 0.298, 1.0);
uniform vec4 fill_on : source_color = vec4(0.231, 0.373, 0.494, 1.0);
uniform vec4 edge : source_color = vec4(1.0, 0.965, 0.863, 1.0);
uniform vec4 gold : source_color = vec4(1.0, 0.820, 0.400, 1.0);

void fragment() {
	vec2 p = floor(UV * px) + 0.5 - floor(px / 2.0);
	float r = length(p);
	float slice = TAU / float(n);
	float a = atan(p.x, -p.y);                     // 0 is up, clockwise
	float k = floor(a / slice + 0.5);
	int at = int(mod(k, float(n)));
	bool picked = at == on;
	float side = r * sin(slice / 2.0 - abs(a - k * slice));  // to the nearer side
	float d = min(side - 0.5, min(r - hub, rim + (picked ? 3.0 : 0.0) - r));
	float line = picked ? 2.0 : 1.0;
	vec4 c = d < 1.0 ? ink : (d < 1.0 + line ? (picked ? gold : edge) : (picked ? fill_on : fill));
	if (at == lit) {
		c = d < 1.0 ? ink : mix(c, gold, (d < 3.0 ? 1.0 : 0.2) * pulse);
	}
	float out_by = rim + (picked ? 3.0 : 0.0) + 1.0 - r;
	COLOR = vec4(c.rgb, (r >= hub && out_by > 0.0) ? 1.0 : 0.0);
}
