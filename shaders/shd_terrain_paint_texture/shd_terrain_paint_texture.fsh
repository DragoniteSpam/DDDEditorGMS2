varying vec2 v_uv;

uniform vec4 u_texture_data;

void main() {
    // alpha in the texture brush is used for blending, but that's stored in
    // the alpha of the color surface since there's no more room in this one
    if (texture2D(gm_BaseTexture, v_uv).a < 0.05) {
        discard;
    }
    gl_FragColor = u_texture_data;
}