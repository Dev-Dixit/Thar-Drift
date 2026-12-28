// Shared by every shader that draws a Shape mesh.
global uniform vec4 g_light;
global uniform vec4 g_haze;
global uniform vec4 g_rider;
global uniform float g_lamp;
global uniform float g_wind;
global uniform float g_time;
// xy points to the sun or moon, z is the rim light, w sun against shade.
global uniform vec4 g_sun;
// The colour of that light, and how much warm light the sand throws back (a).
global uniform vec4 g_rim;

// Where she rushes by on the screen (xy), pixels per metre (z), how hard (w).
global uniform vec4 g_pass;

const float EDGE_PIXELS = 1.5;

// Splits UV into its outward direction and the two packed whole numbers.
vec2 edge_dir(vec2 uv) {
	return uv - 4.0 * floor((uv + 2.0) * 0.25);
}

vec2 edge_tags(vec2 uv) {
	return floor((uv + 2.0) * 0.25);
}

// The air she pulls along: bends what she passes forwards, then it swings back.
float slipstream(vec2 at) {
	vec2 d = (at - g_pass.xy) / g_pass.z;
	float behind = exp(-max(-d.x, 0.0) * 0.28) * smoothstep(1.6, 0.0, d.x);
	return g_pass.w * behind * exp(-d.y * d.y * 0.10) * cos(max(-d.x, 0.0) * 0.9);
}

// Size of one screen pixel in the units of this mesh.
float pixel_size(mat4 model, mat4 canvas) {
	return 1.0 / max(length((canvas * model * vec4(1.0, 0.0, 0.0, 0.0)).xy), 0.0001);
}

// The outward direction at this corner, longer than 1 at sharp corners. Inside
// a shape it fades from one edge to the other, which makes it look round.
vec2 round_normal(vec2 uv, mat4 model, float turn) {
	vec2 d = edge_dir(uv);
	d = dot(d, d) > 0.36 ? d : d * -2.857;
	float s = sin(turn);
	float c = cos(turn);
	d = vec2(d.x * c - d.y * s, d.x * s + d.y * c);
	vec2 w = (model * vec4(d, 0.0, 0.0)).xy;
	return w / max(length(model[1].xy), 0.0001);
}

// Sun side, shade side, light from the sky above and from the sand below.
vec3 sunlit(vec3 c, vec2 n, float much) {
	float side = clamp(dot(n, g_sun.xy), -1.0, 1.0);
	float w = g_sun.w * much;
	vec3 shade = mix(vec3(1.0), vec3(0.66, 0.68, 0.84), max(-side, 0.0) * w);
	c *= shade * (1.0 + 0.15 * w * max(side, 0.0));
	c += c * vec3(0.42, 0.22, 0.08) * clamp(n.y, 0.0, 1.0) * g_rim.a * much;
	float rim = smoothstep(0.62, 1.0, side) * g_sun.z * much;
	return mix(c, g_rim.rgb, rim * 0.62);
}
