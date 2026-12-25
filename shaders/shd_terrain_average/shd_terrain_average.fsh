varying vec2 v_vTexcoord;
varying vec2 v_world;

uniform sampler2D samp_source;
uniform vec2 u_world_texel_size;

void main() {
    vec2 world_uvs = v_world * u_world_texel_size;
    
    vec2 world_texel = vec2(
        dFdx(world_uvs.x),
        dFdy(world_uvs.y)
    );
    
    float t = 0.0;
    for (int i = -2; i <= 2; i++) {
        for (int j = -2; j <= 2; j++) {
            t += texture2D(samp_source, world_uvs + vec2(i, j) * world_texel).r;
        }
    }
    
    t /= 25.0;
    
    float strength = texture2D(gm_BaseTexture, v_vTexcoord).r;
    
    gl_FragColor = vec4(t, 0, 0, strength);
}