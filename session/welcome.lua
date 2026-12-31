-- First login on an account nobody has set up yet: the Welcome screen asks
-- whether it's for a grown-up or a child, then the session ends and
-- scripts/alvarium-session starts the right one.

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
    hl.exec_cmd("/opt/alvarium/scripts/alvarium-welcome")
end)
