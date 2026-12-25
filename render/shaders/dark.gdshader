shader_type canvas_item;
// Darkness inside a tunnel, with a warm light around her and day at the exit.
uniform float strength = 0.0;
uniform float aspect = 2.2;
uniform vec2 her = vec2(0.3, 0.5);
uniform vec2 way_out = vec2(2.0, 0.5);
uniform float day = 0.0;
uniform vec4 daylight : source_color = vec4(1.0, 0.9, 0.7, 1.0);

void fragment() {
	vec2 p = vec2(UV.x * aspect, UV.y);
	float near = length(p - vec2(her.x * aspect, her.y));
	float far = length((p - vec2(way_out.x * aspect, way_out.y)) * vec2(0.7, 1.0));
	float glow = day * exp(-far * far * 5.0);
	float a = strength * mix(0.22, 0.86, smoothstep(0.10, 0.62, near));
	a *= 1.0 - 0.9 * exp(-far * far * 7.0);
	vec3 c = mix(vec3(0.055, 0.035, 0.085), daylight.rgb, clamp(glow, 0.0, 1.0));
	float n = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	COLOR = vec4(c, clamp(max(a, glow * 0.85) + (n - 0.5) / 128.0, 0.0, 1.0));
}
