shader_type canvas_item;
#include "common.gdshaderinc"
// The mass of stone above a tunnel. UV is (metres along, metres above the ceiling).
uniform vec4 stone : source_color = vec4(0.42, 0.26, 0.24, 1.0);
// 1 for the wall behind her, 0 for the mass above.
uniform float inside = 0.0;
uniform float from = 0.0;
uniform vec4 lit : source_color = vec4(0.80, 0.56, 0.38, 1.0);

void vertex() {
	float px = pixel_size(MODEL_MATRIX, CANVAS_MATRIX);
	if (COLOR.a < 0.5) {
		VERTEX.y += (UV.y < 1.0 ? 1.0 : -1.0) * EDGE_PIXELS * px;
	}
}

void fragment() {
	float row = floor(UV.y / 0.62);
	vec2 b = vec2(UV.x / 1.5 + 0.5 * mod(row, 2.0), UV.y / 0.62);
	vec2 f = abs(fract(b) - 0.5);
	float aa = max(fwidth(b.y), 0.001);
	float joint = max(smoothstep(0.46 - aa, 0.5, f.y), smoothstep(0.478, 0.5, f.x));
	float tone = fract(sin(dot(floor(b), vec2(12.99, 78.23))) * 437.5);
	vec3 c = mix(stone.rgb * (0.86 + 0.22 * tone), stone.rgb * 0.62, joint * 0.6);
	float edge = max(smoothstep(0.55, 0.35, UV.y), smoothstep(1.35, 1.2, UV.x - from));
	c = mix(c, lit.rgb * (0.9 + 0.1 * tone), 0.8 * edge * (1.0 - inside));
	c = mix(c, stone.rgb * 0.45, smoothstep(2.0, 11.0, UV.y) * (1.0 - inside) * (1.0 - edge));
	c = mix(c, stone.rgb * 0.40, inside * smoothstep(3.6, 0.0, UV.y));
	COLOR = vec4(c * g_light.rgb, COLOR.a);
}
