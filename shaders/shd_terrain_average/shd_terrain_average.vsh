attribute vec3 in_Position;
attribute vec2 in_TextureCoord;

varying vec2 v_vTexcoord;
varying vec2 v_world;

void main() {
    gl_Position = gm_Matrices[MATRIX_WORLD_VIEW_PROJECTION] * vec4(in_Position, 1);
    v_vTexcoord = in_TextureCoord;
    v_world = (gm_Matrices[MATRIX_WORLD] * vec4(in_Position, 1)).xy;
}