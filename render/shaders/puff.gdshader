shader_type canvas_item;
render_mode skip_vertex_transform;
global uniform float g_time;
global uniform vec4 g_light;
// Particles that need no script after birth. The instance transform is not a
// real transform: x axis is the velocity, y axis is (birth time, life). They
// travel there because colour and custom data only have 16 bit precision.
// INSTANCE_CUSTOM is (size, strength, 0, 0).
uniform float unit = 40.0;
uniform float gravity = 9.0;
uniform float drag = 1.6;
uniform float grow = 1.4;
uniform float hard = 0.0;
uniform float glow = 0.0;
varying float v_fade;
varying vec2 v_uv;

void vertex() {
	vec2 velocity = MODEL_MATRIX[0].xy / unit;
	float age = g_time - MODEL_MATRIX[1].x / unit;
	float life = max(MODEL_MATRIX[1].y / unit, 0.001);
	float t = clamp(age / life, 0.0, 1.0);
	float alive = step(0.0, age) * step(age, life);
	vec2 move = velocity * (1.0 - exp(-drag * age)) / drag + vec2(0.0, 0.5 * gravity * age * age);
	float turn = hard * age * (velocity.x + 3.0) * 1.6;
	vec2 p = VERTEX * INSTANCE_CUSTOM.x * mix(1.0, grow, t) * alive;
	p = vec2(p.x * cos(turn) - p.y * sin(turn), p.x * sin(turn) + p.y * cos(turn));
	VERTEX = MODEL_MATRIX[3].xy + (p + move * alive) * unit;
	v_fade = (1.0 - t) * smoothstep(0.0, 0.05, age) * alive * INSTANCE_CUSTOM.y;
	v_uv = UV;
}

void fragment() {
	float d = length(v_uv);
	float a = mix(smoothstep(1.0, 0.1, d), smoothstep(1.0, 1.0 - fwidth(d) * 1.5, d), hard);
	COLOR = vec4(COLOR.rgb * mix(g_light.rgb, vec3(1.0), glow), a * mix(v_fade, min(v_fade * 3.0, 1.0), hard));
}
