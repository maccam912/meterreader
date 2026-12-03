shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;

uniform sampler2D lawn : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float wetness = 0.0;
uniform float snow = 0.0;
varying vec2 metres;

void vertex() {
    metres = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
    vec3 grass = texture(lawn, metres / 1.8).rgb;
    vec3 pigment = COLOR.rgb;
    if (OUTPUT_IS_SRGB) {
        pigment = 1.055 * pow(max(pigment, vec3(0.0)), vec3(1.0/2.4)) - 0.055;
    }
    ALBEDO = mix(pigment, grass, 0.73) * mix(1.0, 0.86, wetness);
    ALBEDO = mix(ALBEDO, vec3(0.80, 0.85, 0.87), snow * (0.85 + grass.g * 0.12));
    ROUGHNESS = 0.92;
}
