shader_type canvas_item;
render_mode blend_mul, unshaded;

// Multiplicative room lighting. Drawn as a ColorRect with a CanvasItemMaterial
// in BLEND_MODE_MUL, so COLOR.rgb multiplies the already-composed room plate.
//
// The old presentation stacked a flat black rectangle over the room, which
// crushed every surface to near-black. This pass keeps a readable ambient
// floor and shapes the darkness around the room's actual key light, a cold
// moon shaft and an emergency spill. Nothing here moves faster than the
// flicker uniform, so reduced-flashing simply freezes it.

uniform float light : hint_range(0.0, 1.0) = 1.0;
uniform float ambient : hint_range(0.0, 1.0) = 0.55;
uniform float exposure : hint_range(0.6, 1.4) = 1.0;
uniform vec2 key_pos = vec2(0.5, 0.26);
uniform float key_radius : hint_range(0.05, 1.2) = 0.42;
uniform float key_strength : hint_range(0.0, 1.5) = 0.75;
uniform vec4 key_color : source_color = vec4(1.0, 0.80, 0.55, 1.0);
uniform float emergency : hint_range(0.0, 1.0) = 0.0;
uniform float moon : hint_range(0.0, 1.0) = 0.0;
uniform vec2 moon_pos = vec2(0.22, 0.34);
uniform float flicker : hint_range(0.0, 1.0) = 0.0;
uniform float aspect = 1.7778;

float pool(vec2 uv, vec2 centre, float radius, float softness) {
	vec2 d = (uv - centre) * vec2(aspect, 1.0);
	return 1.0 - smoothstep(radius * softness, radius, length(d));
}

void fragment() {
	// Baseline: even a dark room keeps its silhouette readable.
	float base = mix(0.40, 0.94, clamp(ambient, 0.0, 1.0));
	vec3 colour = vec3(base);
	colour *= mix(0.72, 1.0, clamp(light, 0.0, 1.0));

	// Practical key light: a soft warm pool with an inverse-square-ish falloff.
	float key = pool(UV, key_pos, key_radius, 0.15);
	key = pow(clamp(key, 0.0, 1.0), 1.55);
	vec3 key_tint = mix(vec3(1.0), key_color.rgb, 0.72);
	colour += key_tint * key * key_strength * mix(0.35, 1.0, clamp(light, 0.0, 1.0));

	// Cold spill from a window, weaker and wider than the practical.
	if (moon > 0.01) {
		float shaft = pool(UV, moon_pos, 0.55, 0.05);
		colour += vec3(0.42, 0.56, 0.70) * shaft * moon * 0.34;
	}

	// Emergency lighting is red, low and pooled near the floor.
	if (emergency > 0.01) {
		float spill = pool(UV, vec2(0.5, 0.86), 0.75, 0.1);
		vec3 red = vec3(0.95, 0.34, 0.28);
		colour = mix(colour, colour * 0.55 + red * (0.30 + spill * 0.55), emergency * 0.85);
	}

	// Flicker dims the practical, never the whole frame to black.
	float flick = 1.0 - flicker * 0.35 * (0.5 + 0.5 * sin(TIME * 11.0)) * (0.6 + 0.4 * sin(TIME * 3.1));
	colour *= flick;

	colour *= exposure;

	// Edge falloff so the frame corners sit in shadow without hiding objects.
	vec2 c = UV - 0.5;
	float edge = smoothstep(1.05, 0.30, length(c * vec2(1.06, 0.96)));
	colour *= mix(0.74, 1.0, edge);

	COLOR = vec4(clamp(colour, vec3(0.0), vec3(1.35)), 1.0);
}
