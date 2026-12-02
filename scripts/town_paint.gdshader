shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;

// Blender's glTF exporter stores its vertex-painted pigment in linear light.
// The Compatibility renderer solves lighting in display space.
void fragment() {
	vec3 pigment = COLOR.rgb;
	if (OUTPUT_IS_SRGB) {
		pigment = mix(pigment * 12.92, 1.055 * pow(pigment, vec3(1.0 / 2.4)) - 0.055, greaterThan(pigment, vec3(0.0031308)));
	}
	ALBEDO = pigment;
	ROUGHNESS = 1.0;
}
