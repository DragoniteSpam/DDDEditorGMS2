varying vec2 v_uv;

// because you cant directly draw a depth buffer :(
uniform sampler2D samp_depth;

uniform vec2 u_clip;

float LinearizeDepth(float depth, float znear, float zfar) {
    depth = depth * 2.0 - 1.0;
    return (2.0 * znear) / (zfar + znear - depth * (zfar - znear));
}

void main() {
    float depth = texture2D(samp_depth, v_uv).r;
    gl_FragColor = vec4(vec3(LinearizeDepth(depth, u_clip.x, u_clip.y)), 1);
    if (depth > 0.999) gl_FragColor = vec4(1, 0, 0, 1);
}