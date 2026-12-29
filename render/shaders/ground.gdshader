shader_type canvas_item;
#include "common.gdshaderinc"
// The dune she rides on. UV is (slope, depth below the surface).
uniform vec4 color : source_color = vec4(1.0);
uniform vec4 light_color : source_color = vec4(1.0);
uniform vec4 deep_color : source_color = vec4(0.4);
// Pieces of track left by the board: start x and end x in metres.
uniform vec4 tracks[6];
// Dents of the last landings: x in metres, depth, width.
uniform vec4 dents[3];
uniform float unit = 40.0;
// Where x = 0 is on the screen, and which way x runs in a leaning picture.
uniform vec2 origin = vec2(0.0);
uniform vec2 along = vec2(1.0, 0.0);
varying float v_x;
varying float v_edge;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void vertex() {
	float px = pixel_size(MODEL_MATRIX, CANVAS_MATRIX);
	if (COLOR.a < 0.5) {
		VERTEX.y -= EDGE_PIXELS * px * sqrt(1.0 + UV.x * UV.x);
	}
	v_edge = COLOR.a;
	v_x = dot((MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy - origin, along) / unit;
}

void fragment() {
	float down = max(fwidth(UV.y), 0.0001);
	float x = v_x;
	// Only the skin of the dune has tracks, ripples and glitter. Deep sand, most
	// of the picture, skips all of that.
	float cut = 0.0;
	if (UV.y < 0.8) {
		float track = 0.0;
		for (int i = 0; i < 6; i++) {
			track = max(track, smoothstep(tracks[i].x, tracks[i].x + 0.4, x) * (1.0 - smoothstep(tracks[i].y - 0.5, tracks[i].y, x)));
		}
		// The board really takes sand away: a groove, and a bowl where she landed.
		cut = track * (0.065 + 0.012 * sin(x * 7.0) + 0.010 * sin(x * 17.0));
		for (int i = 0; i < 3; i++) {
			float r = (x - dents[i].x) / max(dents[i].z, 0.1);
			cut = max(cut, dents[i].y * exp(-r * r));
		}
	}
	float open = cut > 0.004 ? smoothstep(-0.5, 0.5, (UV.y - cut) / down) : 1.0;
	float d = max(UV.y - cut, 0.0);
	// Broad, calm shapes: sunlit skin, then a lee side fold, then deep sand.
	vec3 c = mix(color.rgb, light_color.rgb, 0.55 * exp(-d * 2.6));
	// Faces that look towards the sun are brighter, the others fall into shade.
	float face = clamp((UV.x * g_sun.x - g_sun.y) / sqrt(1.0 + UV.x * UV.x), 0.0, 1.0);
	c = mix(c, light_color.rgb, 0.34 * face * exp(-d * 0.5));
	c *= 1.0 - 0.16 * g_sun.w * (1.0 - face) * exp(-d * 0.8);
	float fold = 1.5 + 0.7 * sin(x * 0.043) + 0.45 * sin(x * 0.109 + 1.3) + UV.x * 1.4;
	float aa = max(fwidth(d - fold), 0.001);
	c = mix(c, deep_color.rgb, 0.26 * smoothstep(-aa, aa, d - fold) * exp(-(d - fold) * 0.12));
	float fold2 = 4.6 + 1.3 * sin(x * 0.031 + 2.0) + 0.6 * sin(x * 0.083);
	c = mix(c, deep_color.rgb, 0.24 * smoothstep(-aa, aa, d - fold2));
	c = mix(c, deep_color.rgb, smoothstep(1.0, 17.0, d) * 0.8);
	if (d < 4.0) {
		// Ripples the wind has drawn into the skin of the dune, creeping along.
		float skin = exp(-d * 2.1) * smoothstep(0.02, 0.10, d);
		float wave = sin((x - g_time * 0.05) * 11.0 + d * 15.0 + 1.6 * sin(x * 0.9) + 0.8 * sin(x * 2.3 + d * 4.0));
		float patchy = smoothstep(-0.25, 0.7, sin(x * 0.17 + 1.0) + 0.5 * sin(x * 0.061));
		c *= 1.0 + 0.085 * wave * skin * patchy * (0.4 + 0.6 * g_sun.w);
		c = mix(c, deep_color.rgb, clamp(cut * 9.0, 0.0, 0.5) * (1.0 - smoothstep(0.03, 0.10, d)));
		// A bright line where the light grazes the edge, and grains that glitter.
		c = mix(c, g_rim.rgb, exp(-d * 13.0) * (0.25 + 0.75 * face) * g_sun.z * 0.62);
		vec2 cell = vec2(x * 5.0, d * 9.0);
		float grain = hash(floor(cell));
		float spark = step(0.965, grain) * smoothstep(0.36, 0.05, distance(fract(cell), vec2(0.5)));
		spark *= pow(0.5 + 0.5 * sin(grain * 900.0 + g_time * 2.4 + x * 1.1), 9.0) * exp(-d * 1.1) * face;
		c = mix(c, g_rim.rgb, spark * g_sun.w * 0.9);
	}
	float n = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	COLOR = vec4(c + (n - 0.5) / 160.0, v_edge * open);
}
