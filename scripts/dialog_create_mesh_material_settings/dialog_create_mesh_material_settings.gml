function dialog_create_mesh_material_settings(mesh_list, selection) {
    static find_common_tileset_index = function(list, selected_things, accessor) {
        var target = undefined;
        
        for (var i = 0, n = array_length(selected_things); i < n; i++) {
            var mesh = list[selected_things[i]];
            for (var j = 0, n2 = array_length(mesh.submeshes); j < n2; j++) {
                var data = guid_get(accessor(mesh.submeshes[j]));
                if (!data) return -1;
                if (target == undefined) {
                    target = data;
                } else if (target != data) {
                    return -1;
                }
            }
        }
        
        return array_get_index(Game.graphics.tilesets, target);
    };
    
    static find_common_value = function(list, selected_things, accessor) {
        var target = undefined;
        
        for (var i = 0, n = array_length(selected_things); i < n; i++) {
            var mesh = list[selected_things[i]];
            for (var j = 0, n2 = array_length(mesh.submeshes); j < n2; j++) {
                var data = accessor(mesh.submeshes[j]);
                if (target == undefined) {
                    target = data;
                } else if (target != data) {
                    return -1;
                }
            }
        }
        
        return target;
    };
    
    static find_common_tileset_index_submesh = function(submesh, accessor) {
        var data = guid_get(accessor(submesh));
        if (!data) return -1;
        return array_get_index(Game.graphics.tilesets, data);
    };
    
    static find_common_value_submesh = function(submesh, accessor) {
        return accessor(submesh);
    };
    
    // if you have multiple meshes selected or your mesh only has a single
    // submesh, skip the submesh list
    var default_mesh_tex_only = (array_length(selection) > 1) || ((array_length(selection) == 1) && array_length(mesh_list[selection[0]].submeshes) == 1) || (mesh_list == Game.mesh_terrain);
    
    if (default_mesh_tex_only) {
        for (var i = 0, n = array_length(selection); i < n; i++) {
            var mesh = mesh_list[selection[i]];
            for (var j = 0, n2 = array_length(mesh.submeshes); j < n2; j++) {
                Stuff.mesh.SetHighlightedSubmesh(mesh.submeshes[j]);
            }
        }
    } else {
        Stuff.mesh.SetHighlightedSubmesh(mesh_list[selection[0]].submeshes[0]);
    }
    
    var id_base = find_common_tileset_index(mesh_list, selection, function(thing) { return thing.tex_base; });
    var id_normal = find_common_tileset_index(mesh_list, selection, function(thing) { return thing.tex_normal; });
    var id_specular_color = find_common_tileset_index(mesh_list, selection, function(thing) { return thing.tex_specular_color; });
    var id_specular_highlight = find_common_tileset_index(mesh_list, selection, function(thing) { return thing.tex_specular_highlight; });
    var id_palette = find_common_tileset_index(mesh_list, selection, function(thing) { return thing.tex_palette; });
    
    var common_diffuse_color = find_common_value(mesh_list, selection, function(thing) { return thing.col_diffuse; });
    if (common_diffuse_color == -1) common_diffuse_color = c_white;
    var common_diffuse_alpha = find_common_value(mesh_list, selection, function(thing) { return thing.alpha; });
    if (common_diffuse_alpha == -1) common_diffuse_alpha = 1;
    common_diffuse_color |= floor(common_diffuse_alpha * 0xff) << 24;
    
    var dg = new EmuDialog((default_mesh_tex_only ? 0 : (32 + 320)) + 32 + 320 + 32 + 32 + 32, 672, "Materials");
    dg.list = mesh_list;
    dg.selection = selection;
    dg.default_mesh_tex_only = default_mesh_tex_only;
    dg.active_shade = false;
    
    dg.find_common_tileset_index = find_common_tileset_index;
    dg.find_common_tileset_index_submesh = find_common_tileset_index_submesh;
    dg.find_common_value = find_common_value;
    dg.find_common_value_submesh = find_common_value_submesh;
    
    var ew = 320;
    var eh = 32;
    var col1 = 32;
    var col2 = 32 + 320 + 32;
    
    if (!default_mesh_tex_only) {
        dg.AddContent([
            new EmuText(col1, EMU_AUTO, ew, eh * 2,
                "Select material properties for the mesh as \n" +
                "a whole, or set [c_aqua]overrides[/c] for individual \n" +
                "submeshes."
            ),
            (new EmuList(col1, EMU_AUTO, ew, eh, "Submesh:", eh, 14, function() {
                if (!self.root) return;
                self.root.Refresh();
                Stuff.mesh.ClearHighlightedSubmeshes();
                if (self.GetSelectedItem()) Stuff.mesh.SetHighlightedSubmesh(self.GetSelectedItem());
            }))
                .SetAllowDeselect(false)
                .SetList(mesh_list[selection[0]].submeshes)
                .SetEntryTypes(E_ListEntryTypes.STRUCTS)
                .SetID("SUBMESHES"),
        ]);
    }
    
    var tab_base = new EmuTab("Diffuse");
    var tab_palette = new EmuTab("Palette").SetID("TAB PALETTE");
    var tab_normal = new EmuTab("Normal Map").SetInteractive(false);
    var tab_specular_color = new EmuTab("Specular Color").SetInteractive(false);
    var tab_specular = new EmuTab("Specular Map").SetInteractive(false);
    
    var tabs = new EmuTabGroup(default_mesh_tex_only ? col1 : col2, EMU_BASE, ew + 32 + 32, dg.height - 128, 1, eh);
    if (!IS_MESH_MODE) {
        tabs.AddTabs(0, [tab_base, tab_palette, tab_normal, tab_specular_color, tab_specular]);
    } else {
        tabs.AddTabs(0, [tab_base, tab_palette]);
    }
    tabs.SetID("TAB GROUP");
    tabs.RequestActivateTab(tab_base);
    dg.AddContent([
        tabs,
        new EmuCheckbox(default_mesh_tex_only ? col1 : col2, EMU_AUTO, ew, eh, "View texture?", false, function() {
            self.GetSibling("PREVIEW").SetEnabled(self.value);
            self.GetSibling("VIEW UVS").SetEnabled(self.value);
            self.GetSibling("FLIP TEX U").SetEnabled(self.value);
            self.GetSibling("FLIP TEX V").SetEnabled(self.value);
            if (self.value) {
                self.root.width += 480 + 32;
            } else {
                self.root.width -= 480 + 32;
            }
        })
    ]);
    
    dg.AddContent([
        (new EmuRenderSurface(tabs.x + tabs.width + 32, EMU_BASE, 480, 480, function(mx, my) {
            // draw
            self.minicam.Apply();
            
            draw_sprite_tiled(spr_emu_checker, 0, 0, 0);
            
            var tex = self.GetSibling("TAB GROUP").GetActiveTab().GetChild("TEX LIST").GetSelectedItem();
            if (!tex) return;
            
            var sw = sprite_get_width(tex.picture);
            var sh = sprite_get_height(tex.picture);
            
            draw_cutout(0, 0, sw, sh, c_black, 0.5);
            
            var shortest_dimension = min(1, self.width / sw, self.height / sh);
            draw_sprite_ext(tex.picture, 0, 0, 0, shortest_dimension, shortest_dimension, 0, c_white, 1);
            
            if (self.GetSibling("VIEW UVS").value && self.GetSibling("TAB GROUP").GetActiveTab().identifier != "TAB PALETTE") {
                var ww = shortest_dimension * sw;
                var hh = shortest_dimension * sh;
                
                var highlighted = Stuff.mesh.GetAllHighlightedSubmeshes();
                shader_set(shd_texture_mapping);
                matrix_set(matrix_world, matrix_build(0, 0, 0, 0, 0, 0, ww, hh, shortest_dimension));
                wireframe_enable(1, 10000, c_aqua, 2);
                for (var i = 0, n = array_length(highlighted); i < n; i++) {
                    vertex_submit(highlighted[i].vbuffer, pr_trianglelist, -1);
                }
                wireframe_disable();
                matrix_set(matrix_world, matrix_build_identity());
                shader_reset();
            }
            
            self.minicam.ApplyDefault();
            editor_gui_button(spr_camera_icons, 2, 16, self.height - 48, 0, 0, null, function() {
                self.minicam.Reset();
            }, "Reset Camera", mx, my);
        }, function(mx, my) {
            // step
            self.minicam.Update(mx, my, 0, 0, self.width - 1, self.height - 1);
        }, function() {
            // create
            self.minicam = new DragoMinicam(self.width / 2, self.height / 2, self.width, self.height);
        }))
            .SetEnabled(false)
            .SetID("PREVIEW"),
        (new EmuCheckbox(tabs.x + tabs.width + 32, EMU_AUTO, ew / 2, eh, "View UVs?", true, emu_null))
            .SetEnabled(false)
            .SetID("VIEW UVS"),
        (new EmuButton(tabs.x + tabs.width + 32 + ew / 2, EMU_INLINE, ew / 2, eh, "Flip U", function() {
            var highlighted = Stuff.mesh.GetAllHighlightedSubmeshes();
            for (var i = 0, n = array_length(highlighted); i < n; i++) {
                var submesh = highlighted[i];
                meshops_flip_tex_u(buffer_get_address(submesh.buffer), buffer_get_size(submesh.buffer));
                submesh.internalSetVertexBuffer();
                if (submesh.reflect_buffer) {
                    meshops_flip_tex_u(buffer_get_address(submesh.reflect_buffer), buffer_get_size(submesh.reflect_buffer));
                    submesh.internalSetReflectVertexBuffer();
                }
            }
        }))
            .SetEnabled(false)
            .SetID("FLIP TEX U"),
        (new EmuButton(tabs.x + tabs.width + 32 + ew, EMU_INLINE, ew / 2, eh, "Flip V", function() {
            var highlighted = Stuff.mesh.GetAllHighlightedSubmeshes();
            for (var i = 0, n = array_length(highlighted); i < n; i++) {
                var submesh = highlighted[i];
                meshops_flip_tex_v(buffer_get_address(submesh.buffer), buffer_get_size(submesh.buffer));
                submesh.internalSetVertexBuffer();
                if (submesh.reflect_buffer) {
                    meshops_flip_tex_v(buffer_get_address(submesh.reflect_buffer), buffer_get_size(submesh.reflect_buffer));
                    submesh.internalSetReflectVertexBuffer();
                }
            }
        }))
            .SetEnabled(false)
            .SetID("FLIP TEX V"),
    ]);
    
    // we really don't want to have to call this code like nine different times
    var texture_list_general = function(x, ew, eh, name, callback_set_texture, callback_get_texture, default_selection, entry_count = 12) {
        var list = new EmuList(x, EMU_AUTO, ew, eh, name, eh, entry_count, function() {
            var new_tex = self.GetSelectedItem() ? self.GetSelectedItem().GUID : NULL;
            var dialog = self.root/*tab*/.root/*tag group*/.root/*dialog*/;
            if (dialog.default_mesh_tex_only) {
                for (var i = 0, n = array_length(dialog.selection); i < n; i++) {
                    var mesh = dialog.list[real(dialog.selection[i])];
                    for (var j = 0, n2 = array_length(mesh.submeshes); j < n2; j++) {
                        self.callback_set_texture(mesh.submeshes[j], new_tex);
                    }
                }
            } else {
                self.callback_set_texture(dialog.GetChild("SUBMESHES").GetSelectedItem(), new_tex);
            }
        });
        list.callback_set_texture = callback_set_texture;
        list.callback_get_texture = callback_get_texture;
        list.SetList(Game.graphics.tilesets)
        list.SetEntryTypes(E_ListEntryTypes.STRUCTS);
        list.SelectNoCallback(default_selection, true);
        list.SetRefresh(function() {
            self.DeselectNoCallback();
            var dialog = self.root/*tab*/.root/*tag group*/.root/*dialog*/;
            if (dialog.default_mesh_tex_only || (dialog.GetChild("SUBMESHES") && !dialog.GetChild("SUBMESHES").GetSelectedItem())) {
                var index = dialog.find_common_tileset_index(dialog.list, dialog.selection, self.callback_get_texture);
                self.SelectNoCallback(index, true);
            } else {
                var index = dialog.find_common_tileset_index_submesh(dialog.GetChild("SUBMESHES").GetSelectedItem(), self.callback_get_texture);
                self.SelectNoCallback(index, true);
            }
        });
        list.SetID("TEX LIST");
        
        return list;
    };
    
    var material_element_generic = function(type, x, y, ew, eh, name, callback_set, callback_get, callback_validate_value, default_value) {
        var element = new type(x, EMU_AUTO, ew, eh, name, default_value, function() {
            var dialog = self.root/*tab*/.root/*tag group*/.root/*dialog*/;
            if (dialog.default_mesh_tex_only) {
                for (var i = 0, n = array_length(dialog.selection); i < n; i++) {
                    var mesh = dialog.list[real(dialog.selection[i])];
                    for (var j = 0, n2 = array_length(mesh.submeshes); j < n2; j++) {
                        self.callback_set(mesh.submeshes[j], self.value);
                    }
                }
            } else {
                self.callback_set(dialog.GetChild("SUBMESHES").GetSelectedItem(), self.value);
            }
        });
        element.callback_set = callback_set;
        element.callback_get = callback_get;
        element.callback_validate_value = callback_validate_value;
        element.SetRefresh(function() {
            var dialog = self.root/*tab*/.root/*tag group*/.root/*dialog*/;
            if (dialog.default_mesh_tex_only || (dialog.GetChild("SUBMESHES") && !dialog.GetChild("SUBMESHES").GetSelectedItem())) {
                var common = dialog.find_common_value(dialog.list, dialog.selection, self.callback_get);
                common = self.callback_validate_value(common);
                self.SetValue(common);
            } else {
                var common = dialog.find_common_value_submesh(dialog.GetChild("SUBMESHES").GetSelectedItem(), self.callback_get);
                common = self.callback_validate_value(common);
                self.SetValue(common);
            }
        });
        
        return element;
    };
    
    tab_base.AddContent([
        texture_list_general(col1, ew, eh, "Textures:", function(submesh, tex) { submesh.tex_base = tex; }, function(submesh) { return submesh.tex_base; }, id_base, 10),
        (material_element_generic(EmuColorPicker, col1, EMU_AUTO, ew, eh, "Diffuse color:", function(submesh, value) {
            submesh.col_diffuse = value & 0x00ffffff;
            submesh.alpha = (value >> 24) / 0xff;
        }, function(submesh) {
            return submesh.col_diffuse | (floor(submesh.alpha * 0xff) << 24);
        }, function(value) {
            return (value == -1) ? 0xffffffff : value;
        }, common_diffuse_color))
            .SetActiveShade(0)
            .SetAlphaUsed(true)
            .SetID("DIFFUSE COLOR"),
        (new EmuButton(col1, EMU_AUTO, ew / 2, eh, "Bake Diffuse Color", function() {
            var dialog = self.root/*tab*/.root/*tag group*/.root/*dialog*/;
            if (dialog.default_mesh_tex_only) {
                for (var i = 0, n = array_length(dialog.selection); i < n; i++) {
                    dialog.list[real(dialog.selection[i])].BakeDiffuseColor();
                }
            } else {
                dialog.GetChild("SUBMESHES").GetSelectedItem().BakeDiffuseColor();
            }
            self.GetSibling("DIFFUSE COLOR").SetValue(0xffffffff);
        }))
            .SetTooltip("Bake the material's diffuse color into the submesh's vertex color."),
        (new EmuButton(col1 + ew / 2, EMU_INLINE, ew / 2, eh, "Reset Vertex Color", function() {
            var dialog = self.root/*tab*/.root/*tag group*/.root/*dialog*/;
            if (dialog.default_mesh_tex_only) {
                for (var i = 0, n = array_length(dialog.selection); i < n; i++) {
                    dialog.list[real(dialog.selection[i])].ResetVertexColor();
                }
            } else {
                dialog.GetChild("SUBMESHES").GetSelectedItem().ResetVertexColor();
            }
            self.GetSibling("DIFFUSE COLOR").SetValue(0xffffffff);
        }))
            .SetTooltip("Reset the vertex color to white with 100% transparency.")
    ]);
    
    tab_palette.AddContent([
        texture_list_general(col1, ew, eh, "Palette:", function(submesh, tex) {
            submesh.tex_palette = tex;
        }, function(submesh) {
            return submesh.tex_palette;
        }, id_palette),
        new EmuInput(col1, EMU_AUTO, ew, eh, "Palette index:", "-1", "palette index (-1 for default value)", 4, E_InputTypes.INT, function() {
            var highlighted = Stuff.mesh.GetAllHighlightedSubmeshes();
            for (var i = 0, n = array_length(highlighted); i < n; i++) {
                var submesh = highlighted[i];
                submesh.tex_palette_index = real(self.value);
            }
        })
    ]);
    tab_normal.AddContent(texture_list_general(col1, ew, eh, "Normal map:", function(submesh, tex) { submesh.tex_normal = tex; }, function(submesh) { return submesh.tex_normal; }, id_normal));
    tab_specular_color.AddContent(texture_list_general(col1, ew, eh, "Specular color:", function(submesh, tex) { submesh.tex_specular_color = tex; }, function(submesh) { return submesh.tex_specular_color; }, id_specular_color));
    tab_specular.AddContent(texture_list_general(col1, ew, eh, "Specular highlight map:", function(submesh, tex) { submesh.tex_specular_highlight = tex; }, function(submesh) { return submesh.tex_specular_highlight; }, id_specular_highlight));
    
    if (dg.GetChild("SUBMESHES")) {
        dg.GetChild("SUBMESHES").Select(0);
    }
    
    return dg.AddDefaultCloseButton("Close", function() {
        Stuff.mesh.ClearHighlightedSubmeshes();
        self.root.Dispose();
    }).SetCallback(function() {
        Stuff.mesh.ClearHighlightedSubmeshes();
        self.Close();
    });
}