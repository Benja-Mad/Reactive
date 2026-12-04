shader_type spatial;
// Concrete slabs on the carriageway, pavers on the sidewalks. Dry, no painted reflections.

uniform sampler2D road_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D road_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D road_rough : hint_roughness_gray, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D road_ao : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D walk_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D walk_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D walk_rough : hint_roughness_gray, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D walk_ao : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float road_tile = 5.0;  // metres per texture repeat
uniform float walk_tile = 3.6;
uniform float curb = 6.0;        // |z| where the sidewalks start
uniform float near_kerb = 12.4;  // the near sidewalk ends at the cross street
uniform float side_kerb = 37.0;  // |x| where the side streets cross
uniform vec3 road_tint : source_color = vec3(1.0);
uniform vec3 walk_tint : source_color = vec3(1.0);

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 road_uv = world_pos.xz / road_tile;
	vec2 walk_uv = world_pos.xz / walk_tile;
	float walk = step(curb, abs(world_pos.z)) * step(world_pos.z, near_kerb);
	walk *= 1.0 - step(side_kerb, abs(world_pos.x)) * step(-11.0, world_pos.z);
	ALBEDO = mix(texture(road_albedo, road_uv).rgb * road_tint, texture(walk_albedo, walk_uv).rgb * walk_tint, walk);
	// Worn road paint: dashed centre line, kerb lines and a zebra crossing at the alley mouth.
	float z = abs(world_pos.z);
	float crossing = step(4.6, world_pos.x) * step(world_pos.x, 8.4);
	float paint = step(z, 0.08) * step(fract(world_pos.x / 6.0), 0.5) * (1.0 - crossing);
	paint += step(abs(z - 5.5), 0.06) * (1.0 - crossing);
	paint += crossing * step(z, 5.2) * step(fract(world_pos.z / 1.1), 0.5);
	paint *= (1.0 - walk) * step(abs(world_pos.x), side_kerb - 1.0);
	float wear = smoothstep(0.3, 0.75, texture(road_rough, world_pos.xz / 2.7).r);
	ALBEDO = mix(ALBEDO, vec3(0.74, 0.73, 0.66), clamp(paint, 0.0, 1.0) * mix(0.12, 0.8, wear));
	NORMAL_MAP = mix(texture(road_normal, road_uv).rgb, texture(walk_normal, walk_uv).rgb, walk);
	ROUGHNESS = mix(texture(road_rough, road_uv).r, texture(walk_rough, walk_uv).r, walk);
	AO = mix(texture(road_ao, road_uv).r, texture(walk_ao, walk_uv).r, walk);
	AO_LIGHT_AFFECT = 0.6;
	SPECULAR = 0.3;
}
