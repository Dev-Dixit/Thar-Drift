shader_type canvas_item;
global uniform float g_time;
// A towering wall of sand that fills the left of the picture up to its edge.
uniform vec4 color : source_color = vec4(0.72, 0.45, 0.26, 1.0);
uniform vec4 light : source_color = vec4(0.95, 0.72, 0.45, 1.0);
uniform vec4 dark : source_color = vec4(0.30, 0.17, 0.16, 1.0);
// Where the front stands and how wide the picture is, both in metres.
uniform float edge = 0.0;
uniform float wide = 40.0;
uniform float aspect = 2.2;
uniform float shift = 0.0;

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	float tall = wide / aspect;
	// Metres, measured from the front so the billows travel with the wall.
	vec2 m = vec2(UV.x * wide - edge, UV.y * tall);
	float up = 1.0 - UV.y;
	vec2 roll = vec2(m.x * 0.30 - g_time * 0.9, m.y * 0.30 + g_time * 1.3 + 0.12 * m.x);
	float big = noise(roll * 0.55 + 3.0);
	float mid = noise(roll * 1.4 + vec2(big * 2.0, 0.0));
	float fine = noise(roll * 3.6 + vec2(mid * 2.0, g_time * 0.8));
	// Round heads of dust: the front bulges, and leans over her high up.
	float bulge = 3.6 * (big - 0.45) + 1.6 * (mid - 0.5) + 0.6 * (fine - 0.5) + 5.5 * up * up * up;
	float d = bulge - m.x;
	float body = smoothstep(-0.25, 0.85, d);
	float veil = 0.42 * smoothstep(-9.0, 1.0, d) * (0.55 + 0.45 * mid);
	float rim = exp(-max(d, 0.0) * 0.55);
	float shade = clamp(0.25 + 0.55 * mid + 0.35 * fine - 0.05 * d, 0.0, 1.0);
	vec3 c = mix(dark.rgb, color.rgb, shade);
	c = mix(c, light.rgb, clamp(rim * (0.35 + 0.75 * mid), 0.0, 1.0));
	c *= mix(0.80, 1.08, up);
	float n = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	COLOR = vec4(c + (n - 0.5) / 100.0, clamp(max(body, veil), 0.0, 1.0));
}
