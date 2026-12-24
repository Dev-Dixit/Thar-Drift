shader_type canvas_item;
// Softens the world behind menus.
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(0.14, 0.10, 0.22, 1.0);
uniform float amount = 1.0;

void fragment() {
	vec3 sum = vec3(0.0);
	float total = 0.0;
	for (int i = 0; i < 26; i++) {
		float k = float(i);
		float r = sqrt((k + 0.5) / 26.0);
		vec2 o = vec2(cos(k * 2.399963), sin(k * 2.399963)) * r * 30.0 * amount;
		float w = 1.0 - r * 0.6;
		sum += textureLod(screen, SCREEN_UV + o * SCREEN_PIXEL_SIZE, 3.0 * amount).rgb * w;
		total += w;
	}
	COLOR = vec4(mix(sum / total, tint.rgb, 0.42 * amount), 1.0);
}
