shader_type canvas_item;
#include "common.gdshaderinc"
// The dune she rides on. UV is (slope, depth below the surface).
uniform vec4 color : source_color = vec4(1.0);
uniform vec4 light_color : source_color = vec4(1.0);
uniform vec4 deep_color : source_color = vec4(0.4);
// Pieces of track left by the board: start x and end x in metres.
uniform vec4 tracks[6];
uniform float unit = 40.0;
uniform float origin_x = 0.0;
varying float v_x;
varying float v_edge;

void vertex() {
	float px = pixel_size(MODEL_MATRIX, CANVAS_MATRIX);
	if (COLOR.a < 0.5) {
		VERTEX.y -= EDGE_PIXELS * px * sqrt(1.0 + UV.x * UV.x);
	}
	v_edge = COLOR.a;
	v_x = ((MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).x - origin_x) / unit;
}

void fragment() {
	float d = max(UV.y, 0.0);
	float x = v_x;
	// Broad, calm shapes: sunlit skin, then a lee side fold, then deep sand.
	vec3 c = mix(color.rgb, light_color.rgb, 0.55 * exp(-d * 2.6));
	c = mix(c, light_color.rgb, 0.16 * smoothstep(0.28, -0.12, UV.x) * exp(-d * 0.35));
	float fold = 1.5 + 0.7 * sin(x * 0.043) + 0.45 * sin(x * 0.109 + 1.3) + UV.x * 1.4;
	float aa = max(fwidth(d - fold), 0.001);
	c = mix(c, deep_color.rgb, 0.26 * smoothstep(-aa, aa, d - fold) * exp(-(d - fold) * 0.12));
	float fold2 = 4.6 + 1.3 * sin(x * 0.031 + 2.0) + 0.6 * sin(x * 0.083);
	c = mix(c, deep_color.rgb, 0.24 * smoothstep(-aa, aa, d - fold2));
	c = mix(c, deep_color.rgb, smoothstep(1.0, 17.0, d) * 0.8);
	float track = 0.0;
	for (int i = 0; i < 6; i++) {
		track = max(track, smoothstep(tracks[i].x, tracks[i].x + 0.4, x) * (1.0 - smoothstep(tracks[i].y - 0.1, tracks[i].y, x)));
	}
	c = mix(c, deep_color.rgb, track * 0.42 * (1.0 - smoothstep(0.05, 0.13, d)));
	float n = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	COLOR = vec4(c + (n - 0.5) / 160.0, v_edge);
}
