shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform float glaze_roughness : hint_range(0.0, 1.0) = 0.4;
uniform float metal : hint_range(0.0, 1.0) = 0.0;

void vertex() {
	// glTF stores linear vertex tints. Compatibility lights the scene in sRGB.
	if (OUTPUT_IS_SRGB) {
		COLOR.rgb = max(1.055 * pow(COLOR.rgb, vec3(1.0 / 2.4)) - 0.055, vec3(0.0));
	}
}

void fragment() {
	ALBEDO = COLOR.rgb * vec3(0.74, 0.73, 0.74);
	ROUGHNESS = glaze_roughness;
	METALLIC = metal;
	SPECULAR = 0.27;
}
