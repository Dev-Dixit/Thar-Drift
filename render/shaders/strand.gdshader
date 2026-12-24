shader_type canvas_item;
#include "common.gdshaderinc"
// Kite string, tail and ribbons along a simulated chain of points.
// VERTEX.x runs along the strand, VERTEX.y is -1 to 1 across it.
// UV.x is the ribbon number plus 1 (0 is the strand itself).
uniform vec2 points[16];
uniform float width = 0.03;
uniform float tip_width = 0.03;
uniform vec2 flow = vec2(-1.0, 0.0);
uniform float grow[8];

vec2 along(float t) {
	float f = clamp(t, 0.0, 0.9999) * 15.0;
	int i = int(f);
	float u = f - float(i);
	vec2 p1 = points[i];
	vec2 p2 = points[min(i + 1, 15)];
	vec2 p0 = i > 0 ? points[i - 1] : p1 * 2.0 - p2;
	vec2 p3 = i < 14 ? points[i + 2] : p2 * 2.0 - p1;
	return 0.5 * (2.0 * p1 + (p2 - p0) * u + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * u * u + (3.0 * p1 - p0 - 3.0 * p2 + p3) * u * u * u);
}

vec2 ribbon(int id, float t) {
	vec2 root = along(0.24 + float(id) * 0.105);
	float size = grow[id] * (1.75 - 0.10 * float(id));
	vec2 side = vec2(-flow.y, flow.x);
	float k = float(id);
	float wave = sin(t * 5.2 - g_time * 11.0 + k * 1.9) * 0.20 + sin(t * 9.0 - g_time * 17.0 + k) * 0.05;
	float spread = (mod(k, 2.0) - 0.5) * 0.5 + 0.12 * sin(k * 2.4);
	return root + (flow * t + side * (wave * t + spread * t)) * size;
}

void vertex() {
	float t = VERTEX.x;
	float px = pixel_size(MODEL_MATRIX, CANVAS_MATRIX);
	vec2 a;
	vec2 b;
	float half_width;
	if (UV.x < 0.5) {
		a = along(t - 0.004);
		b = along(t + 0.004);
		half_width = mix(width, tip_width, t) * 0.5;
	} else {
		int id = int(UV.x - 0.5);
		a = ribbon(id, t - 0.01);
		b = ribbon(id, t + 0.01);
		half_width = 0.115 * min(grow[id], 1.0) * (1.0 - 0.55 * t * t)
			* smoothstep(-0.03, 0.14, t) * smoothstep(1.02, 0.86, t);
	}
	vec2 dir = b - a;
	dir = length(dir) > 0.00001 ? normalize(dir) : vec2(1.0, 0.0);
	half_width = max(half_width, UV.x < 0.5 ? px * 0.35 : 0.0);
	VERTEX = (a + b) * 0.5 + vec2(-dir.y, dir.x) * (VERTEX.y * half_width + UV.y * EDGE_PIXELS * px * step(0.0001, half_width));
}

void fragment() {
	COLOR = vec4(mix(COLOR.rgb * g_rider.rgb, vec3(0.93, 0.93, 1.0), g_rider.a * 0.6), COLOR.a);
}
