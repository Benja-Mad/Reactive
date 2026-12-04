shader_type canvas_item;

// The menu's triangle print as a screen veil: every triangle grows with `strength`.
// With `vignette` the triangles are full at the screen edges and vanish towards the centre.
uniform vec4 tint : source_color = vec4(0.78, 0.07, 0.05, 1.0);
uniform float strength : hint_range(0.0, 1.0) = 0.0;
uniform float vignette : hint_range(0.0, 1.0) = 1.0;
uniform float side = 16.0;        // triangle side in screen pixels
uniform float wave_length = 20.0; // in triangles
uniform float wave_speed = 1.1;

void fragment() {
	const float H = 0.8660254;
	vec2 p = FRAGCOORD.xy / side;
	vec2 cell = vec2(p.x - p.y * 0.5 / H, p.y / H);
	vec2 id = floor(cell);
	vec2 f = fract(cell);
	bool upper = f.x + f.y > 1.0;
	vec3 bary = upper ? vec3(1.0 - f.x, 1.0 - f.y, f.x + f.y - 1.0) : vec3(f.x, f.y, 1.0 - f.x - f.y);
	vec2 centre = id + (upper ? vec2(0.6667) : vec2(0.3333));
	vec2 flat_at = vec2(centre.x + centre.y * 0.5, centre.y * H);

	vec2 screen = flat_at * side * SCREEN_PIXEL_SIZE;
	float edge = smoothstep(0.30, 0.74, distance(screen, vec2(0.5)));
	float phase = (flat_at.x * 0.8 + flat_at.y * 0.6) / wave_length * 6.2832 - TIME * wave_speed;
	float swell = mix(0.72, 1.0, 0.5 + 0.5 * sin(phase));
	float scale = clamp(mix(1.0, edge, vignette) * strength * swell * 1.25, 0.0, 1.0);
	float inside = step((1.0 - scale) / 3.0, min(bary.x, min(bary.y, bary.z))) * step(0.02, scale);
	COLOR = vec4(tint.rgb, tint.a * inside);
}
