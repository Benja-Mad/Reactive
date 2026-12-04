shader_type canvas_item;

// The cloud clusters as a limited dusk palette, printed through a grid of small triangles
// that swell and shrink in travelling waves.
uniform float side = 10.0;           // triangle side, in sheet pixels (the sheet is 1152x648)
uniform float wave_length = 20.0;    // in triangles
uniform float wave_speed = 1.1;
uniform float dim : hint_range(0.0, 1.0) = 0.0; // darkens the sky behind the views opened from the menu
uniform float smallest = 0.3;        // triangle scale at the trough of a wave

vec3 dusk(vec2 at) {
	vec2 uv = at * vec2(0.94, 0.90) + vec2(0.03 + 0.018 * sin(TIME * 0.045), 0.06);
	return vec3(uv, 0.0);
}

void fragment() {
	const float H = 0.8660254; // height of a unit equilateral triangle
	vec2 sheet = vec2(1152.0, 648.0);
	vec2 p = UV * sheet / side;
	// Skew into rhombus cells; each holds two triangles.
	vec2 cell = vec2(p.x - p.y * 0.5 / H, p.y / H);
	vec2 id = floor(cell);
	vec2 f = fract(cell);
	bool upper = f.x + f.y > 1.0;
	vec3 bary = upper ? vec3(1.0 - f.x, 1.0 - f.y, f.x + f.y - 1.0) : vec3(f.x, f.y, 1.0 - f.x - f.y);
	vec2 centre = id + (upper ? vec2(0.6667) : vec2(0.3333));
	vec2 flat_at = vec2(centre.x + centre.y * 0.5, centre.y * H);

	vec2 uv = dusk(flat_at * side / sheet).xy;
	float value = texture(TEXTURE, uv).b;
	vec3 violet = vec3(0.28, 0.32, 0.47);
	vec3 mauve = vec3(0.68, 0.58, 0.62);
	vec3 peach = vec3(0.98, 0.78, 0.62);
	vec3 colour = mix(mix(violet, mauve, smoothstep(0.32, 0.72, value)), peach, smoothstep(0.65, 0.96, value));

	float phase = (flat_at.x * 0.8 + flat_at.y * 0.6) / wave_length * 6.2832 - TIME * wave_speed;
	float scale = mix(smallest, 1.0, 0.5 + 0.5 * sin(phase));
	float inside = step((1.0 - scale) / 3.0, min(bary.x, min(bary.y, bary.z)));
	COLOR = vec4(colour * mix(0.84, 1.0, inside) * (1.0 - dim), 1.0);
}
