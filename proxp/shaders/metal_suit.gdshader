shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, hint_default_white;
uniform vec4 tint : source_color = vec4(0.55, 0.57, 0.6, 1.0);
uniform float metallic_v = 0.92;
uniform float roughness_v = 0.18;
uniform bool use_tex = true;

void fragment() {
	vec3 c = tint.rgb;
	if (use_tex) {
		c *= texture(albedo_tex, UV).rgb;
	}
	// Convert leftover cyan / neon / toxic texels into gunmetal so the suit stays metallic, not radioactive.
	float neon = max(c.g, c.b) - c.r;
	if (neon > 0.12 && c.b > 0.28) {
		c = mix(c, vec3(0.22, 0.24, 0.27), 0.88);
	}
	if (c.g > 0.45 && c.g > c.r + 0.18 && c.g > c.b) {
		c = mix(c, vec3(0.24, 0.25, 0.26), 0.9);
	}
	ALBEDO = c;
	METALLIC = metallic_v;
	ROUGHNESS = roughness_v;
	SPECULAR = 0.7;
}
