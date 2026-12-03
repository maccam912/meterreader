shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;

uniform float snow = 0.0;
varying float upward;

void vertex() {
	upward = (MODEL_NORMAL_MATRIX * NORMAL).y;
}

// Blender's glTF exporter stores its vertex-painted pigment in linear light.
// The Compatibility renderer solves lighting in display space.
void fragment() {
	vec3 pigment = COLOR.rgb;
	if (OUTPUT_IS_SRGB) {
		pigment = mix(pigment * 12.92, 1.055 * pow(pigment, vec3(1.0 / 2.4)) - 0.055, greaterThan(pigment, vec3(0.0031308)));
	}
	// Powder catches on steps, roof planes, rails and branches.
	// One-sided ground ribbons show their second face on this renderer.
	float exposure = FRONT_FACING ? upward : -upward;
	float cover = smoothstep(0.12, 0.78, exposure) * snow;
	ALBEDO = mix(pigment, vec3(0.83, 0.87, 0.88), 0.92 * cover);
	ROUGHNESS = 1.0;
}
