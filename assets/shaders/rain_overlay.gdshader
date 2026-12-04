shader_type canvas_item;

// Procedural rain streaking down the glass. Drawn over room backgrounds on
// rooms flagged "weather": "rain" in data/rooms/rooms.json.

uniform float intensity : hint_range(0.0, 1.0) = 0.45;
uniform vec2 wind = vec2(-0.06, 1.0);

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 uv = UV;
	float t = TIME;
	vec2 cell = vec2(uv.x * 90.0, uv.y * 22.0);
	vec2 id = floor(cell);
	vec2 f = fract(cell);

	float seed = hash21(id);
	float speed = 0.55 + seed * 0.9;
	float y = fract(f.y + t * speed * 0.35 + seed);
	float x = f.x + (1.0 - y) * wind.x;
	float streak = smoothstep(0.05, 0.0, abs(x - 0.5)) * smoothstep(0.85, 0.2, y);
	streak *= step(0.72, seed);

	// Occasional droplet highlight at the head of a streak.
	float head = smoothstep(0.06, 0.0, length(vec2(x - 0.5, y - 0.82))) * step(0.86, seed);

	float a = (streak * 0.18 + head * 0.25) * intensity;
	COLOR = vec4(0.66, 0.78, 0.85, clamp(a, 0.0, 0.5));
}
