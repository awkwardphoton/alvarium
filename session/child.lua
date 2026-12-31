-- A child's Hyprland session: Kids Space full screen and nothing else.
-- Started for a child's account by scripts/alvarium-session, from
-- /opt/alvarium. There are no Super shortcuts, so there is
-- nowhere else to go; leaving Kids Space (behind the parent gate) ends the
-- session and returns to the login screen.

hl.monitor({
    output   = "",
    mode     = "preferred",
    position = "auto",
    scale    = 1,
})
hl.monitor({
    output   = "HDMI-A-1",
    mode     = "1920x1080@74.97",
    position = "auto",
    scale    = 1,
})

hl.config({
    input = {
        kb_layout = "us",
    },
    general = {
        gaps_in     = 0,
        gaps_out    = 0,
        border_size = 0,
    },
    decoration = {
        rounding = 0,
    },
    misc = {
        disable_hyprland_logo    = true,
        disable_splash_rendering = true,
    },
})

hl.on("hyprland.start", function ()
    hl.exec_cmd("/opt/alvarium/scripts/kids-session")
end)

-- Volume and brightness keys still work; nothing else is bound.
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),      { locked = true, repeating = true })
hl.bind("XF86AudioMute",        hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),     { locked = true, repeating = true })
hl.bind("XF86MonBrightnessUp",  hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%+"),                  { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown",hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%-"),                  { locked = true, repeating = true })
