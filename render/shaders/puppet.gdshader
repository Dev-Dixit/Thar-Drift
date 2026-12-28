shader_type canvas_item;
#include "common.gdshaderinc"
// Jointed figures. Every vertex belongs to one bone: xy place, z angle, w size.
uniform vec4 bones[36];
uniform float use_lift = 1.0;
uniform float fade = 1.0;
uniform float cover = 0.0;
// Lamp light falling on this figure.
uniform float warm = 0.0;
varying vec2 v_normal;

void vertex() {
	int id = int(edge_tags(UV).x + 0.5);
	float px = pixel_size(MODEL_MATRIX, CANVAS_MATRIX);
	vec4 b = bones[id];
	vec2 p = VERTEX * b.w + edge_dir(UV) * EDGE_PIXELS * px * step(0.01, b.w);
	float s = sin(b.z);
	float c = cos(b.z);
	v_normal = round_normal(UV, MODEL_MATRIX, b.z);
	VERTEX = vec2(p.x * c - p.y * s, p.x * s + p.y * c) + b.xy;
}

void fragment() {
	vec3 c = COLOR.rgb;
	float grey = dot(c, vec3(0.35, 0.5, 0.15));
	c = mix(c, vec3(0.88, 0.66, 0.42) * (0.55 + 0.62 * grey), cover);
	vec3 rider = mix(c * g_rider.rgb, vec3(0.93, 0.93, 1.0), g_rider.a);
	vec3 lit = sunlit(mix(c * g_light.rgb, rider, use_lift), v_normal, 0.72);
	lit += (lit * 0.5 + 0.08) * vec3(1.0, 0.62, 0.26) * warm;
	COLOR = vec4(lit, COLOR.a * fade);
}
