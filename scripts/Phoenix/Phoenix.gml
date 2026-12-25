function Phoenix(width, height, settings = { }) constructor {
    static MAX_SIZE = 16384;
    
    self.width = min(MAX_SIZE, width);
    self.height = min(MAX_SIZE, height);
    
    // if the canvas's size is constrained, you'll need to know how much it was
    // scaled down by, otherwise you might get weird things happening when you
    // paint on it
    self.width_factor = self.width / width;
    self.height_factor = self.height / height;
    
    // there may be a lot of optional parameters
    self.def_color = settings[$ "def_color"] ?? c_white;
    self.format = settings[$ "format"] ?? surface_rgba8unorm;
    self.blend_mode = settings[$ "blend_mode"] ?? bm_normal;
    self.blend_enable = settings[$ "blend_enable"] ?? true;
    self.shader = settings[$ "shader"] ?? -1;
    
    self.draw_begin = is_callable(settings[$ "draw_begin"]) ? method(self, settings[$ "draw_begin"]) : undefined;
    
    var dd = surface_get_depth_disable();
    surface_depth_disable(true);
    self.surface = surface_create(self.width, self.height, self.format);
    surface_depth_disable(dd);
    self.sprite = -1;
    surface_set_target(self.surface);
    draw_clear_alpha(self.def_color, 1);
    surface_reset_target();
    
    self.brush_index = 7;
    self.brush_sprite = -1;
    
    static SetBrush = function(sprite, index) {
        self.brush_sprite = sprite;
        self.brush_index = index;
        return self;
    };
    
    static SetShader = function(shader) {
        self.shader = shader;
        return self;
    };
    
    static SetDrawBegin = function(draw_begin) {
        self.draw_begin = is_callable(draw_begin) ? method(self, draw_begin) : undefined;
        return self;
    };
    
    static SetBlendEnable = function(enable) {
        self.blend_enable = enable;
        return self;
    };
    
    static SetBlendMode = function(blend_mode) {
        self.blend_mode = blend_mode;
        return self;
    };
    
    static Reset = function(width, height) {
        self.width = width;
        self.height = height;
        if (sprite_exists(self.sprite)) sprite_delete(self.sprite);
        if (surface_exists(self.surface)) surface_free(self.surface);
        self.sprite = -1;
        var dd = surface_get_depth_disable();
        surface_depth_disable(true);
        self.surface = surface_create(self.width, self.height, self.format);
        surface_depth_disable(dd);
        surface_set_target(self.surface);
        draw_clear_alpha(self.def_color, 1);
        surface_reset_target();
    };
    
    static SaveState = function() {
        if (!surface_exists(self.surface)) return;
        if (sprite_exists(self.sprite)) sprite_delete(self.sprite);
        self.sprite = sprite_create_from_surface(self.surface, 0, 0, surface_get_width(self.surface), surface_get_height(self.surface), false, false, 0, 0);
    };
    
    static LoadState = function() {
        if (surface_exists(self.surface)) surface_free(self.surface);
        if (sprite_exists(self.sprite)) self.surface = sprite_to_surface(self.sprite, 0);
        if (!surface_exists(self.surface)) self.Reset(self.width, self.height);
    };
    
    static Clear = function(color, alpha = 1) {
        surface_set_target(self.surface);
        draw_clear_alpha(color, alpha);
        surface_reset_target();
    };
    
    static Paint = function(x, y, radius, color, strength, painter_script = undefined) {
        if (!surface_exists(self.surface)) self.LoadState();
        if (!sprite_exists(self.brush_sprite) and !is_callable(painter_script)) return;
        surface_set_target(self.surface);
        if (self.shader != -1) shader_set(self.shader);
        // this doesn't seem to be needed anymore after i fixed something else; i'll keep an eye on it
        /*
        x *= self.width_factor;
        y *= self.height_factor;
        */
        gpu_push_state();
        gpu_set_blendmode(self.blend_mode);
        gpu_set_blendenable(self.blend_enable);
        
        if (is_callable(self.draw_begin)) {
            self.draw_begin();
        }
        
        if (is_callable(painter_script)) {
            method(self, painter_script)();
        } else {
            var sw = sprite_get_width(self.brush_sprite);
            var sh = sprite_get_height(self.brush_sprite);
            var sx = radius / sw;
            var sy = radius / sh;
            draw_sprite_ext(
                self.brush_sprite, clamp(self.brush_index, 0, sprite_get_number(self.brush_sprite) - 1),
                x - sw / 2 * sx, y - sh / 2 * sy, sx, sy, 0,
                color, strength
            );
        }
        
        gpu_pop_state();
        shader_reset();
        surface_reset_target();
    };
    
    static Validate = function() {
        if (!surface_exists(self.surface)) self.LoadState();
        if (!surface_exists(self.surface)) self.Reset(self.width, self.height);
    };
    
    // this probably isnt needed anymore since gm no longer evaporates surfaces if the window loses focus on Windows
    static Finish = function() {
        //self.SaveState();
    };
    
    static GetSprite = function() {
        return sprite_create_from_surface(self.surface, 0, 0, surface_get_width(self.surface), surface_get_height(self.surface), false, false, 0, 0);
    };
    
    static GetBuffer = function() {
        var sprite = self.GetSprite();
        var buffer = buffer_create(sprite_get_width(sprite) * sprite_get_height(sprite) * 4, buffer_fixed, 1);
        buffer_get_surface(buffer, self.surface, 0);
        sprite_delete(sprite);
        return buffer;
    };
    
    static SetSprite = function(sprite) {
        if (sprite_exists(self.sprite)) sprite_delete(self.sprite);
        if (surface_exists(self.surface)) surface_free(self.surface);
        self.sprite = sprite_duplicate(sprite);
        self.LoadState();
    };
    
    static SetBuffer = function(buffer) {
        var sprite = sprite_from_buffer(buffer, self.width, self.height);
        self.SetSprite(sprite);
        sprite_delete(sprite);
    };
    
    static Destroy = function() {
        if (sprite_exists(self.sprite)) sprite_delete(self.sprite);
        if (surface_exists(self.surface)) surface_free(self.surface);
    };
}