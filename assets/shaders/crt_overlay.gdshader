shader_type canvas_item;

// Full-screen CRT overlay. Draws only scanlines, grain, flicker and a slow
// scan sweep as a translucent black layer, so it never samples the backbuffer
// (predictable on Android / GL Compatibility).

uniform float scanline_strength : hint_range(0.0, 0.5) = 0.055;
uniform float grain_strength : hint_range(0.0, 0.3) = 0.035;
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.30;
uniform float flicker_strength : hint_range(0.0, 0.15) = 0.012;
uniform float sweep_strength : hint_range(0.0, 0.2) = 0.018;
uniform float sanity : hint_range(0.0, 1.0) = 1.0;
uniform float scan_count = 420.0;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 uv = UV;
	float strain = 1.0 - clamp(sanity, 0.0, 1.0);

	float lines = 0.5 + 0.5 * sin(uv.y * scan_count * 6.2831853);
	float scan = scanline_strength * (0.45 + 0.55 * lines) * (1.0 + strain * 1.4);

	// Sparse, animated grain.
	float n = hash12(floor(uv * vec2(760.0, 430.0)) + vec2(floor(TIME * 30.0), floor(TIME * 17.0)));
	float grain = (n - 0.62) * grain_strength * (1.0 + strain);

	// Horizontal tearing bands that worsen with strain.
	float band = step(0.985, hash12(vec2(floor(uv.y * 90.0), floor(TIME * 6.0)))) * 0.06 * strain;

	// Slow vertical scan sweep.
	float sweep_pos = fract(TIME * 0.055);
	float sweep = smoothstep(0.035, 0.0, abs(uv.y - sweep_pos)) * sweep_strength;

	// Flicker.
	float flick = hash12(vec2(floor(TIME * 22.0), 3.0)) * flicker_strength;

	vec2 c = uv - 0.5;
	float v = smoothstep(0.95, 0.35, length(c * vec2(1.10, 1.0)));
	float vig = (1.0 - v) * vignette_strength;

	float a = clamp(scan + grain + band + sweep + flick + vig, 0.0, 1.0);
	COLOR = vec4(vec3(0.0), a);
}
