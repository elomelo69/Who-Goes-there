shader_type canvas_item;

// Slow drifting fog used behind the main menu title and in room transitions.
// Four octaves of value noise, tinted cold, kept very low contrast.

uniform vec4 fog_color : source_color = vec4(0.42, 0.52, 0.58, 1.0);
uniform float density : hint_range(0.0, 1.0) = 0.30;
uniform vec2 wind = vec2(0.008, 0.014);
uniform float scale = 2.2;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float amp = 0.55;
	for (int i = 0; i < 4; i++) {
		v += amp * vnoise(p);
		p *= 2.03;
		amp *= 0.5;
	}
	return v;
}

void fragment() {
	vec2 p = UV * scale + TIME * wind;
	float n = fbm(p);
	float n2 = fbm(p * 2.7 - TIME * wind * 2.3);
	float a = smoothstep(0.42, 0.85, n * 0.7 + n2 * 0.3) * density;
	// Fade fog away from the lower third so it reads as air, not paint.
	a *= smoothstep(1.0, 0.35, UV.y);
	COLOR = vec4(fog_color.rgb, a);
}
