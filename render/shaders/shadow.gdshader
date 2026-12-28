shader_type canvas_item;
// Shadows and pools of light on the sand, see render/shadows.gd.
// INSTANCE_CUSTOM: length along x (negative is left), look + depth, slope, bend.
uniform float hard = 0.0;
varying flat float v_look;
varying vec4 v_color;

void vertex() {
	float x = VERTEX.x * INSTANCE_CUSTOM.x;
	v_look = floor(INSTANCE_CUSTOM.y);
	v_color = COLOR;
	VERTEX = vec2(x, INSTANCE_CUSTOM.z * x + INSTANCE_CUSTOM.w * x * x + VERTEX.y * fract(INSTANCE_CUSTOM.y));
}

float blob(vec2 p, vec2 c, vec2 r, float soft) {
	return 1.0 - smoothstep(1.0 - soft, 1.0, length((p - c) / r));
}

void fragment() {
	float u = UV.x;
	float v = UV.y;
	float soft = mix(0.75, 0.12, hard);
	float a = 0.0;
	if (v_look < 0.5) {
		a = blob(UV, vec2(0.5, 0.0), vec2(0.5, 1.0), soft);
	} else if (v_look < 1.5) {
		float trunk = smoothstep(0.0, 0.10, u - v * 0.22) * (1.0 - smoothstep(0.05, 0.26, v)) * (1.0 - smoothstep(0.55, 0.7, u));
		a = max(trunk * 0.9, blob(UV, vec2(0.70, 0.12), vec2(0.30, 0.88), soft));
		a = max(a, 0.8 * blob(UV, vec2(0.50, 0.10), vec2(0.17, 0.62), soft));
	} else if (v_look < 3.5) {
		a = (1.0 - smoothstep(1.0 - soft, 1.0, u)) * smoothstep(0.0, 0.05, u) * (1.0 - smoothstep(1.0 - soft * 0.8, 1.0, v));
		if (v_look > 2.5) {
			// The sun falls through the arch.
			a *= 1.0 - 0.92 * blob(UV, vec2(0.46, 0.35), vec2(0.21, 0.9), 0.35);
		}
	} else {
		a = blob(UV, vec2(0.5, 0.0), vec2(0.5, 1.0), 1.0);
		a *= a;
	}
	COLOR = vec4(v_color.rgb, v_color.a * a);
}
