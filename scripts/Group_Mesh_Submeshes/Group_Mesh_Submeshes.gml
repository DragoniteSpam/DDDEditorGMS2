function MeshSubmesh(source) constructor {
    self.buffer = undefined;
    self.vbuffer = undefined;
    self.owner = undefined;
    self.path = "";
    self.proto_guid = NULL;
    
    self.reflect_buffer = undefined;
    self.reflect_vbuffer = undefined;
    
    // overrides
    self.col_diffuse = c_white;
    self.alpha = 1;
    self.col_specular = c_white;
    self.col_specular_exponent = 10;
    self.tex_base = NULL;
    self.tex_normal = NULL;
    self.tex_specular_color = NULL;
    self.tex_specular_highlight = NULL;
    self.tex_palette = NULL;
    self.tex_palette_index = -1;    // this will show as "0" in the editor but probably be interpreted as random in the game
    
    // not serialized
    self.editor_visible = true;
    
    if (is_string(source)) {
        self.name = source;
    } else if (is_struct(source)) {
        self.name = source.name;
        self.path = source.path;
        self.proto_guid = source.proto_guid;
        
        self.col_diffuse = source[$ "col_diffuse"] ?? self.col_diffuse;
        self.alpha = source[$ "alpha"] ?? self.alpha;
        self.col_specular = source[$ "col_specular"] ?? self.col_specular;
        self.col_specular_exponent = source[$ "col_specular_exponent"] ?? self.col_specular_exponent;
        self.tex_base = source[$ "tex_base"] ?? NULL;
        self.tex_normal = source[$ "tex_normal"] ?? NULL;
        self.tex_specular_color = source[$ "tex_specular_color"] ?? NULL;
        self.tex_specular_highlight = source[$ "tex_specular_highlight"] ?? NULL;
        self.tex_palette = source[$ "tex_palette"] ?? NULL;
        self.texture_scale = source[$ "texture_scale"] ?? NULL;
    }
    
    static LoadAsset = function(directory) {
        var proto = string_replace_all(self.proto_guid, ":", "_");
        if (file_exists(directory  + proto + ".vertex")) self.buffer = buffer_load(directory  + proto + ".vertex");
        if (file_exists(directory  + proto + ".reflect")) self.reflect_buffer = buffer_load(directory  + proto + ".reflect");
        
        self.vbuffer = vertex_create_buffer_from_buffer(self.buffer, Stuff.graphics.format);
        if (self.reflect_buffer) self.reflect_vbuffer = vertex_create_buffer_from_buffer(self.reflect_buffer, Stuff.graphics.format);
    };
    
    static SaveAsset = function(directory) {
        var proto = string_replace_all(self.proto_guid, ":", "_");
        var filename_vbuff = directory  + proto + ".vertex";
        if (self.buffer) buffer_save(self.buffer, filename_vbuff);
        if (self.reflect_buffer) buffer_save(self.reflect_buffer, directory + proto + ".reflect");
    };
    
    self.Export = function(buffer) {
        buffer_write(buffer, buffer_string, self.name);
        buffer_write(buffer, buffer_datatype, self.proto_guid);
        buffer_write(buffer, buffer_u32, self.col_diffuse | (floor(self.alpha * 255) << 24));
        buffer_write(buffer, buffer_u32, c_black);
        buffer_write(buffer, buffer_u32, self.col_specular);
        buffer_write(buffer, buffer_f32, self.col_specular_exponent);
        buffer_write(buffer, buffer_datatype, self.tex_base);
        buffer_write(buffer, buffer_datatype, self.tex_normal);
        buffer_write(buffer, buffer_datatype, "");
        buffer_write(buffer, buffer_datatype, self.tex_specular_color);
        buffer_write(buffer, buffer_datatype, self.tex_specular_highlight);
        buffer_write(buffer, buffer_datatype, self.tex_palette);
        buffer_write(buffer, buffer_u32, self.tex_palette_index);
        buffer_write(buffer, buffer_datatype, "");
        buffer_write(buffer, buffer_datatype, "");
        buffer_write(buffer, buffer_datatype, "");
        buffer_write(buffer, buffer_datatype, "");
        buffer_write(buffer, buffer_u8, ((!!self.buffer) << 1) | (!!self.reflect_buffer));
        
        if (self.buffer) {
            buffer_write_vertex_buffer(buffer, self.buffer);
        }
        if (self.reflect_buffer) {
            buffer_write_vertex_buffer(buffer, self.reflect_buffer);
        }
    };
    
    static CreateJSON = function() {
        return {
            name: self.name,
            path: self.path,
            proto_guid: self.proto_guid,
            
            col_diffuse: self.col_diffuse,
            alpha: self.alpha,
            col_specular: self.col_specular,
            col_specular_exponent: self.col_specular_exponent,
            tex_base: self.tex_base,
            tex_normal: self.tex_normal,
            tex_palette: self.tex_palette,
            tex_specular_color: self.tex_specular_color,
            tex_specular_highlight: self.tex_specular_highlight
        };
    };
    
    static Destroy = function() {
        if (self.buffer) buffer_delete(self.buffer);
        if (self.vbuffer) {
            switch (self.owner.type) {
                case MeshTypes.RAW: vertex_delete_buffer(self.vbuffer); break;
            }
        }
        if (self.reflect_buffer) buffer_delete(self.reflect_buffer);
        if (self.reflect_vbuffer) {
            switch (self.owner.type) {
                case MeshTypes.RAW: vertex_delete_buffer(self.reflect_vbuffer); break;
            }
        }
    };
    
    static Clone = function() {
        var cloned_data = new MeshSubmesh(self);
        if (self.buffer) {
            cloned_data.buffer = buffer_clone(self.buffer, buffer_fixed, 1);
            cloned_data.vbuffer = vertex_create_buffer_from_buffer(cloned_data.buffer, Stuff.graphics.format);
        }
        if (self.reflect_buffer) {
            cloned_data.reflect_buffer = buffer_clone(self.reflect_buffer, buffer_fixed, 1);
            cloned_data.reflect_vbuffer = vertex_create_buffer_from_buffer(cloned_data.reflect_buffer, Stuff.graphics.format);
        }
        cloned_data.path = self.path;
        
        return cloned_data;
    };
    
    static ImportReflection = function() {
        var data = import_3d_model_generic(get_open_filename_mesh(), true);
        if (data == undefined) return;
        self.internalDeleteReflect();
        self.reflect_buffer = data[0].buffer;
        self.reflect_vbuffer = vertex_create_buffer_from_buffer(data[0].buffer, Stuff.graphics.format);
        vertex_freeze(self.reflect_vbuffer);
    };
    
    static GenerateReflections = function() {
        if (!self.buffer) return;
        self.internalDeleteReflect();
        self.reflect_buffer = vertex_to_reflect_buffer(self.buffer);
        self.reflect_vbuffer = vertex_create_buffer_from_buffer(self.reflect_buffer, Stuff.graphics.format);
        vertex_freeze(self.reflect_vbuffer);
    };
    
    static SwapReflections = function() {
        var t = self.buffer;
        self.buffer = self.reflect_buffer;
        self.reflect_buffer = t;
        
        t = self.vbuffer;
        self.vbuffer = self.reflect_vbuffer;
        self.reflect_vbuffer = t;
    };
    
    static Reload = function(filename = undefined) {
        var old_path = self.path;
        if (filename != undefined) {
            self.path = filename;
        }
        
        var data = import_3d_model_generic(self.path);
        if (data == undefined) {
            self.path = old_path;
            return;
        }
        
        var index = array_get_index(self.owner.submeshes, self);
        if (index < array_length(data)) {
            self.SetBufferData(data[index].buffer);
        }
        
        // delete all imported buffers that were not set to the mesh
        for (var i = 0, n = array_length(data); i < n; i++) {
            if (i != index) {
                buffer_delete(data[i].buffer);
            }
        }
    };
    
    self.BakeDiffuseColor = function() {
        if (self.owner.type == MeshTypes.SMF) return;
        meshops_multiply_color(buffer_get_address(self.buffer), buffer_get_size(self.buffer), self.col_diffuse | (floor(self.alpha * 0xff) << 24));
        self.internalSetVertexBuffer();
        if (self.reflect_vbuffer) {
            meshops_multiply_color(buffer_get_address(self.reflect_buffer), buffer_get_size(self.reflect_buffer), self.col_diffuse | (floor(self.alpha * 0xff) << 24));
            self.internalSetReflectVertexBuffer();
        }
        self.col_diffuse = c_white;
        self.alpha = 1;
    };
    
    self.BakeLighting = function(light, light_color, light_ambient) {
        if (self.owner.type == MeshTypes.SMF) return;
        
        meshops_set_baked_lighting_params(-light.x, -light.y, -light.z, light_color, light_ambient);
        meshops_bake_lighting(buffer_get_address(self.buffer), buffer_get_size(self.buffer));
        self.internalSetVertexBuffer();
        if (self.reflect_vbuffer) {
            var op_color_amt = clamp((Settings.mesh.reflect_color >> 24) / 0xff, 0, 1);
            var op_color_value = Settings.mesh.reflect_color & 0xffffff;
            meshops_bake_lighting(buffer_get_address(self.reflect_buffer), buffer_get_size(self.reflect_buffer));
            meshops_blend_color(buffer_get_address(self.reflect_buffer), buffer_get_size(self.reflect_buffer), op_color_value, op_color_amt);
            self.internalSetReflectVertexBuffer();
        }
    };
    
    self.ResetVertexColor = function() {
        if (self.owner.type == MeshTypes.SMF) return;
        meshops_set_color(buffer_get_address(self.buffer), buffer_get_size(self.buffer), c_white);
        meshops_set_alpha(buffer_get_address(self.buffer), buffer_get_size(self.buffer), 1);
        self.internalSetVertexBuffer();
        if (self.reflect_vbuffer) {
            meshops_set_color(buffer_get_address(self.reflect_vbuffer), buffer_get_size(self.reflect_vbuffer), Settings.mesh.reflect_color & 0x00ffffff);
            meshops_set_alpha(buffer_get_address(self.reflect_vbuffer), buffer_get_size(self.reflect_vbuffer), (Settings.mesh.reflect_color >> 24) / 0xff);
            self.internalSetReflectVertexBuffer();
        }
        self.col_diffuse = c_white;
        self.alpha = 1;
    };
    
    self.RemapUVs = function(u1, v1, u2, v2) {
        if (buffer_exists(self.buffer)) {
            meshops_transform_uvs(
                self.buffer,
                0,
                buffer_get_size(self.buffer),
                0, 0, 1, 1,
                u1, v1, u2, v2
            );
            self.internalSetVertexBuffer();
        }
        if (buffer_exists(self.reflect_buffer)) {
            meshops_transform_uvs(
                self.reflect_buffer,
                0,
                buffer_get_size(self.reflect_buffer),
                0, 0, 1, 1,
                u1, v1, u2, v2
            );
            self.internalSetReflectVertexBuffer();
        }
    };
    
    self.ActionResetDiffuseMaterialColour = function() {
        self.col_diffuse = c_white;
        self.alpha = 1;
    };
    
    self.SetBufferData = function(raw_buffer) {
        if (self.vbuffer) vertex_delete_buffer(self.vbuffer);
        if (self.buffer) buffer_delete(self.buffer);
        
        self.buffer = raw_buffer;
        self.vbuffer = vertex_create_buffer_from_buffer(raw_buffer, Stuff.graphics.format);
        vertex_freeze(self.vbuffer);
        
        if (self.reflect_buffer) {
            buffer_delete(self.reflect_buffer);
            vertex_delete_buffer(self.reflect_vbuffer);
            self.GenerateReflections();
        }
        
        if (self.owner) self.owner.CalculatePhysicalBounds();
    };
    
    // Appends vertex data onto the end of an existing buffer; this is mostly
    // used with the "combine submeshes" option in the Mesh editor
    self.AddBufferData = function(raw_buffer, remapped_uvs = undefined) {
        if (self.vbuffer) vertex_delete_buffer(self.vbuffer);
        var incoming_size = buffer_get_size(raw_buffer);
        var current_size = 0;
        if (!self.buffer) {
            self.buffer = buffer_create(incoming_size, buffer_grow, 1);
        } else {
            current_size = buffer_get_size(self.buffer);
            buffer_resize(self.buffer, current_size + incoming_size);
        }
        buffer_copy(raw_buffer, 0, incoming_size, self.buffer, current_size);
        
        if (remapped_uvs != undefined) {
            meshops_transform_uvs(
                self.buffer,
                current_size,
                incoming_size,
                0, 0, 1, 1,
                remapped_uvs.x,
                remapped_uvs.y,
                remapped_uvs.x + remapped_uvs.w,
                remapped_uvs.y + remapped_uvs.h
            );
        }
        
        self.vbuffer = vertex_create_buffer_from_buffer(self.buffer, Stuff.graphics.format);
        vertex_freeze(self.vbuffer);
        
        if (self.reflect_buffer) {
            buffer_delete(self.reflect_buffer);
            vertex_delete_buffer(self.reflect_vbuffer);
            self.GenerateReflections();
        }
        
        if (self.owner) self.owner.CalculatePhysicalBounds();
    };
    
    self.SetMaterial = function(material) {
        self.col_diffuse = material.col_diffuse;
        self.alpha = material.alpha;
        self.col_specular = material.col_specular;
        self.col_specular_exponent = material.col_specular_exponent;
        self.tex_base = material.tex_base;
        self.tex_palette = material.tex_palette;
        self.tex_normal = material.tex_normal;
        self.tex_specular_color = material.tex_specular_color;
        self.tex_specular_highlight = material.tex_specular_highlight;
    };
    
    self.internalDeleteUpright = function() {
        if (self.buffer) buffer_delete(self.buffer);
        if (self.vbuffer) vertex_delete_buffer(self.vbuffer);
    };
    
    self.internalDeleteReflect = function() {
        if (self.reflect_buffer) buffer_delete(self.reflect_buffer);
        if (self.reflect_vbuffer) vertex_delete_buffer(self.reflect_vbuffer);
    };
    
    self.internalSetVertexBuffer = function() {
        if (self.vbuffer) vertex_delete_buffer(self.vbuffer);
        self.vbuffer = vertex_create_buffer_from_buffer(self.buffer, Stuff.graphics.format);
        vertex_freeze(self.vbuffer);
    };
    
    self.internalSetReflectVertexBuffer = function() {
        if (self.reflect_vbuffer) vertex_delete_buffer(self.reflect_vbuffer);
        self.reflect_vbuffer = vertex_create_buffer_from_buffer(self.reflect_buffer, Stuff.graphics.format);
        vertex_freeze(self.reflect_vbuffer);
    };
}