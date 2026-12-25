varying vec2 v_vTexcoord;
varying vec2 v_world;

#define MAX_SAMPLE_COUNT 50

uniform sampler2D samp_source;
uniform vec3 u_samples[MAX_SAMPLE_COUNT];
uniform vec2 u_rcp_world_texel_size;
uniform float u_rate;
uniform int u_sample_count;

void main() {
    vec2 world_uvs = v_world * u_rcp_world_texel_size;
    
    vec2 world_texel = vec2(
        dFdx(world_uvs.x),
        dFdy(world_uvs.y)
    );
    
    float t = 0.0;
    for (int i = 0; i < u_sample_count; i++) {
        t += texture2D(samp_source, world_uvs + u_samples[i].xy * world_texel).r * u_samples[i].z;
    }
    
    float strength = texture2D(gm_BaseTexture, v_vTexcoord).r;
    
    gl_FragColor = vec4(t, 0, 0, strength * u_rate);
}