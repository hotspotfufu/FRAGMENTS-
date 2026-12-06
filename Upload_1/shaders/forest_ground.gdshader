// Forest floor for the Compatibility renderer (works in the browser).
// Paints three scanned ground textures using the terrain's vertex colours:
//   R = trail, G = grassy patch. Two scales are mixed to hide tiling.
shader_type spatial;
render_mode blend_mix, cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D floor_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D grass_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D trail_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D detail_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float tile_metres = 6.0;        // One texture repeat every N metres.
uniform float normal_strength = 0.7;
uniform vec3 tint : source_color = vec3(0.92, 0.95, 0.88);

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec3 two_scale(sampler2D tex, vec2 uv) {
	vec3 a = texture(tex, uv).rgb;
	vec3 b = texture(tex, uv * 0.41 + vec2(0.37, 0.71)).rgb;
	return mix(a, b, 0.45);
}

void fragment() {
	vec2 uv = world_pos.xz / tile_metres;
	vec3 floor_col = two_scale(floor_albedo, uv);
	vec3 grass_col = two_scale(grass_albedo, uv * 1.4);
	vec3 trail_col = two_scale(trail_albedo, uv * 1.8);

	// Break up the grass edge with the floor texture's own detail.
	float edge_noise = texture(floor_albedo, uv * 0.23).g;
	float g = smoothstep(0.15, 0.85, COLOR.g + (edge_noise - 0.45) * 0.6);
	float t = smoothstep(0.05, 0.75, COLOR.r + (edge_noise - 0.45) * 0.4);

	vec3 col = mix(floor_col, grass_col, g);
	col = mix(col, trail_col, t);
	ALBEDO = col * tint;
	ROUGHNESS = mix(0.95, 0.88, g);
	SPECULAR = 0.3;
	NORMAL_MAP = texture(detail_normal, uv * 1.7).rgb;
	NORMAL_MAP_DEPTH = normal_strength;
}
