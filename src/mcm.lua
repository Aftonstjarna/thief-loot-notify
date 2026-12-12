if mcm_registry and mcm_registry.register then
    mcm_registry.register({
        id = "loot_notify",
        title = "Loot Notification",
        subtitle = "HUD pickup feed above the equipped weapon when Auto Equip is off",
        items = {
            { type = "header", label = "Notification Behavior (cam_user.cfg)" },
            {
                type = "bool",
                var = "ln_enabled",
                label = "Enable Loot Notification",
                default = 1,
                desc = "Show picked-up loot, weapons, keys, and items above the equipped weapon when Auto Equip is disabled."
            },
            {
                type = "bool",
                var = "ln_always_show",
                label = "Show Even When Auto Equip Is On",
                default = 0,
                desc = "Also show pickup notifications when Auto Equip is enabled."
            },
            {
                type = "bool",
                var = "ln_show_value",
                label = "Show Loot Value",
                default = 1,
                desc = "Append the loot value in parentheses (for example, + Goblet (25 Gold))."
            },
            {
                type = "int",
                var = "ln_duration",
                label = "Notification Duration",
                default = 3000,
                min = 500,
                max = 10000,
                step = 250,
                suffix = " ms",
                desc = "How long each pickup line remains visible above the equipped weapon."
            },
            {
                type = "int",
                var = "ln_max_lines",
                label = "Max Visible Lines",
                default = 4,
                min = 1,
                max = 8,
                step = 1,
                desc = "Maximum number of stacked pickup lines shown above the equipped weapon at once."
            },

            { type = "header", label = "Placement & Preview (cam_user.cfg)" },
            {
                type = "enum",
                var = "ln_position",
                label = "Screen Position",
                default = 0,
                options = {
                    { 0, "Above Weapon" },
                    { 1, "Above Item" },
                    { 2, "Above Lightgem" },
                    { 3, "Top-Left" },
                    { 4, "Top-Center" },
                    { 5, "Top-Right" },
                    { 6, "Split by Slot" }
                },
                desc = "Where on the screen pickup notifications appear. Split by Slot shows weapons on the left and loot/tools on the right."
            },
            {
                type = "bool",
                var = "ln_preview",
                label = "Always Show (Preview)",
                default = 0,
                desc = "Show sample lines at the selected screen position (both left and right in Split by Slot) so you can tune alignment."
            },
            {
                type = "int",
                var = "ln_offset_x",
                label = "Horizontal Offset",
                default = 0,
                min = -200,
                max = 200,
                step = 1,
                suffix = " px",
                desc = "Horizontal pixel offset from the selected screen position."
            },
            {
                type = "int",
                var = "ln_offset_y",
                label = "Vertical Offset",
                default = 0,
                min = -200,
                max = 200,
                step = 1,
                suffix = " px",
                desc = "Vertical pixel offset from the selected screen position (negative moves higher)."
            }
        }
    })
end
