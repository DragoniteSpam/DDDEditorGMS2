attribute vec2 in_Position;

uniform float u_WorldOffset;
uniform float u_TerrainSize;
uniform sampler2D samp_heightmap;

void main() {
    vec4 world_position = vec4(floor(in_Position) + u_WorldOffset, 0, 1);
    world_position.z = texture2DLod(samp_heightmap, world_position.xy / u_TerrainSize, 0.0).r;
    gl_Position = gm_Matrices[MATRIX_WORLD_VIEW_PROJECTION] * world_position;
}