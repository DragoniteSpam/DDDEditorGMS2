// this is for r32 surfaces specifically
uniform float u_value;

void main() {
    gl_FragColor = vec4(u_value, 0, 0, 1);
}