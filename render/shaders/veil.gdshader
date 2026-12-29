shader_type canvas_item;
global uniform float g_time;
// Drifting dust over the whole picture. Strong behind the action, light in front.
uniform vec4 color : source_color = vec4(0.85, 0.65, 0.42, 1.0);
uniform float strength = 0.0;
uniform float aspect = 2.2;
uniform float scroll = 0.0;
// Sunbeams that fan out from the sun through the dust.
uniform vec4 beam_color : source_color = vec4(1.0, 0.9, 0.7, 1.0);
uniform float beams = 0.0;
uniform vec2 sun_at = vec2(0.7, 0.3);
// 1 for the sheet that is a fan around the sun: UV is the way from the sun, so
// every beam runs along the lines of the mesh and stays clean.
uniform float fan = 0.0;

float soft(vec2 p) {
	return sin(p.x + sin(p.y * 1.7 + p.x * 0.3) * 1.3) * sin(p.y * 1.3 + sin(p.x * 0.7) * 1.1);
}

// Dust and beams are soft, so the corners of a mesh are enough to work them out.
varying vec4 v_color;

void vertex() {
	vec2 sun = vec2(sun_at.x * aspect, sun_at.y);
	vec2 p = mix(vec2(UV.x * aspect, UV.y), sun + UV, fan);
	VERTEX = vec2(p.x / aspect, p.y);
	vec2 q = vec2(p.x * 1.6 + scroll + g_time * 1.6, p.y * 5.0 - p.x * 1.1);
	float f = 0.5 + 0.3 * soft(q) + 0.2 * soft(q * vec2(2.3, 2.1) + vec2(g_time * 1.3, 3.0));
	float a = strength * mix(0.72, 1.0, f);
	vec3 c = color.rgb;
	if (beams > 0.004) {
		vec2 d = p - sun;
		float turn = atan(d.y, d.x);
		float ray = 0.5 + 0.26 * sin(turn * 9.0 + 1.7 * sin(turn * 3.0) + g_time * 0.13) + 0.24 * sin(turn * 23.0 + 2.0 * sin(turn * 5.0) - g_time * 0.21);
		float b = beams * smoothstep(0.25, 1.0, ray) * exp(-length(d) * 1.1) * smoothstep(0.03, 0.22, length(d));
		c = mix(c, beam_color.rgb, b / max(a + b, 0.001));
		a = a + b * (1.0 - a);
	}
	v_color = vec4(c, a);
}

void fragment() {
	float n = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	COLOR = vec4(v_color.rgb, clamp(v_color.a + (n - 0.5) / 128.0, 0.0, 1.0));
}
