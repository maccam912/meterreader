shader_type sky;

uniform vec4 horizon : source_color = vec4(0.77, 0.77, 0.69, 1.0);
uniform vec4 zenith : source_color = vec4(0.44, 0.53, 0.55, 1.0);
uniform vec4 clouds : source_color = vec4(0.82, 0.81, 0.73, 1.0);
uniform float dusk = 0.0;

float hash(vec2 p) {
    return fract(sin(dot(p, vec2(53.33, 96.25))) * 12345.67);
}

float noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f*f*(3.0-2.0*f);
    return mix(mix(hash(i), hash(i+vec2(1,0)), f.x),
               mix(hash(i+vec2(0,1)), hash(i+vec2(1,1)), f.x), f.y);
}

void sky() {
    float height = max(EYEDIR.y, 0.0);
    vec2 cloud_uv = EYEDIR.xz * vec2(3.0, 5.4) / (height + 0.115);
    float overcast = noise(cloud_uv)*0.53 + noise(cloud_uv*2.12+14.0)*0.30 + noise(cloud_uv*4.27+3.0)*0.17;
    vec3 air = mix(horizon.rgb, zenith.rgb, pow(height, 0.52));
    float layer = smoothstep(0.28, 0.73, overcast)*smoothstep(0.00, 0.21, height);
    vec3 color = mix(air, clouds.rgb, layer*0.76);
    float west = max(0.0, dot(EYEDIR.xz, normalize(vec2(-1.0, 0.25))));
    color = mix(color, vec3(0.53,0.31,0.18), dusk * (0.24 + west*exp(-height*6.0)*0.46));
    COLOR = color;
}
