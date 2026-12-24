shader_type canvas_item;
// Rain and blowing sand, moved entirely here. COLOR holds random numbers.
global uniform float g_time;
uniform vec2 area = vec2(1600.0, 720.0);
uniform vec2 velocity = vec2(-900.0, 200.0);
uniform vec2 shift = vec2(0.0);
uniform vec2 streak = vec2(60.0, 1.5);
uniform vec4 color : source_color = vec4(1.0);
uniform float amount = 0.0;
varying float v_alpha;
varying vec2 v_uv;

void vertex() {
	vec4 r = COLOR;
	float layer = mix(0.55, 1.25, r.z);
	vec2 room = area + vec2(240.0);
	vec2 p = r.xy * room + (velocity * g_time - shift) * layer;
	p.y += 14.0 * sin(g_time * 1.7 + r.x * 40.0);
	p = mod(p, room) - vec2(120.0);
	vec2 dir = normalize(velocity);
	vec2 side = vec2(-dir.y, dir.x);
	VERTEX = p + dir * VERTEX.x * streak.x * layer + side * VERTEX.y * streak.y * layer;
	v_alpha = step(r.w, amount) * mix(0.45, 1.0, r.z);
	v_uv = UV;
}

void fragment() {
	float a = smoothstep(1.0, 0.0, abs(v_uv.y)) * smoothstep(1.0, 0.2, abs(v_uv.x));
	COLOR = vec4(color.rgb, color.a * a * v_alpha);
}
