shader_type canvas_item;
#include "common.gdshaderinc"
// One parallax layer of dunes. The outline is worked out here for each column,
// render/dune_layer.gd holds the same formula for placing things on it.
uniform float start = 0.0;
uniform float spacing = 0.4;
uniform float size = 1.0;
uniform float wave = 20.0;
uniform float phase = 0.0;
uniform float depth = 20.0;
// The dune she rides on hides everything below this height.
uniform float hidden = 1.0e6;
// The next layer: its size, wave and phase, and the way from here to there.
// This strip ends just below that crest, the rest would be painted for nobody.
uniform vec3 next = vec3(0.0);
uniform vec4 to_next = vec4(1.0, 0.0, 0.0, 1.0);
uniform vec2 next_at = vec2(0.0);
uniform vec4 color : source_color = vec4(1.0);
uniform vec4 shade_color : source_color = vec4(0.5);
uniform vec4 mist : source_color = vec4(1.0);
varying float v_turn;
varying float v_low;
varying float v_edge;
varying float v_slope;
// Hot air over the sand at midday.
global uniform float g_heat;

const float CREST = 0.66;

float hill(float t) {
	float p = fract(t);
	float q = p < CREST ? p / CREST : (1.0 - p) / (1.0 - CREST);
	return q * q * (1.7 - 0.7 * q);
}

// dune is size, wave and phase of a layer.
float turn_at(float x, vec3 dune) {
	return x / dune.y + 0.22 * sin(x / dune.y * 1.7 + dune.z) + dune.z;
}

float height(float x, vec3 dune) {
	float big = hill(turn_at(x, dune)) * (0.72 + 0.28 * sin(x / dune.y * 0.9 + dune.z * 2.3));
	float low = 0.30 * sin(x / dune.y * 1.15 + dune.z * 5.0) + 0.16 * sin(x / dune.y * 2.7 + dune.z);
	return dune.x * (big * 0.8 + low);
}

void vertex() {
	float px = pixel_size(MODEL_MATRIX, CANVAS_MATRIX);
	float x = start + VERTEX.x * spacing;
	vec3 dune = vec3(size, wave, phase);
	float h = height(x, dune);
	float slope = (height(x + 0.05, dune) - h) / 0.05;
	v_turn = turn_at(x, dune);
	v_slope = slope;
	h += g_heat * px * 1.5 * sin(x * 5.0 + g_time * 6.0) * sin(x * 1.3 - g_time * 2.2);
	float deep = min(depth, hidden + h);
	if (next.x > 0.0) {
		vec2 crest = to_next.xy * x - to_next.zw * h + next_at;
		deep = min(deep, (-height(crest.x, next) - crest.y) / to_next.w + 0.5);
	}
	v_low = max(VERTEX.y, 0.0) * max(deep, 0.0);
	v_edge = VERTEX.y < -0.5 ? 0.0 : 1.0;
	float y = -h + v_low;
	if (VERTEX.y < -0.5) {
		y -= EDGE_PIXELS * px * sqrt(1.0 + slope * slope);
	}
	VERTEX = vec2(x, y);
}

void fragment() {
	// A soft ridge line runs down from each crest and parts light from shade.
	float t = v_turn - v_low / wave * 0.55 + 0.012 * sin(v_low * 6.0 / size);
	float p = fract(t);
	float aa = max(fwidth(t), 0.0001);
	float lee = smoothstep(CREST - aa, CREST + aa, p) * (1.0 - smoothstep(CREST, 1.0, p));
	float down = clamp(v_low / (size * 1.5), 0.0, 1.0);
	vec3 c = mix(color.rgb, shade_color.rgb, lee * 0.75 * (1.0 - down * 0.7));
	c = mix(c, mist.rgb, smoothstep(0.1, 1.5, v_low / size) * mist.a);
	// The low sun, or the moon, draws a thin bright line along the crest.
	float face = clamp(0.55 - v_slope * g_sun.x * 1.6, 0.0, 1.0);
	c = mix(c, g_rim.rgb, (0.55 * exp(-v_low * 9.0) + 0.13 * exp(-v_low * 1.6)) * face * g_sun.z);
	float n = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	COLOR = vec4(c + (n - 0.5) / 160.0, v_edge);
}
