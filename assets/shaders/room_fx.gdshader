shader_type canvas_item;

// Applied to room backgrounds: cinematic grade, film grain, subtle chromatic
// aberration and sanity-driven breathing distortion. Intentionally restrained.

uniform float grain_amount : hint_range(0.0, 0.2) = 0.035;
uniform float vignette_strength : hint_range(0.0, 1.5) = 0.55;
uniform float aberration : hint_range(0.0, 0.01) = 0.0009;
uniform float sanity : hint_range(0.0, 1.0) = 1.0;
uniform float brightness = 1.0;
uniform float breathing = 0.0;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 uv = UV;
	vec2 c = uv - 0.5;

	// Very slow breathing warp; dialled up as composure (sanity) falls.
	float strain = 1.0 - clamp(sanity, 0.0, 1.0);
	float wobble = (0.0012 + breathing * 0.0026) * (1.0 + strain * 3.0);
	uv += c * length(c) * sin(TIME * 0.55 + length(c) * 22.0) * wobble;

	vec2 px = TEXTURE_PIXEL_SIZE;
	float ab = aberration * (1.0 + strain * 2.5);
	vec3 col;
	col.r = texture(TEXTURE, uv + vec2(ab, 0.0)).r;
	col.g = texture(TEXTURE, uv).g;
	col.b = texture(TEXTURE, uv - vec2(ab, 0.0)).b;

	col *= brightness;

	// Grain, anchored to screen pixels so it does not swim with the image.
	float g = hash12(floor(FRAGCOORD.xy) + vec2(floor(TIME * 24.0) * 13.0, floor(TIME * 18.0) * 7.0));
	col += (g - 0.5) * grain_amount;

	// Vignette.
	float v = smoothstep(1.02, 0.28, length(c * vec2(1.12, 1.0)));
	col *= mix(1.0, v, vignette_strength);

	COLOR = vec4(col, 1.0);
}
