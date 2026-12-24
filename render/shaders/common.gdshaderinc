// Shared by every shader that draws a Shape mesh.
global uniform vec4 g_light;
global uniform vec4 g_haze;
global uniform vec4 g_rider;
global uniform float g_lamp;
global uniform float g_wind;
global uniform float g_time;

const float EDGE_PIXELS = 1.5;

// Splits UV into its outward direction and the two packed whole numbers.
vec2 edge_dir(vec2 uv) {
	return uv - 4.0 * floor((uv + 2.0) * 0.25);
}

vec2 edge_tags(vec2 uv) {
	return floor((uv + 2.0) * 0.25);
}

// Size of one screen pixel in the units of this mesh.
float pixel_size(mat4 model, mat4 canvas) {
	return 1.0 / max(length((canvas * model * vec4(1.0, 0.0, 0.0, 0.0)).xy), 0.0001);
}
