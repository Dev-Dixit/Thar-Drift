shader_type canvas_item;
#include "common.gdshaderinc"
// Props: tinted by the light of the day, softened by distance haze.
uniform float haze = 0.0;
uniform vec4 tint = vec4(1.0);
uniform float flat_tint = 0.0;
// How much of the sun it shows: far away and in the menus less.
uniform float sun = 1.0;
// Walls behind her step back into the haze, most of all right behind her and
// her kite, so both stand out.
uniform float quiet = 0.0;
// Both on the screen, and how many metres one point of it is.
uniform float metre = 1.0;
uniform vec2 her = vec2(0.0);
uniform vec2 kite = vec2(0.0);
varying vec2 v_world;
varying float v_tag;
varying vec2 v_normal;

void vertex() {
	vec2 tags = edge_tags(UV);
	v_tag = tags.x;
	v_normal = round_normal(UV, MODEL_MATRIX, 0.0);
	float px = pixel_size(MODEL_MATRIX, CANVAS_MATRIX);
	vec2 world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	float gust = sin(g_time * 2.1 + world.x * 0.35) + 0.5 * sin(g_time * 5.3 + world.x * 1.7 + world.y);
	v_world = world;
	VERTEX.x += tags.y * 0.03 * (gust + 1.2) * (0.25 + g_wind);
	VERTEX.y += tags.y * 0.012 * gust * (0.25 + g_wind);
	VERTEX.x += tags.y * 0.13 * (tags.y > 0.5 ? slipstream(world) : 0.0) * sign(MODEL_MATRIX[0].x);
	VERTEX += edge_dir(UV) * EDGE_PIXELS * px;
}

void fragment() {
	vec4 c = COLOR;
	vec3 lit = mix(c.rgb * g_light.rgb, c.rgb * tint.rgb, flat_tint);
	lit = sunlit(lit, v_normal, sun);
	lit = mix(lit, g_haze.rgb, haze);
	if (v_tag > 2.5) {
		// The light edge of a danger keeps its light in the dark.
		lit = mix(lit, c.rgb * vec3(0.82, 0.90, 1.0), 0.75);
	} else if (v_tag > 1.5) {
		lit = c.rgb;
		c.a *= g_lamp;
	} else if (v_tag > 0.5) {
		lit = mix(lit, c.rgb, g_lamp);
	}
	if (quiet > 0.0) {
		vec2 a = (v_world - her) * metre * vec2(0.34, 0.36);
		vec2 b = (v_world - kite) * metre * vec2(0.46, 0.50);
		float near = max(exp(-dot(a, a)), exp(-dot(b, b)));
		// Its own pale wash, so the town stays blue. Close to her it glows a little.
		vec3 wash = mix(vec3(0.60, 0.74, 0.92) * g_light.rgb, g_haze.rgb, 0.18) * (0.94 + 0.16 * near);
		lit = mix(lit, wash, quiet * (0.40 + 0.60 * near));
	}
	COLOR = vec4(lit, c.a);
}
