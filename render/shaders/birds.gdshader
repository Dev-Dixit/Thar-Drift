shader_type canvas_item;
#include "common.gdshaderinc"
// A small flock. COLOR.r is the bird, COLOR.g how far out on the
// wing, which is drawn raised.
uniform float flying = 0.0;
uniform float spread = 0.0;
uniform float haze = 0.25;
uniform vec4 tint : source_color = vec4(0.2, 0.15, 0.2, 1.0);

void vertex() {
	float px = pixel_size(MODEL_MATRIX, CANVAS_MATRIX);
	float id = COLOR.r * 10.0;
	float beat = sin(g_time * (17.0 + id) + id * 2.1);
	VERTEX.y += COLOR.g * mix(0.54, 0.42 - 0.44 * beat, flying);
	VERTEX.x -= COLOR.g * 0.16 * (1.0 - flying);
	VERTEX += vec2(spread * (0.5 + id * 0.12), -spread * (0.75 + 0.35 * sin(id * 1.7))) + edge_dir(UV) * EDGE_PIXELS * px;
}

void fragment() {
	COLOR = vec4(mix(tint.rgb, g_haze.rgb, haze), COLOR.a);
}
