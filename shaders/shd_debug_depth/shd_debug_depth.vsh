// Utility shader:
// turn scaled depth into linear grayscale

attribute vec3 in_Position;
attribute vec2 in_TextureCoord;

varying vec2 v_uv;

void main() {
    gl_Position = gm_Matrices[MATRIX_WORLD_VIEW_PROJECTION] * vec4(in_Position, 1);
    v_uv = in_TextureCoord;
}