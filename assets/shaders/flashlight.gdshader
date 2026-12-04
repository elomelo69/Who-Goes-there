shader_type canvas_item;
render_mode blend_mix;

// Soft darkness with a single warm hole. The centre is driven from the pointer
// (or the room's entity anchor when the player is not moving the mouse).
uniform vec2 center = vec2(0.5, 0.55);
uniform float radius = 0.20;
uniform float softness = 0.14;
uniform float darkness = 0.80;
uniform float warm : hint_range(0.0, 1.0) = 0.18;

void fragment() {
	vec2 uv = UV;
	float d = distance(uv, center);
	float mask = smoothstep(radius, radius + softness, d);
	float vignette = smoothstep(0.55, 1.15, distance(uv, vec2(0.5)));
	float alpha = clamp(mask * darkness + vignette * 0.12, 0.0, 0.94);
	vec3 tint = mix(vec3(0.0, 0.0, 0.0), vec3(0.10, 0.075, 0.035), warm);
	COLOR = vec4(tint, alpha);
}
