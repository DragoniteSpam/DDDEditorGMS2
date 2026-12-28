Yeah I really should get better at maintaining this. See the documentation for more details:
https://github.com/DragoniteSpam/Documentation/wiki/TerrainOps

# Changes in 2027.0

 - Decreased the size of the UI text slightly, so that more of it can fit without overflowing
 - The cursor flashes a little faster, I found it got lost sometimes at a period of two seconds
 - Updated Scribble to 8.7

 - Oh yeah and I rewrote the whole thing
    - The terrain is now entirely heightmap-based, and doesn't do any tricks in the background such as sneakily reubilding vertex buffers
    - The maximum size is now 8192x8192, or about 2.3x bigger than previously
    - You're now allowed to have a "front" and "back" texture on the terrain, and you can paint/blend between them by right and left clicking when terrain painting
        - When exporting the terrain, the UVs of the "front" texture map will be included in the model, but you'll also get texture maps for the front and back UVs as well as a grayscale alpha map for blending between them
    - The whole thing should be rather a lot faster than it was before

# Changes in 2022.12

 - Can export smooth normals
 - Changed the way the terrain models are generated to make them more consistent across all export options
 - Importing a new texture won't automatically erase the existing texture
 - Maximum chunk size is now 1024

# Changes in 2022.0.5

 - Added an option to highlight upward-facing triangles to make it easier to create smooth surfaces for roads, etc
    You can define the threshold for highlighting upward-facing triangles, in terms of degrees away from the up vector

# Changes since 2022.0.2.78

 - Added a "Reset" button to the viewer settings dialog
 - "Add to Project" button works (this will not affect much, since the rest of the editor is locked down in the terrain editor)
    "Export Scale" is ignored for these terrains