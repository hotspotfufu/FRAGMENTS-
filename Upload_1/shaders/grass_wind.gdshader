// Alpha-cut grass with wind sway (Compatibility renderer friendly).
// Works for both the full clumps and the far-away billboard cards.
shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap;
uniform float alpha_cut = 0.4;
uniform vec3 tint : source_color = vec3(1.0);
uniform float clump_height = 0.8;       // World height used to weight sway (tips move most).
uniform float wind_strength = 0.12;
uniform float wind_speed = 1.3;
uniform vec2 wind_direction = vec2(1.0, 0.35);

void vertex() {
	vec3 origin = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float h = clamp((wp.y - origin.y) / clump_height, 0.0, 1.0);
	h *= h;
	float gust = sin(TIME * wind_speed + wp.x * 0.31 + wp.z * 0.23)
			+ 0.45 * sin(TIME * wind_speed * 2.7 + wp.x * 1.3 - wp.z * 0.7);
	wp.xz += normalize(wind_direction) * gust * wind_strength * h;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz;
}

void fragment() {
	vec4 c = texture(albedo_tex, UV);
	ALBEDO = c.rgb * tint;
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = alpha_cut;
	NORMAL_MAP = texture(normal_tex, UV).rgb;
	ROUGHNESS = 0.85;
}
