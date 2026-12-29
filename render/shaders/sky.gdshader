shader_type canvas_item;
global uniform float g_time;
uniform vec4 top : source_color = vec4(0.4, 0.6, 0.8, 1.0);
uniform vec4 horizon : source_color = vec4(1.0, 0.9, 0.7, 1.0);
uniform vec4 sun : source_color = vec4(1.0);
uniform vec2 sun_at = vec2(0.6, 0.3);
uniform vec2 moon_at = vec2(0.7, 2.0);
uniform float stars = 0.0;
uniform float cover = 0.0;
uniform float aspect = 2.2;
uniform float drift = 0.0;
uniform float flash = 0.0;
uniform float calm = 0.0;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

// A long, flat, soft cloud bank.
float cloud(vec2 p, vec2 c, vec2 r) {
	vec2 q = (p - c) / r;
	q.y *= q.y > 0.0 ? 2.6 : 1.0;
	q.y += 0.22 * sin(q.x * 3.1 + c.x * 9.0);
	return smoothstep(1.0, 0.15, dot(q, q));
}

void fragment() {
	vec2 p = vec2(UV.x * aspect, UV.y);
	float t = smoothstep(0.0, 0.66, UV.y);
	vec3 c = mix(top.rgb, horizon.rgb, pow(t, 1.15));
	vec2 s = vec2(sun_at.x * aspect, sun_at.y);
	float ds = distance(p, s);
	c = mix(c, sun.rgb, 0.42 * exp(-ds * ds * 9.0) + 0.16 * exp(-ds * 1.9));
	c = mix(c, sun.rgb, smoothstep(0.0585, 0.0565, ds));
	if (stars > 0.01) {
		vec2 g = p * 26.0 + vec2(drift * 0.4, 0.0);
		vec2 cell = floor(g);
		float r = hash(cell);
		vec2 at = vec2(hash(cell + 7.1), hash(cell + 3.7)) * 0.7 + 0.15;
		float d = distance(fract(g), at);
		float twinkle = 0.75 + 0.25 * sin(g_time * (0.6 + r * 1.8) + r * 40.0);
		float star = step(0.62, r) * smoothstep(0.045 + 0.05 * r * r, 0.0, d) * twinkle;
		c += vec3(0.86, 0.90, 1.0) * star * stars * smoothstep(0.62, 0.1, UV.y);
		vec2 m = vec2(moon_at.x * aspect, moon_at.y);
		float dm = distance(p, m);
		c = mix(c, vec3(0.92, 0.94, 1.0), stars * (0.20 * exp(-dm * 7.0) + 0.10 * exp(-dm * 2.0)));
		float disc = smoothstep(0.0475, 0.0455, dm) * smoothstep(0.0405, 0.0425, distance(p, m + vec2(0.021, -0.012)));
		c = mix(c, vec3(0.95, 0.96, 1.0), disc * smoothstep(0.5, 0.9, stars));
		// Now and then a shooting star.
		float slot = floor(g_time / 7.0);
		float age = fract(g_time / 7.0) * 7.0;
		vec2 from = vec2((0.25 + 0.6 * hash(vec2(slot, 2.0))) * aspect, 0.05 + 0.16 * hash(vec2(slot, 5.0)));
		vec2 dir = normalize(vec2(-1.0, 0.34));
		vec2 rel = p - from - dir * age * 0.75;
		float behind = dot(rel, -dir);
		float off = abs(dot(rel, vec2(-dir.y, dir.x)));
		float streak = smoothstep(0.0022, 0.0, off) * step(0.0, behind) * smoothstep(0.17, 0.0, behind);
		c += streak * smoothstep(0.75, 0.2, age) * step(0.45, hash(vec2(slot, 9.0))) * smoothstep(0.7, 1.0, stars);
	}
	float x = p.x + drift;
	float band = 0.0;
	// No cloud reaches further down than this.
	for (int i = 0; i < 5 && UV.y < 0.46; i++) {
		float k = float(i);
		float lane = mod(k * 0.77 + 0.3 - x * (0.35 + 0.1 * k), 3.6) - 0.6;
		band = max(band, cloud(p, vec2(lane, 0.13 + 0.062 * k + 0.02 * sin(k * 5.0)), vec2(0.42 + 0.10 * sin(k * 3.0), 0.024 + 0.005 * k)) * (0.55 - 0.05 * k));
	}
	vec3 lit = mix(horizon.rgb, sun.rgb, 0.45 - 0.35 * stars);
	c = mix(c, lit, band * 0.62 * (1.0 - 0.6 * stars));
	vec3 grey = mix(top.rgb, horizon.rgb, 0.45) * 0.82;
	c = mix(c, mix(grey, horizon.rgb, t * 0.55), cover);
	c += flash * vec3(0.20, 0.21, 0.26) * smoothstep(0.75, 0.25, UV.y);
	float n = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	COLOR = vec4(c + (n - 0.5) / 96.0, 1.0);
}
