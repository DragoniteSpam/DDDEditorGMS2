attribute vec2 in_Position;
attribute vec4 in_Colour;

varying float v_FragDistance;
varying vec4 v_WorldPosition;
varying vec3 v_Barycentric;

uniform float u_TerrainSize;
uniform vec2 u_TerrainSizeV;
uniform vec2 u_TextureTileSize;

uniform mat4 u_LightVP;
uniform vec2 u_WorldOffset;

uniform sampler2D samp_heightmap;

uniform vec2 u_TexTileSize;
uniform vec2 u_TexTileHalfTexelSize;

varying float v_LightDistance;
varying vec2 v_ShadowTexcoord;
varying vec2 v_LocalTextureCoord;

#define SHADOW_CASCADES 3
uniform mat4 u_lightViewMat[SHADOW_CASCADES];
uniform mat4 u_lightProjMat[SHADOW_CASCADES];
varying vec3 v_ShadowCoords[SHADOW_CASCADES];

vec3 CorrectShadowCoords(vec3 texcoord)
{
    //Normalize x/y coordinate
    texcoord.xy = 0.5*texcoord.xy + 0.5;
    
    #if defined(_YY_HLSL11_) || defined(_YY_PSSL_)
        //Flip the y-axis on normative platforms
        texcoord.y = 1.0 - texcoord.y;
    #endif
    
    return texcoord;
}

void main() {
    v_WorldPosition = vec4(floor(in_Position) + u_WorldOffset, 0, 1);
    v_WorldPosition.z = texture2DLod(samp_heightmap, v_WorldPosition.xy / u_TerrainSize, 0.0).r;
    v_FragDistance = length((gm_Matrices[MATRIX_WORLD_VIEW] * v_WorldPosition).xyz);
    
    gl_Position = gm_Matrices[MATRIX_WORLD_VIEW_PROJECTION] * v_WorldPosition;
    
    v_Barycentric = in_Colour.rgb;
    // vertices whose position is an integer are on the top-left side of a tile,
    // vertices whose position is like 1.1 or something are on the bottom-right
    v_LocalTextureCoord = mix(u_TexTileHalfTexelSize, u_TexTileSize - u_TexTileHalfTexelSize, sign(fract(in_Position)));
    
    // the triangle internal texture offset gets squeezed into the fractional part of the Y coordinate, also
    //  - (U + tile size) coordinate: 0.25
    //  - (V + tile size) coordinate: 0.125
    
    //v_Texcoord = floor(vec2(fract(in_Position.y * 2.0), fract(in_Position.y * 4.0)) * 2.0) / u_TextureTileSize;
    // get rid of the one pixel seam at the edge of tiles
    //v_Texcoord -= (1.0 / u_TerrainSizeV) * ceil(v_Texcoord);
    /*
    vec4 screenSpace = u_LightVP * v_WorldPosition;
    
    v_LightDistance = screenSpace.z / screenSpace.w;
    v_ShadowTexcoord = ((screenSpace.xy / screenSpace.w) * 0.5) + 0.5;
    */
    
	for (int i = 0; i < SHADOW_CASCADES; i++) {
        vec4 cameraSpace = u_lightViewMat[i] * v_WorldPosition;
        vec4 screenSpace = u_lightProjMat[i] * cameraSpace;
        v_ShadowCoords[i] = CorrectShadowCoords(screenSpace.xyz / screenSpace.w);
    }
}