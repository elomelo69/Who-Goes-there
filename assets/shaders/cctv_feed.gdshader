shader_type canvas_item;

// CCTV feed presentation. Applied to the feed TextureRect so the picture itself
// carries the camera's condition: grain rises as the signal falls, scanlines
// stay fixed to the screen, and a cold monitor vignette keeps the edges dark
// the way a CRT bezel does.

uniform float signal_level : hint_range(0.0, 1.0) = 1.0;
uniform float noise_amount : hint_range(0.0, 1.0) = 0.12;
uniform float scanlines : hint_range(0.0, 0.5) = 0.10;
uniform vec4 tint : source_color = vec4(0.86, 0.98, 0.90, 1.0);
uniform float interrupted : hint_range(0.0, 1.0) = 0.0;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 uv = UV;
	// A little horizontal tearing when the signal is poor.
	float tear = (1.0 - signal_level) * 0.004 * sin(uv.y * 220.0 + TIME * 9.0);
	uv.x += tear;

	vec3 col;
	col.r = texture(TEXTURE, uv + vec2(0.0012, 0.0)).r;
	col.g = texture(TEXTURE, uv).g;
	col.b = texture(TEXTURE, uv - vec2(0.0012, 0.0)).b;

	col *= tint.rgb;

	// Signal noise: heavier as the feed degrades, plus sparkle rows.
	float n = hash12(floor(uv * vec2(640.0, 360.0)) + floor(TIME * 24.0));
	float grain = (n - 0.5) * noise_amount * (0.35 + (1.0 - signal_level) * 1.6);
	col += grain;

	float row = step(0.992, hash12(vec2(floor(uv.y * 160.0), floor(TIME * 12.0))));
	col += row * (1.0 - signal_level) * 0.35;

	float lines = 0.5 + 0.5 * sin(uv.y * 520.0 * 6.2831853);
	col *= 1.0 - scanlines * lines;

	// Rolling sync bar.
	float bar = smoothstep(0.06, 0.0, abs(fract(uv.y - TIME * 0.12) - 0.5));
	col += bar * 0.02 * (1.0 - signal_level);

	vec2 c = uv - 0.5;
	float v = smoothstep(0.72, 0.18, length(c * vec2(1.05, 1.0)));
	col *= mix(0.55, 1.0, v);

	// A hard cut to black for a dropped feed.
	col = mix(col, vec3(0.015, 0.02, 0.018), clamp(interrupted, 0.0, 1.0));

	COLOR = vec4(col, 1.0);
}
