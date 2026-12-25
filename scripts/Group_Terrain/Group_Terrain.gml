function Terrain(w, h) constructor {
    static patches = [
        terrain_create_patch(TERRAIN_INTERNAL_CHUNK_SIZE, 1),
        terrain_create_patch(TERRAIN_INTERNAL_CHUNK_SIZE, 4),
        terrain_create_patch(TERRAIN_INTERNAL_CHUNK_SIZE, 16)
    ];
    
    self.w = w;
    self.h = h;
    
    self.surface = -1;
    
    self.height = new Phoenix(self.w, self.h, {
        def_color: c_black,
        format: surface_r32float,
        blendmode: bm_add
    });
    // we're going to implement a custom painter function here, because trying
    // to fit it in the other one will be a lot
    self.height.PaintAverage = method(self.height, function(x, y, radius, color, strength) {
        if (!surface_exists(self.surface)) self.LoadState();
        if (!sprite_exists(self.brush_sprite) and !is_callable(painter_script)) return;
            
        // we do all this because you cant sample from a texture thats
        // currently bound as the render target
        
        static avg_surface_h = -1;
        static avg_surface_v = -1;
        /*
        static samples_h = [
            -2,  0, 7 / 273,
            -1,  0, 26 / 273,
             0,  0, 41 / 273,
             1,  0, 26 / 273,
             2,  0, 7 / 273
        ];
        
        static samples_v = [
             0, -2, 7 / 273,
             0, -1, 26 / 273,
             0,  0, 41 / 273,
             0,  1, 26 / 273,
             0,  2, 7 / 273
        ];
        */
        
        // maybe someday I'll generate a proper gaussian distribution...
        var r = 10;
        var d = r * 2 + 1;
        var size = d * 3;
        var samples_h = array_create(size);
        var samples_v = array_create(size);
        for (var i = 0; i < size; i += 3) {
            var index = i div 3;
            samples_h[i + 0] = index - r;
            samples_h[i + 1] = 0;
            samples_h[i + 2] = 1 / d;
            samples_v[i + 0] = 0;
            samples_v[i + 1] = index - r;
            samples_v[i + 2] = 1 / d;
        }
        
        var sw = sprite_get_width(self.brush_sprite);
        var sh = sprite_get_height(self.brush_sprite);
        var sx = radius / sw;
        var sy = radius / sh;
        
        static samp_source = shader_get_sampler_index(shd_terrain_average, "samp_source");
        static u_rcp_world_texel_size = shader_get_uniform(shd_terrain_average, "u_rcp_world_texel_size");
        static u_samples = shader_get_uniform(shd_terrain_average, "u_samples");
        static u_sample_count = shader_get_uniform(shd_terrain_average, "u_sample_count");
        static u_rate = shader_get_uniform(shd_terrain_average, "u_rate");
        
        static rate_damping = 1;
        var rate = power(Settings.terrain.rate * rate_damping * Stuff.dt / 400, 1 / 6);
        
        avg_surface_h = surface_validate(avg_surface_h, surface_get_width(self.surface), surface_get_height(self.surface), true, self.format);
        avg_surface_v = surface_validate(avg_surface_v, surface_get_width(self.surface), surface_get_height(self.surface), true, self.format);
        
        shader_set(shd_terrain_average);
        shader_set_uniform_f(u_rcp_world_texel_size, 1 / surface_get_width(self.surface), 1 / surface_get_height(self.surface));
        shader_set_uniform_f(u_rate, rate);
        shader_set_uniform_i(u_sample_count, d);
        
        gpu_push_state();
        
        surface_set_target(avg_surface_h);
            
            shader_reset();
            gpu_set_blendenable(false);
            draw_clear(c_black);
            draw_surface(self.surface, 0, 0);
            
            shader_set(shd_terrain_average);
            gpu_set_blendmode(bm_normal);
            gpu_set_blendenable(true);
            
            texture_set_stage(samp_source, surface_get_texture(self.surface));
            shader_set_uniform_f_array(u_samples, samples_h);
            
            draw_sprite_ext(
                self.brush_sprite, clamp(self.brush_index, 0, sprite_get_number(self.brush_sprite) - 1),
                x - sw / 2 * sx, y - sh / 2 * sy, sx, sy, 0,
                color, strength
            );
        
        surface_reset_target();
        
        surface_set_target(avg_surface_v);
        
            shader_reset();
            gpu_set_blendenable(false);
            draw_clear(c_black);
            draw_surface(avg_surface_h, 0, 0);
            
            shader_set(shd_terrain_average);
            gpu_set_blendmode(bm_normal);
            gpu_set_blendenable(true);
            
            texture_set_stage(samp_source, surface_get_texture(avg_surface_h));
            shader_set_uniform_f_array(u_samples, samples_v);
        
            draw_sprite_ext(
                self.brush_sprite, clamp(self.brush_index, 0, sprite_get_number(self.brush_sprite) - 1),
                x - sw / 2 * sx, y - sh / 2 * sy, sx, sy, 0,
                color, strength
            );
        
        surface_reset_target();
        
        gpu_pop_state();
        shader_reset();
        
        surface_set_target(self.surface);
            draw_surface(avg_surface_v, 0, 0);
        surface_reset_target();
    });
    self.color = (new Phoenix(self.w * Settings.terrain.color_scale, self.h * Settings.terrain.color_scale, {
        // no default settings, yet
    }));
    self.texture_blend = (new Phoenix(self.w, self.h, {
        // no default settings, yet
    }));
    self.texture = (new Phoenix(self.w, self.h, {
        def_color: c_black,
        blend_enable: false
    }));
    
    static shadow_cascade_data = function(size, proj_mat) constructor {
        self.size = size;
        self.proj_mat = proj_mat;
        self.surface = -1;
        self.matrices = { };
    };
    
    self.shadow_cascades = [
        new shadow_cascade_data(2048, matrix_build_projection_perspective_fov(60, window_get_width() / window_get_height(), 1, 40)),
        new shadow_cascade_data(1024, matrix_build_projection_perspective_fov(60, window_get_width() / window_get_height(), 400, 2500))
    ];
    
    self.Validate();
    
    static Validate = function() {
        if (surface_exists(self.surface)) {
            var valid_w = surface_get_width(self.surface) != self.w;
            var valid_h = surface_get_height(self.surface) != self.h;
            var valid_format = surface_get_format(self.surface) != surface_r32float;
            if (!valid_w || !valid_h || !valid_format) {
                surface_free(self.surface);
            }
        }
        
        if (!surface_exists(self.surface)) {
            var depth_state = surface_get_depth_disable();
            surface_depth_disable(true);
            self.surface = surface_create(self.w, self.h, surface_r32float);
            surface_depth_disable(depth_state);
        }
    };
    
    static Render = function() {
        var old_shader = shader_current();
        gpu_push_state();
        
        static u_world_offset = shader_get_uniform(shd_terrain, "u_WorldOffset");
        static u_terrain_size = shader_get_uniform(shd_terrain, "u_TerrainSize");
        static samp_heightmap = shader_get_sampler_index(shd_terrain, "samp_heightmap");
        static u_tex_tile_size = shader_get_uniform(shd_terrain, "u_TexTileSize");
        static u_tex_tile_half_texel_size = shader_get_uniform(shd_terrain, "u_TexTileHalfTexelSize");
        static samp_texture_blend = shader_get_sampler_index(shd_terrain, "samp_texture_blend");
        static samp_tex_color = shader_get_sampler_index(shd_terrain, "samp_tex_color");
        
        static u_use_shadows = shader_get_uniform(shd_terrain, "u_use_shadows");
        
        static u_shadow_bias = shader_get_uniform(shd_terrain, "u_shadow_bias");
        static samp_shadowmap = array_create_ext(3, function(index) {
            return shader_get_sampler_index(shd_terrain, $"samp_shadowmap_{index}");
        });
        
        static u_lightViewMat = shader_get_uniform(shd_terrain, "u_lightViewMat");
        static u_lightProjMat = shader_get_uniform(shd_terrain, "u_lightProjMat");
        
        shader_set(shd_terrain);
        
        var main_texture = Stuff.terrain.texture_image;
        
        shader_set_uniform_f(u_terrain_size, self.w, self.h);
        shader_set_uniform_f(u_tex_tile_size, 0.25, 0.25);
        shader_set_uniform_f(u_tex_tile_half_texel_size, 1 / 2 / sprite_get_width(main_texture), 1 / 2 / sprite_get_height(main_texture));
        texture_set_stage_vs(samp_heightmap, surface_get_texture(self.height.surface));// color stuff
        texture_set_stage(samp_texture_blend, surface_get_texture(self.texture_blend.surface));
        texture_set_stage(samp_tex_color, surface_get_texture(self.color.surface));
        
        /* maybe i'll get this working someday
        shader_set_uniform_f(u_shadow_bias, 0.001);
        
        var view_mat_array = [];
        var proj_mat_array = [];
        
        for (var i = 0, n = array_length(self.shadow_cascades); i < n; i++) {
            view_mat_array = array_concat(view_mat_array, self.shadow_cascades[i].matrices.view_matrix);
            proj_mat_array = array_concat(proj_mat_array, self.shadow_cascades[i].matrices.proj_matrix);
            texture_set_stage(samp_shadowmap[i], surface_get_texture(self.shadow_cascades[i].surface));
        };
        
        shader_set_uniform_f_array(u_lightViewMat, view_mat_array);
        shader_set_uniform_f_array(u_lightProjMat, proj_mat_array);
        shader_set_uniform_f(u_use_shadows, false);
        */
        var stats = Stuff.terrain.stats;
        var camera = Stuff.terrain.camera;
        var max_lod_level = array_length(patches) - 1;
        
        stats.chunks = array_create(array_length(patches));
        
        if (Settings.terrain.orthographic) {
            var vw = window_get_width();
            var vh = window_get_height();
            
            var bounds_x1 = round((camera.x - vw * camera.scale / 2) / TERRAIN_INTERNAL_CHUNK_SIZE) - 1;
            var bounds_x2 = round((camera.x + vw * camera.scale / 2) / TERRAIN_INTERNAL_CHUNK_SIZE);
            var bounds_y1 = round((camera.y - vh * camera.scale / 2) / TERRAIN_INTERNAL_CHUNK_SIZE) - 1;
            var bounds_y2 = round((camera.y + vh * camera.scale / 2) / TERRAIN_INTERNAL_CHUNK_SIZE);
            
            var reps = (bounds_x2 - bounds_x1) div 8;
            var lod_level = min(max_lod_level, reps);
            
            var patch = patches[lod_level];
            var vertices = vertex_get_number(patch);
            
            bounds_x1 = max(0, bounds_x1);
            bounds_y1 = max(0, bounds_y1);
            bounds_x2 = min(bounds_x2, ceil(self.w / TERRAIN_INTERNAL_CHUNK_SIZE));
            bounds_y2 = min(bounds_y2, ceil(self.h / TERRAIN_INTERNAL_CHUNK_SIZE));
            
            for (var xx = bounds_x1; xx < bounds_x2; xx++) {
                for (var yy = bounds_y1; yy < bounds_y2; yy++) {
                    var cx = xx * TERRAIN_INTERNAL_CHUNK_SIZE;
                    var cy = yy * TERRAIN_INTERNAL_CHUNK_SIZE;
                    
                    shader_set_uniform_f(u_world_offset, cx, cy);
                    vertex_submit(patch, pr_trianglelist, sprite_get_texture(main_texture, 0));
                    stats.chunks[lod_level]++;
                    stats.triangles += vertices;
                }
            }
        } else {
            var chunk_angle = dcos(camera.fov * 1.5);
            var cutoff = Settings.terrain.view_distance;
            for (var xx = 0; xx < self.w; xx += TERRAIN_INTERNAL_CHUNK_SIZE) {
                for (var yy = 0; yy < self.h; yy += TERRAIN_INTERNAL_CHUNK_SIZE) {
                    // the center of the tile - used for figuring out what you can see
                    var cx = xx + TERRAIN_INTERNAL_CHUNK_SIZE / 2;
                    var cy = yy + TERRAIN_INTERNAL_CHUNK_SIZE / 2;
                    
                    var chunk_distance = camera.DistanceTo2D(cx, cy);
                    
                    if (chunk_distance >= TERRAIN_INTERNAL_CHUNK_SIZE && camera.Dot(cx, cy, 0) <= chunk_angle) continue;
                    
                    var use_lod_zero = chunk_distance <= cutoff;
                    
                    var lod_level = min(chunk_distance div cutoff, max_lod_level);
                    
                    var neighbor_use_lod_zero =
                        (camera.DistanceTo2D(cx - TERRAIN_INTERNAL_CHUNK_SIZE, cy - TERRAIN_INTERNAL_CHUNK_SIZE) <= cutoff) ||
                        (camera.DistanceTo2D(cx + TERRAIN_INTERNAL_CHUNK_SIZE, cy - TERRAIN_INTERNAL_CHUNK_SIZE) <= cutoff) ||
                        (camera.DistanceTo2D(cx - TERRAIN_INTERNAL_CHUNK_SIZE, cy + TERRAIN_INTERNAL_CHUNK_SIZE) <= cutoff) ||
                        (camera.DistanceTo2D(cx + TERRAIN_INTERNAL_CHUNK_SIZE, cy + TERRAIN_INTERNAL_CHUNK_SIZE) <= cutoff);
                    
                    if (neighbor_use_lod_zero) {
                        lod_level = 0;
                    }
                    
                    shader_set_uniform_f(u_world_offset, xx, yy);
                    vertex_submit(patches[lod_level], pr_trianglelist, sprite_get_texture(main_texture, 0));
                    stats.chunks[lod_level]++;
                    stats.triangles += vertex_get_number(patches[lod_level]);
                    
                }
            }
        }
        
        gpu_pop_state();
        if (old_shader == -1) {
            shader_reset();
        } else {
            shader_set(old_shader);
        }
    };
    
    static RenderShadowmaps = function(view_mat) {
        // maybe i'll get this working someday
        return;
        // feather ignore once gm2047
        shader_set(shd_terrain_shadowmap);
        
        static u_world_offset = shader_get_uniform(shd_terrain_shadowmap, "u_WorldOffset");
        static u_terrain_size_v = shader_get_uniform(shd_terrain_shadowmap, "u_TerrainSizeV");
        static u_terrain_size_f = shader_get_uniform(shd_terrain_shadowmap, "u_TerrainSizeF");
        static samp_heightmap = shader_get_sampler_index(shd_terrain_shadowmap, "samp_heightmap");
        static samp_color = shader_get_sampler_index(shd_terrain_shadowmap, "samp_color");
        
        shader_set_uniform_f(u_terrain_size_v, self.w, self.h);
        shader_set_uniform_f(u_terrain_size_f, self.w, self.h);
        texture_set_stage_vs(samp_heightmap, surface_get_texture(self.height.surface));// color stuff
        texture_set_stage(samp_color, surface_get_texture(self.color.surface));
        
        for (var i = 0, n = array_length(self.shadow_cascades); i < n; i++) {
            var cascade = self.shadow_cascades[i];
            cascade.surface = surface_validate(cascade.surface, cascade.size, cascade.size, false);
            
            surface_set_target(cascade.surface);
            
            	draw_clear(c_black);
            	gpu_set_ztestenable(true);
            	gpu_set_zwriteenable(true);
            	
            	ddd_matrices_build_directional_light(-1, -1, -1, view_mat, cascade.proj_mat, -250, cascade.matrices);
            	matrix_set(matrix_view, cascade.matrices.view_matrix);
            	matrix_set(matrix_projection, cascade.matrices.proj_matrix);
            	
                //var cutoff = Settings.terrain.view_distance;
                for (var xx = 0; xx < self.w; xx += TERRAIN_INTERNAL_CHUNK_SIZE) {
                    for (var yy = 0; yy < self.h; yy += TERRAIN_INTERNAL_CHUNK_SIZE) {
                        // the center of the tile - used for figuring out what you can see
                        var cx = xx + TERRAIN_INTERNAL_CHUNK_SIZE / 2;
                        var cy = yy + TERRAIN_INTERNAL_CHUNK_SIZE / 2;
                        
                        //var chunk_distance = camera.DistanceTo2D(cx, cy);
                        
                        //if (!sphere_is_visible(cx, cy, 0, TERRAIN_INTERNAL_CHUNK_SIZE * 1.5)) continue;
                        
                        //var lod_level = min(chunk_distance div cutoff, max_lod_level);
                        var lod_level = 1;
                        /*
                        var neighbor_use_lod_zero =
                            (camera.DistanceTo2D(cx - TERRAIN_INTERNAL_CHUNK_SIZE, cy - TERRAIN_INTERNAL_CHUNK_SIZE) <= cutoff) ||
                            (camera.DistanceTo2D(cx + TERRAIN_INTERNAL_CHUNK_SIZE, cy - TERRAIN_INTERNAL_CHUNK_SIZE) <= cutoff) ||
                            (camera.DistanceTo2D(cx - TERRAIN_INTERNAL_CHUNK_SIZE, cy + TERRAIN_INTERNAL_CHUNK_SIZE) <= cutoff) ||
                            (camera.DistanceTo2D(cx + TERRAIN_INTERNAL_CHUNK_SIZE, cy + TERRAIN_INTERNAL_CHUNK_SIZE) <= cutoff);
                        
                        if (neighbor_use_lod_zero) {
                            lod_level = 0;
                        }
                        */
                        shader_set_uniform_f(u_world_offset, xx, yy);
                        vertex_submit(patches[lod_level], pr_trianglelist, -1);
                    }
                }
            	
            	gpu_set_ztestenable(false);
            	gpu_set_zwriteenable(false);
            
            surface_reset_target();
        }
        
        shader_reset();
    }
    
    static Destroy = function() {
        if (surface_exists(self.surface)) {
            surface_free(self.surface);
        }
        self.height.Destroy();
        self.color.Destroy();
        self.texture_blend.Destroy();
        self.texture.Destroy();
        array_foreach(self.shadow_cascades, function(cascade) {
            surface_free(cascade.surface);
        });
    };
    
    #region Actions
    static Flatten = function(height = 0) {
        surface_set_target(self.height.surface);
            shader_set(shd_terrain_paint_exact);
            static u_value = shader_get_uniform(shd_terrain_paint_exact, "u_value");
            shader_set_uniform_f(u_value, height);
            gpu_push_state();
            draw_rectangle(0, 0, self.w, self.h, false);
            gpu_pop_state();
            shader_reset();
        surface_reset_target();
    };
    #endregion
}