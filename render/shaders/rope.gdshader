shader_type canvas_item;
#include "common.gdshaderinc"
// Bunting rope: sags where she rides, flags flutter. Tag 3 marks the poles.
uniform float span = 18.0;
uniform float load_x = 0.0;
uniform float load_amount = 0.0;
varying float v_tag;

void vertex() {
	vec2 tags = edge_tags(UV);
	v_tag = tags.x;
	float px = pixel_size(MODEL_MATRIX, CANVAS_MATRIX);
	if (tags.x < 2.5) {
		float f = VERTEX.x / span;
		float lf = load_x / span;
		if (floor(f) == floor(lf)) {
			float t = fract(f);
			float lt = clamp(fract(lf), 0.001, 0.999);
			float shape = t < lt ? t / lt : (1.0 - t) / (1.0 - lt);
			VERTEX.y += load_amount * 4.0 * lt * (1.0 - lt) * shape;
			VERTEX.y += load_amount * 0.05 * sin(g_time * 26.0 + VERTEX.x) * shape * (1.0 - shape);
		}
		float gust = sin(g_time * 3.7 + VERTEX.x * 1.3) + 0.5 * sin(g_time * 7.9 + VERTEX.x * 2.9);
		VERTEX.x += tags.y * 0.045 * (gust - 0.6) * (0.4 + g_wind);
		VERTEX.x += tags.y * 0.16 * slipstream((MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy);
		VERTEX.y -= tags.y * 0.012 * abs(gust) * (0.4 + g_wind);
	}
	VERTEX += edge_dir(UV) * EDGE_PIXELS * px;
}

void fragment() {
	COLOR = vec4(COLOR.rgb * g_light.rgb, COLOR.a);
}
