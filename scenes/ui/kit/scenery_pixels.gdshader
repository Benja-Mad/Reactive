shader_type spatial;
// Snaps the scenery to 2 px cells at 1080p. Drawn before sprites and UI, so those stay crisp.
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, skip_vertex_transform;

uniform sampler2D screen : hint_screen_texture, filter_nearest, repeat_disable;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	float cell = max(1.0, round(VIEWPORT_SIZE.y / 540.0));
	// One texel centre per cell. The cell centre sits on a texel edge when the cell is even, and
	// nearest sampling there flips between neighbours from frame to frame.
	vec2 px = floor(FRAGCOORD.xy / cell) * cell + 0.5;
	ALBEDO = texture(screen, px / VIEWPORT_SIZE).rgb;
}
