-- Alvarium title bars. Loaded from hyprland.lua after hyprbars is enabled.
-- Keep plugin options guarded so Hyprland also works without the plugin.
if not hl.plugin or not hl.plugin.hyprbars then
    return
end

local theme = dofile((ALVARIUM_ROOT or (os.getenv("HOME") .. "/.config/alvarium")) .. "/hypr/titlebar-colors.lua")


-- Apps that provide their own title bar.
hl.window_rule({
    name = "chatgpt-native-titlebar",
    match = { class = "^[Cc][Hh][Aa][Tt][Gg][Pp][Tt]$" },
    ["hyprbars:no_bar"] = true,
    rounding = 16,
})

hl.config({
    plugin = {
        hyprbars = {
            enabled = true,
            bar_height = 32,
            bar_rounding = hl.plugin.hyprbars.has_custom_rounding and 16 or nil, -- Units.large
            bar_color = theme.surface_container,
            col = { text = theme.on_surface },
            bar_text_font = "Google Sans",
            bar_text_size = 13,
            bar_text_weight = "medium",
            bar_text_align = "left",
            bar_padding = 16,
            bar_button_padding = 8,
            bar_buttons_alignment = "right",
            -- The window has square corners; including the bar in its shadow
            -- would draw a square shadow behind our rounded top corners.
            bar_part_of_window = false,
            bar_precedence_over_border = true,
            bar_blur = false,
            icon_on_hover = false,
            on_double_click = [[hyprctl dispatch 'hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" })']],
        },
    },
})

-- Hyprbars adds buttons from right to left.
hl.plugin.hyprbars.add_button({
    bg_color = theme.surface_container_highest,
    fg_color = theme.on_surface,
    size = 20,
    icon = "×",
    action = "hyprctl dispatch 'hl.dsp.window.close()'",
})
hl.plugin.hyprbars.add_button({
    bg_color = theme.surface_container_highest,
    fg_color = theme.on_surface,
    size = 20,
    icon = "□",
    action = [[hyprctl dispatch 'hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" })']],
})
