function dialog_create_manager_graphics() {
    var dialog = new EmuDialog(1408, 760, "Graphics");
    dialog.graphics_prefix = PREFIX_GRAPHIC_TILESET;
    dialog.graphics_list = Game.graphics.tilesets;
    var element_width = 320;
    var element_height = 32;
    
    var col1 = 32;
    var col2 = 384;
    var col3 = 736;
    
    static mark_used = function(array) {
        array_foreach(array, function(graphic) {
            graphic.flag_unused = false;
        });
    };
    
    mark_used(Game.graphics.tilesets);
    mark_used(Game.graphics.overworlds);
    mark_used(Game.graphics.battlers);
    mark_used(Game.graphics.ui);
    mark_used(Game.graphics.skybox);
    mark_used(Game.graphics.particles);
    mark_used(Game.graphics.etc);
    
    if (!IS_MESH_MODE) {
        dialog.AddContent([
            (new EmuRadioArray(col1, EMU_AUTO, element_width, element_height, "Type:", 0, function() {
                switch (self.value) {
                    case 0: self.root.graphics_list = Game.graphics.tilesets; self.root.graphics_prefix = PREFIX_GRAPHIC_TILESET; break;
                    case 1: self.root.graphics_list = Game.graphics.overworlds; self.root.graphics_prefix = PREFIX_GRAPHIC_OVERWORLD; break;
                    case 2: self.root.graphics_list = Game.graphics.battlers; self.root.graphics_prefix = PREFIX_GRAPHIC_BATTLER; break;
                    case 3: self.root.graphics_list = Game.graphics.ui; self.root.graphics_prefix = PREFIX_GRAPHIC_UI; break;
                    case 4: self.root.graphics_list = Game.graphics.skybox; self.root.graphics_prefix = PREFIX_GRAPHIC_SKYBOX; break;
                    case 5: self.root.graphics_list = Game.graphics.particles; self.root.graphics_prefix = PREFIX_GRAPHIC_PARTICLE; break;
                    case 6: self.root.graphics_list = Game.graphics.etc; self.root.graphics_prefix = PREFIX_GRAPHIC_ETC; break;
                }
                self.GetSibling("LIST").Deselect().SetList(self.root.graphics_list);
                self.root.Refresh({ list: self.root.graphics_list, index: -1 });
            }))
                .AddOptions(["Tilesets", "Overworlds", "Battlers", "UI", "Skyboxes", "Particles", "Misc"])
                .SetColumns(4, 160)
                .SetTooltip("Choose from the various categories of imges")
                .SetID("TYPE")
        ]);
    }
    
    dialog.AddContent([
        (new EmuList(col1, EMU_AUTO, element_width, element_height, "Images:", element_height, !IS_MESH_MODE ? 14 : 18, function() {
            if (self.root) {
                self.root.Refresh({ list: self.entries, index: self.GetSelection() });
            }
        }))
            .SetCallbackMiddle(function() {
                var t0 = get_timer();
                var texture_list = self.root.graphics_list;
                var indices = self.GetAllSelectedIndices();
                var selected_textures = array_create(array_length(indices));
                for (var i = 0, n = array_length(indices); i < n; i++) {
                    selected_textures[i] = texture_list[indices[i]];
                }
                array_sort_name(texture_list);
                self.ClearSelection();
                for (var i = 0, n = array_length(indices); i < n; i++) {
                    self.Select(array_get_index(texture_list, selected_textures[i]));
                }
                var t1 = get_timer();
                show_debug_message($"Sorting took {(t1 - t0) / 1000} ms");
            })
            .SetListColors(function(index) {
                var graphic = self.root.graphics_list[index];
                if (graphic.flag_unused) return c_red;
                return graphic.texture_exclude ? c_gray : EMU_COLOR_TEXT;
            })
            .SetNumbered(true)
            .SetList(Game.graphics.tilesets)
            .SetEntryTypes(E_ListEntryTypes.STRUCTS)
            .SetTooltip("All of the images of the selected type")
            .SetID("LIST"),
        new EmuButton(col1, EMU_AUTO, element_width / 2, element_height, "Identify Unused", function() {
            // I think there are other pieces of data that may reference textures,
            // but these are likely to be the most important
            
            static mark_unused = function(data, array) {
                for (var i = 0, n = array_length(array); i < n; i++) {
                    var graphic = array[i];
                    graphic.flag_unused = false;
                    data[$ graphic.GUID] = false;
                }
            };
            
            var states = { };
            mark_unused(states, Game.graphics.tilesets);
            mark_unused(states, Game.graphics.overworlds);
            mark_unused(states, Game.graphics.battlers);
            mark_unused(states, Game.graphics.ui);
            mark_unused(states, Game.graphics.skybox);
            mark_unused(states, Game.graphics.particles);
            mark_unused(states, Game.graphics.etc);
            
            for (var i = 0, n = array_length(Game.meshes); i < n; i++) {
                var mesh = Game.meshes[i];
                for (var j = 0, n2 = array_length(mesh.submeshes); j < n2; j++) {
                    var submesh = mesh.submeshes[j];
                    if (submesh.tex_base != NULL) states[$ submesh.tex_base] = true;
                    if (submesh.tex_normal != NULL) states[$ submesh.tex_normal] = true;
                    if (submesh.tex_specular_color != NULL) states[$ submesh.tex_specular_color] = true;
                    if (submesh.tex_specular_highlight != NULL) states[$ submesh.tex_specular_highlight] = true;
                    if (submesh.tex_palette != NULL) states[$ submesh.tex_palette] = true;
                }
            }
            
            var keys = struct_get_names(states);
            for (var i = 0, n = array_length(keys); i < n; i++) {
                if (!states[$ keys[i]]) {
                    guid_get(keys[i]).flag_unused = true;
                }
            }
        })
            .SetID("MARK UNUSED"),
        new EmuButton(col1 + element_width / 2, EMU_INLINE, element_width / 2, element_height, "Identify Using", function() {
            if (!self.GetSibling("LIST").GetSelectedItem()) return;
            
            var image = self.GetSibling("LIST").GetSelectedItem().GUID;
            
            // we also have sprite_get_using_as_texture, which will get a list
            // of all of the submeshes that use the texture instead of setting
            // the "used" flag
            for (var i = 0, n = array_length(Game.meshes); i < n; i++) {
                var mesh = Game.meshes[i];
                mesh.flag_unused = false;
                for (var j = 0, n2 = array_length(mesh.submeshes); j < n2; j++) {
                    var submesh = mesh.submeshes[j];
                    if (submesh.tex_base == image || submesh.tex_normal == image || submesh.tex_specular_color == image || submesh.tex_specular_highlight == image || submesh.tex_palette == image) {
                        mesh.flag_unused = true;
                        break;
                    }
                }
            }
        }),
        new EmuButton(col1, EMU_AUTO, element_width, element_height, "Purge", function() {
            self.GetSibling("MARK UNUSED").callback();
            
            static purge = function(array) {
                var n = 0;
                for (var i = array_length(array) - 1; i >= 0; i--) {
                    if (array[i].flag_unused) {
                        array[i].Destroy();
                        array_delete(array, i, 1);
                        n++;
                    }
                }
                return n;
            };
            
            var n = 0;
            n += purge(Game.graphics.tilesets);
            n += purge(Game.graphics.overworlds);
            n += purge(Game.graphics.battlers);
            n += purge(Game.graphics.ui);
            n += purge(Game.graphics.skybox);
            n += purge(Game.graphics.particles);
            n += purge(Game.graphics.etc);
            
            if (n > 0) {
                self.GetSibling("LIST").Deselect();
                self.root.Refresh({ list: self.root.graphics_list, index: self.GetSibling("LIST").GetSelection() });
            }
        }),
        (new EmuButton(col2, EMU_BASE, element_width, element_height, "Add Image", function() {
            var fn = get_open_filename_image();
            if (file_exists(fn)) {
                if (self.root.graphics_list == Game.graphics.tilesets) {
                    tileset_create(fn);
                } else {
                    graphics_add_generic(fn, self.root.graphics_prefix, self.root.graphics_list, undefined, false);
                }
                self.GetSibling("LIST").Deselect().Select(array_length(self.root.graphics_list) - 1);
                self.root.Refresh({ list: self.root.graphics_list, index: self.GetSibling("LIST").GetSelection() });
            }
        }))
            .SetTooltip("Add an image")
            .SetID("ADD"),
        (new EmuButton(col2, EMU_AUTO, element_width / 2, element_height, "Delete Image", function() {
            var image = self.GetSibling("LIST").GetSelectedItem();
            self.GetSibling("LIST").Deselect();
            array_delete(self.root.graphics_list, array_get_index(self.root.graphics_list, image), 1);
            image.Destroy();
            self.root.Refresh({ list: self.root.graphics_list, index: self.GetSibling("LIST").GetSelection() });
        }))
            .SetRefresh(function(data) {
                self.SetInteractive(data.index != -1);
            })
            .SetInteractive(false)
            .SetTooltip("Delete the image; any references to it elsewhere will become null and you'll probably see a lot of magenta")
            .SetID("DELETE"),
        (new EmuButton(col2 + element_width / 2, EMU_INLINE, element_width / 2, element_height, "Export Image", function() {
            try {
                var image = self.GetSibling("LIST").GetSelectedItem();
                var fn = get_save_filename_image(image.name + ".png");
                sprite_save(image.picture, 0, fn);
            } catch (e) {
                wtf("Could not save the image: " + e.message);
            }
        }))
            .SetRefresh(function(data) {
                self.SetInteractive(data.index != -1);
            })
            .SetInteractive(false)
            .SetTooltip("Save the image to a file")
            .SetID("EXPORT"),
        (new EmuButton(col2, EMU_AUTO, element_width / 2, element_height, "Reload Image", function() {
            self.GetSibling("LIST").GetSelectedItem().Reload();
            self.root.Refresh({ list: self.root.graphics_list, index: self.GetSibling("LIST").GetSelection() });
        }))
            .SetRefresh(function(data) {
                self.SetInteractive(data.index != -1);
            })
            .SetInteractive(false)
            .SetTooltip("Automatically reload the image from its source file (if it exists on the disk)")
            .SetID("RELOAD"),
        (new EmuButton(col2 + element_width / 2, EMU_INLINE, element_width / 2, element_height, "Change Image", function() {
            var image = self.GetSibling("LIST").GetSelectedItem();
            var fn = get_open_filename_image();
            if (file_exists(fn)) {
                image.source_filename = fn;
                sprite_delete(image.picture);
                image.picture = sprite_add(fn, 0, false, false, 0, 0);
                image.width = sprite_get_width(image.picture);
                image.height = sprite_get_height(image.picture);
                data_image_force_power_two(image);
                data_image_npc_frames(image);
            }
            self.root.Refresh({ list: self.root.graphics_list, index: self.GetSibling("LIST").GetSelection() });
        }))
            .SetRefresh(function(data) {
                self.SetInteractive(data.index != -1);
            })
            .SetInteractive(false)
            .SetTooltip("Replace the image")
            .SetID("CHANGE"),
        (new EmuButton(col2, EMU_AUTO, element_width / 2, element_height, "Remove BG Color", function() {
            var image = self.GetSibling("LIST").GetSelectedItem();
            image.picture = sprite_remove_transparent_color(image.picture);
        }))
            .SetRefresh(function(data) {
                self.SetInteractive(data.index != -1);
            })
            .SetInteractive(false)
            .SetTooltip("Remove the transparent background color from the image, that being defined as the color of the pixel in the bottom-right corner")
            .SetID("BACKGROUND"),
        (new EmuButton(col2 + element_width / 2, EMU_INLINE, element_width / 2, element_height, "Set BG Color", function() {
            var image = self.GetSibling("LIST").GetSelectedItem();
            image.picture = sprite_set_transparent_color(image.picture);
        }))
            .SetRefresh(function(data) {
                self.SetInteractive(data.index != -1);
            })
            .SetInteractive(false)
            .SetTooltip("Set the color of all transparent pixels in the image.")
            .SetID("SET BACKGROUND"),
        (new EmuInput(col2, EMU_AUTO, element_width, element_height, "Resize:", "1.0", "proportionally", 4, E_InputTypes.REAL, function() {
            var scale = real(self.value);
            var image = self.GetSibling("LIST").GetSelectedItem();
            image.Resize(image.width * scale, image.height * scale);
            self.root.Refresh({ list: self.root.graphics_list, index: self.GetSibling("LIST").GetSelection() });
        }))
            .SetRefresh(function(data) {
                self.SetInteractive(data.index != -1);
            })
            .SetInteractive(false)
            .SetRealNumberBounds(0.125, 8)
            .SetRequireConfirm(true)
            .SetID("RESIZE"),
        (new EmuInput(col2, EMU_AUTO, element_width, element_height, "Name:", "", "image name", VISIBLE_NAME_LENGTH, E_InputTypes.STRING, function() {
            self.GetSibling("LIST").GetSelectedItem().name = self.value;
        }))
            .SetRefresh(function(data) {
                self.SetInteractive(data.index != -1);
                if (data.index == -1) return;
                self.SetValue(data.list[data.index].name);
            })
            .SetInteractive(false)
            .SetTooltip("The name of the asset visible in the editor (and/or player)")
            .SetID("NAME")
    ]);
    
    if (IS_DEFAULT_MODE) {
        dialog.AddContent([
            (new EmuInput(col2, EMU_AUTO, element_width, element_height, "Internal name:", "", "image internal name", INTERNAL_NAME_LENGTH, E_InputTypes.LETTERSDIGITS, function() {
                var image = self.GetSibling("LIST").GetSelectedItem();
                var already = internal_name_get(self.value);
                if (!already || already == image) {
                    internal_name_remove(image.internal_name);
                    internal_name_set(image, self.value);
                }
            }))
                .SetRefresh(function(data) {
                    self.SetInteractive(data.index != -1);
                    if (data.index == -1) return;
                    self.SetValue(data.list[data.index].internal_name);
                })
                .SetTooltip("The unique internal name that the game can use to identify this asset")
                .SetID("INTERNAL NAME"),
        ]);
    }

    dialog.AddContent([
        new EmuText(col2, EMU_AUTO, element_width, 24, "Source file:"),
        (new EmuText(col2, EMU_AUTO, element_width, 24, "[c_orange]<no path saved>"))
            .SetRefresh(function(data) {
                if (data.index == -1) return;
                var abb = filename_abbreviated(data.list[data.index].source_filename, self.width - self.offset);
                if (abb == "") abb = "<no path saved>";
                if (!file_exists(data.list[data.index].source_filename)) abb = "[c_orange]" + abb;
                self.SetValue(abb);
            })
            .SetTextUpdate(undefined)
            .SetID("SOURCE FILE"),
        (new EmuText(col2, EMU_AUTO, element_width, element_height, "Dimensions: N/A"))
            .SetRefresh(function(data) {
                self.SetInteractive(data.index != -1);
                if (data.index == -1) {
                    self.text = "Dimensions: N/A";
                } else {
                    var image = data.list[data.index];
                    self.text = "Dimensions: " + string(image.width) + " x " + string(image.height);
                    
                    self.text += $" ({max(1, floor(image.width * image.height * 4 / 1024))} kb)";
                    
                    if (image.width != sprite_get_width(image.picture) || image.height != sprite_get_height(image.picture)) {
                        self.text += " (" + string(sprite_get_width(image.picture)) + " x " + string(sprite_get_height(image.picture)) + ")";
                        
                        self.text += $" - {max(1, floor(sprite_get_width(image.picture) * sprite_get_height(image.picture) * 4 / 1024))} kb";
                    }
                }
            }),
        (new EmuButton(col2, EMU_AUTO, element_width / 2, element_height, "Crop", function() {
            var image = self.GetSibling("LIST").GetSelectedItem();
            // @todo impelment a cutoff value
            var dim = sprite_get_cropped_dimensions(image.picture, 0, 127);
            // @todo implement a value to round to?
            var round_to = 16;
            image.width = round_ext(dim.x, round_to);
            image.height = round_ext(dim.y, round_to);
            image.picture = sprite_crop(image.picture, 0, 0, image.width, image.height);
            data_image_npc_frames(image);
            self.root.Refresh({ list: self.root.graphics_list, index: self.GetSibling("LIST").GetSelection() });
        }))
            .SetRefresh(function(data) {
                self.SetInteractive(data.index != -1);
                if (data.index == -1) return;
            })
            .SetTooltip("Crop the whitespace around the border of this image")
            .SetInteractive(false)
            .SetID("CROP"),
        (new EmuButton(col2 + element_width / 2, EMU_INLINE, element_width / 2, element_height, "Uncrop", function() {
            var image = self.GetSibling("LIST").GetSelectedItem();
            image.width = sprite_get_width(image.picture);
            image.height = sprite_get_height(image.picture);
            data_image_npc_frames(image);
            self.root.Refresh({ list: self.root.graphics_list, index: self.GetSibling("LIST").GetSelection() });
        }))
            .SetRefresh(function(data) {
                self.SetInteractive(data.index != -1);
                if (data.index == -1) return;
            })
            .SetTooltip("Restore the image to its uncropped size")
            .SetInteractive(false)
            .SetID("UNCROP"),
        /*(new EmuInput(col2, EMU_AUTO, element_width, element_height, "X Frames:", "1", "horizontal frames", 3, E_InputTypes.INT, function() {
            var image = self.GetSibling("LIST").GetSelectedItem();
            image.hframes = real(self.value);
            data_image_npc_frames(image);
        }))
            .SetRefresh(function(data) {
                self.SetInteractive(data.index != -1);
                if (data.index == -1) return;
                self.SetValue(data.list[data.index].hframes);
            })
            .SetInteractive(false)
            .SetTooltip("The number of horizontal frames stored in this image")
            .SetID("X FRAMES"),
        (new EmuInput(col2, EMU_AUTO, element_width, element_height, "Y Frames:", "1", "vertical frames", 3, E_InputTypes.INT, function() {
            var image = self.GetSibling("LIST").GetSelectedItem();
            image.vframes = real(self.value);
        }))
            .SetRefresh(function(data) {
                self.SetInteractive(data.index != -1);
                if (data.index == -1) return;
                self.SetValue(data.list[data.index].vframes);
            })
            .SetInteractive(false)
            .SetTooltip("Most of the time this is going to be either 1 or 4.")
            .SetID("Y FRAMES"),
        (new EmuInput(col2, EMU_AUTO, element_width, element_height, "Speed:", "1", "animation speed", 3, E_InputTypes.REAL, function() {
            self.GetSibling("LIST").GetSelectedItem().aspeed = real(self.value);
        }))
            .SetRefresh(function(data) {
                self.SetInteractive(data.index != -1);
                if (data.index == -1) return;
                self.SetValue(data.list[data.index].aspeed);
            })
            .SetInteractive(false)
            .SetTooltip("This should be frames per second, although like everything else this depends largely on how you plan on using it.")
            .SetID("SPEED"),
        (new EmuCheckbox(col2, EMU_AUTO, element_width, element_height, "Exclude from texture page?", false, function() {
            self.GetSibling("LIST").GetSelectedItem().texture_exclude = self.value;
        }))
            .SetRefresh(function(data) {
                self.SetInteractive(data.index != -1);
                if (data.index == -1) return;
                self.SetValue(data.list[data.index].texture_exclude);
            })
            .SetInteractive(false)
            .SetTooltip("For optimization purposes the game may attempt to pack related sprites onto a single texture. In some cases you may wish for that to not happen.")
            .SetID("EXCLUDE"),*/
        (new EmuButton(col2, EMU_AUTO, element_width, element_height, "Set Alpha", function() {
            var dialog = new EmuDialog(480, 288, "Set Alpha");
            var col1 = 32;
            dialog.AddContent([
                new EmuText(col1, EMU_AUTO, 400, 64, "Set the alpha of every pixel to a fixed value? [c_yellow]This will overwrite the alpha of individual pixels!"),
                new EmuText(col1, EMU_AUTO, 400, 64, "Value: 100%")
                    .SetID("LABEL"),
                new EmuProgressBar(col1, EMU_AUTO, 400, 32, 8, 0, 1, true, 1, function() {
                    self.GetSibling("LABEL").text = $"Value: {round(self.value * 100)}%";
                })
                    .SetID("VALUE")
            ]);
            dialog.AddDefaultConfirmCancelButtons("Yes", function() {
                var image = self.root.image;
                var new_sprite = spriteops_set_alpha(image.picture, 0, self.GetSibling("VALUE").value);
                sprite_delete(image.picture);
                image.picture = new_sprite;
            }, "No", emu_dialog_close_auto);
            dialog.image = self.GetSibling("LIST").GetSelectedItem();
            //spriteops_set_alpha
        }))
            .SetRefresh(function(data) {
                self.SetInteractive(data.index != -1);
            })
            .SetID("SET ALPHA"),
        (new EmuButton(col2, EMU_AUTO, element_width, element_height, "Rearrange", function() {
            // dont @ me
            (sprite_dialog_rearrange(self.GetSibling("LIST").GetSelectedItem())).root = self.root;
        }))
            .SetRefresh(function(data) {
                self.SetInteractive(data.index != -1);
            })
            .SetID("REARRANGE"),
        (new EmuRenderSurface(col3, EMU_BASE, 640, 640, function(mx, my) {
            self.minicam.Apply();
            
            draw_clear(EMU_COLOR_BACK);
            var image = self.GetSibling("LIST").GetSelectedItem();
            if (image) {
                draw_sprite_tiled(spr_emu_checker, 0, 0, 0);
                draw_sprite(image.picture, 0, 0, 0);
                var hspacing = image.width / image.hframes;
                var vspacing = image.height / image.vframes;
                // if you ever do anything with all this stuff again re-enable this maybe
                for (var i = 0; i < image.hframes; i++) {
                    //draw_line_colour(hspacing * i, 0, hspacing * i, image.height - 1, c_red, c_red);
                }
                for (var i = 0; i < image.vframes; i++) {
                    //draw_line_colour(0, vspacing * i, image.width - 1, vspacing * i, c_red, c_red);
                }
                //draw_rectangle_colour(1, 1, image.width - 1, image.height - 1, c_blue, c_blue, c_blue, c_blue, true);
                
                draw_cutout(0, 0, image.width, image.height, c_black, 0.5);
            }
            
            self.minicam.ApplyDefault();
            editor_gui_button(spr_camera_icons, 2, 16, self.height - 48, 0, 0, null, function() {
                self.minicam.Reset();
            }, "Reset camera",  mx, my);
        }, function(mx, my) {
            // step
            self.minicam.Update(mx, my, 0, 0, self.width - 1, self.height - 1);
        }, function() {
            // create
            self.minicam = new DragoMinicam(self.width / 2, self.height / 2, self.width, self.height);
        }))
            .SetID("PREVIEW"),
        new EmuFileDropperListener(function(files) {
            files = self.Filter(files, [".png", ".jpeg", ".jpg", ".jpe", ".bmp"]);
            if (self.root.graphics_list == Game.graphics.tilesets) {
                for (var i = 0, n = array_length(files); i < n; i++) {
                    tileset_create(files[i]);
                }
            } else {
                for (var i = 0, n = array_length(files); i < n; i++) {
                    graphics_add_generic(files[i], self.root.graphics_prefix, self.root.graphics_list, undefined, false);
                }
            }
            self.GetSibling("LIST").Deselect().Select(array_length(self.root.graphics_list) - 1);
            self.root.Refresh({ list: self.root.graphics_list, index: self.GetSibling("LIST").GetSelection() });
        }),
    ])
        .AddDefaultCloseButton();
    
    return dialog;
}
