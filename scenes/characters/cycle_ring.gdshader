shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Eight lamps around the feet light one by one until the program runs.

uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform vec4 lit : source_color = vec4(0.91, 0.70, 0.46, 1.0);
uniform vec4 idle : source_color = vec4(0.27, 0.33, 0.36, 1.0);

const float SEGMENTS = 8.0;
const float GRID = 132.0; // 2.1 m / 132 ≈ the sprites' 0.016 m pixel

void fragment() {
	vec2 p = (floor(UV * GRID) + 0.5) / GRID * 2.0 - 1.0;
	float r = length(p);
	float band = step(0.84, r) * step(r, 0.94);
	float turn = fract(atan(p.x, -p.y) / TAU + 1.0);
	float within = fract(turn * SEGMENTS);
	float lamp = step(0.14, within) * step(within, 0.86);
	float on = step(floor(turn * SEGMENTS) + 1.0, progress * SEGMENTS + 0.001);
	float glow = max(on, flash);
	ALBEDO = mix(idle.rgb, lit.rgb, glow) * (1.0 + flash * 0.7);
	ALPHA = band * lamp * mix(0.5, 0.95, glow);
}
