shader_type canvas_item;
#include "common.gdshaderinc"
// Shallow running water in a stone channel. UV is (metres along, 0 to 1 deep).
uniform vec4 deep : source_color = vec4(0.12, 0.40, 0.45, 1.0);
uniform vec4 shine : source_color = vec4(0.75, 0.92, 0.88, 1.0);

void vertex() {
	float px = pixel_size(MODEL_MATRIX, CANVAS_MATRIX);
	if (UV.y < -0.5) {
		VERTEX.y -= EDGE_PIXELS * px;
	} else if (UV.y < 0.01) {
		VERTEX.y += 0.03 * sin(UV.x * 1.9 - g_time * 6.0);
	}
}

void fragment() {
	float d = clamp(UV.y, 0.0, 1.0);
	float flow = sin(UV.x * 0.9 - g_time * 5.0 + sin(UV.x * 0.37 - g_time * 1.4) * 1.6);
	float line = smoothstep(0.72, 0.98, flow) * smoothstep(0.75, 0.15, abs(d - 0.35 - 0.12 * sin(UV.x * 0.5)) * 4.0);
	vec3 c = mix(mix(shine.rgb, deep.rgb, 0.35), deep.rgb, smoothstep(0.0, 0.28, d));
	c = mix(c, shine.rgb, line * 0.55);
	COLOR = vec4(mix(c * g_light.rgb, g_haze.rgb, 0.12), COLOR.a);
}
