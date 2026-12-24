shader_type canvas_item;
global uniform float g_time;
// Drifting dust over the whole picture. Strong behind the action, light in front.
uniform vec4 color : source_color = vec4(0.85, 0.65, 0.42, 1.0);
uniform float strength = 0.0;
uniform float aspect = 2.2;
uniform float scroll = 0.0;

float soft(vec2 p) {
	return sin(p.x + sin(p.y * 1.7 + p.x * 0.3) * 1.3) * sin(p.y * 1.3 + sin(p.x * 0.7) * 1.1);
}

void fragment() {
	vec2 p = vec2(UV.x * aspect, UV.y);
	vec2 q = vec2(p.x * 1.6 + scroll + g_time * 1.6, p.y * 5.0 - p.x * 1.1);
	float f = 0.5 + 0.3 * soft(q) + 0.2 * soft(q * vec2(2.3, 2.1) + vec2(g_time * 1.3, 3.0));
	float a = strength * mix(0.72, 1.0, f);
	float n = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	COLOR = vec4(color.rgb, clamp(a + (n - 0.5) / 128.0, 0.0, 1.0));
}
