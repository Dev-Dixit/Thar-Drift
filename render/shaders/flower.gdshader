shader_type canvas_item;
#include "common.gdshaderinc"
// Marigolds: gently bobbing, always a little brighter than the light.
void vertex() {
	float px = pixel_size(MODEL_MATRIX, CANVAS_MATRIX);
	float k = INSTANCE_CUSTOM.x;
	float a = 0.35 * sin(g_time * 1.6 + k);
	vec2 p = VERTEX + edge_dir(UV) * EDGE_PIXELS * px;
	VERTEX = vec2(p.x * cos(a) - p.y * sin(a), p.x * sin(a) + p.y * cos(a));
	VERTEX.y += 0.09 * sin(g_time * 2.4 + k);
}

void fragment() {
	COLOR = vec4(mix(COLOR.rgb * g_light.rgb, COLOR.rgb, 0.72), COLOR.a);
}
