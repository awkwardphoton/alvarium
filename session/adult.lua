-- Alvarium for grown-ups: the Hyprland config for an adult account that has no
-- ~/.config/hypr/hyprland.lua of its own, started by scripts/alvarium-session.
-- Based on the desktop's own config, with Alvarium run from /opt/alvarium.
-- Also the template scripts/install (and the graphical installer) write to
-- ~/.config/hypr/hyprland.lua, with /opt/alvarium replaced by the checkout.

-- Where Alvarium lives; hypr/pip.lua and hypr/titlebars.lua read it.
ALVARIUM_ROOT = "/opt/alvarium"

-- This is an example Hyprland Lua config file.
-- Refer to the wiki for more information.
-- https://wiki.hypr.land/configuring/

-- Please note not all available settings / options are set here.
-- For a full list, see the wiki

-- You can (and should!!) split this configuration into multiple files
-- Create your files separately and then require them like this:
-- require("myColors")


------------------
---- MONITORS ----
------------------

-- See https://wiki.hypr.land/configuring/core/monitors/
hl.monitor({
    output   = "",
    mode     = "preferred",
    position = "auto",
    scale    = 1,
})

-- Highest advertised refresh rate at the Acer VG270's native resolution.
hl.monitor({
    output = "HDMI-A-1",
    mode = "1920x1080@74.97",
    position = "auto",
    scale = 1,
})


---------------------
---- MY PROGRAMS ----
---------------------

-- Set programs that you use
local terminal    = "kitty"
local fileManager = "dolphin"
local menu        = "/opt/alvarium/scripts/app-launcher"


-------------------
---- AUTOSTART ----
-------------------

-- See https://wiki.hypr.land/configuring/core/autostart/

-- Autostart necessary processes (like notifications daemons, status bars, etc.)
-- Or execute your favorite apps at launch like this:
--
 hl.on("hyprland.start", function () 
     hl.exec_cmd("hyprctl setcursor Alvarium-Cursors 24")
     hl.exec_cmd("awww-daemon")
     hl.exec_cmd("/opt/alvarium/scripts/random-wallpaper")
     -- Autostart Quickshell bar on login
     hl.exec_cmd("/usr/bin/quickshell --no-duplicate --daemonize -p /opt/alvarium/shell.qml")
--   hl.exec_cmd(terminal)
--   hl.exec_cmd("nm-applet")
--   hl.exec_cmd("waybar & hyprpaper & firefox")
 end)
-- Autostart awww wallpaper daemon


-------------------------------
---- ENVIRONMENT VARIABLES ----
-------------------------------

-- See https://wiki.hypr.land/configuring/core/environment-variables/

hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")


-----------------------
----- PERMISSIONS -----
-----------------------

-- See https://wiki.hypr.land/configuring/core/advanced-configuration/permissions/
-- Please note permission changes here require a Hyprland restart and are not applied on-the-fly
-- for security reasons

-- hl.config({
--   ecosystem = {
--     enforce_permissions = true,
--   },
-- })

-- hl.permission("/usr/(bin|local/bin)/grim", "screencopy", "allow")
-- hl.permission("/usr/(lib|libexec|lib64)/xdg-desktop-portal-hyprland", "screencopy", "allow")
-- hl.permission("/usr/(bin|local/bin)/hyprpm", "plugin", "allow")


-----------------------
---- LOOK AND FEEL ----
-----------------------

-- Refer to https://wiki.hypr.land/configuring/core/config-options/
hl.config({
    general = {
        gaps_in  = 8,
        gaps_out = 16,

        border_size = 0,

        col = {
            active_border   = "rgba(00000000)",
            inactive_border = "rgba(595959aa)",
        },

        -- Set to true to enable resizing windows by clicking and dragging on borders and gaps
        resize_on_border = true,

        -- Please see https://wiki.hypr.land/configuring/extra/tearing/ before you turn this on
        allow_tearing = false,

        layout = "dwindle",
    },

    decoration = {
        rounding       = 16,
        rounding_power = 2,

        -- Change transparency of focused and unfocused windows
        active_opacity   = 1.0,
        inactive_opacity = 1.0,

        shadow = {
            enabled      = false,
            range        = 4,
            render_power = 3,
            color        = 0xee1a1a1a,
        },

        blur = {
            enabled   = true,
            size      = 3,
            passes    = 1,
            vibrancy  = 0.1696,
        },
    },

    animations = {
        enabled = true,
    },
})

-- Alvarium motion reference: ~/.config/alvarium/Motion.qml (standard profile).
-- Native physical springs use c = 2*zeta*sqrt(k*m), not Motion.qtSpring().
-- Keep the previously requested 25% slowdown; changing this preserves damping.
do
    local durationScale = 1.25
    local reducedMotion = false
    local durationShort3, durationShort4 = 150, 200
    local durationMedium2, durationMedium3 = 300, 350
    local durationLong2, durationExtraLong1, durationShort1 = 500, 700, 50
    local function spring(name, stiffness, ratio)
        local k = stiffness / (durationScale * durationScale)
        hl.curve(name, { type = "spring", mass = 1, stiffness = k,
            dampening = 2 * ratio * math.sqrt(k) })
    end
    spring("springFastSpatial", 1400, 0.9)
    spring("springDefaultSpatial", 700, 0.9)
    spring("springSlowSpatial", 300, 0.9)
    spring("springFastEffects", 3800, 1)
    spring("springDefaultEffects", 1600, 1)
    spring("springSlowEffects", 800, 1)
    hl.curve("easingLinear", { type = "bezier", points = {{0, 0}, {1, 1}} })
    hl.curve("easingDefaultEffects", { type = "bezier", points = {{0.34, 0.80}, {0.34, 1}} })
    -- Hyprland speed is deciseconds. Durations follow Motion.fallback().
    local function animate(leaf, milliseconds, curve, style)
        hl.animation({ leaf = leaf, enabled = not reducedMotion,
            speed = milliseconds * durationScale / 100, spring = curve, style = style })
    end
    hl.animation({ leaf = "global", enabled = false })
    animate("windows", durationLong2, "springDefaultSpatial")
    animate("windowsMove", durationLong2, "springDefaultSpatial")
    animate("windowsIn", durationLong2, "springDefaultSpatial", "popin 87%")
    animate("windowsOut", durationMedium3, "springFastSpatial", "popin 87%")
    animate("fadeIn", durationShort4, "springDefaultEffects")
    animate("fadeOut", durationShort4, "springDefaultEffects")
    animate("fadeSwitch", durationShort3, "springFastEffects")
    animate("fadeDim", durationMedium2, "springSlowEffects")
    -- Material shared-axis X: workspaces slide a fifth of the way while crossfading.
    for _, leaf in ipairs({"workspaces", "workspacesIn", "workspacesOut"}) do
        animate(leaf, durationLong2, "springDefaultSpatial", "slidefade 20%")
    end
    for _, leaf in ipairs({"specialWorkspace", "specialWorkspaceIn", "specialWorkspaceOut"}) do
        animate(leaf, durationLong2, "springDefaultSpatial", "slidevert")
    end
    -- QML owns shell entrances/exits; avoid compositor and QML double motion.
    for _, leaf in ipairs({"layers", "layersIn", "layersOut", "fadeLayers",
            "fadeLayersIn", "fadeLayersOut", "border", "borderangle", "shadowangle",
            "glowangle", "zoomFactor"}) do
        hl.animation({ leaf = leaf, enabled = false })
    end
end

-- Ref https://wiki.hypr.land/configuring/core/rules/workspace-rules/
-- Remove gaps when only one visible tiled window occupies the workspace.
hl.workspace_rule({ workspace = "w[tv1]", gaps_out = 0, gaps_in = 0 })

-- Square corners when a lone tiled window fills the usable screen.
hl.window_rule({
    name = "single-tiled-square-corners",
    match = { float = false, workspace = "w[tv1]" },
    rounding = 0,
})
hl.window_rule({
    name = "fullscreen-square-corners",
    match = { fullscreen = true },
    rounding = 0,
})

-- See https://wiki.hypr.land/configuring/layouts/dwindle-layout/ for more
hl.config({
    dwindle = {
        preserve_split = true, -- You probably want this
    },
})

-- See https://wiki.hypr.land/configuring/layouts/master-layout/ for more
hl.config({
    master = {
        new_status = "master",
    },
})

-- See https://wiki.hypr.land/configuring/layouts/scrolling-layout/ for more
hl.config({
    scrolling = {
        fullscreen_on_one_column = true,
    },
})

----------------
----  MISC  ----
----------------

hl.config({
    misc = {
        force_default_wallpaper = 0,     -- The plain backdrop if no wallpaper is set (-1: the anime mascots)
        disable_hyprland_logo   = false, -- If true disables the random hyprland logo / anime girl background. :(
    },
})


---------------
---- INPUT ----
---------------

hl.config({
    input = {
        kb_layout  = "us",
        kb_variant = "",
        kb_model   = "",
        kb_options = "",
        kb_rules   = "",

        follow_mouse = 1,

        sensitivity = 0, -- -1.0 - 1.0, 0 means no modification.

        touchpad = {
            natural_scroll = false,
        },
    },
})

hl.gesture({
    fingers = 3,
    direction = "horizontal",
    action = "workspace"
})

-- Example per-device config
-- See https://wiki.hypr.land/configuring/core/devices/ for more
hl.device({
    name        = "epic-mouse-v1",
    sensitivity = -0.5,
})


---------------------
---- KEYBINDINGS ----
---------------------

local mainMod = "SUPER" -- Sets "Windows" key as main modifier





-- Example binds, see https://wiki.hypr.land/configuring/core/binds/ for more
hl.bind(mainMod .. " + Q", hl.dsp.exec_cmd(terminal))
local closeWindowBind = hl.bind(mainMod .. " + C", hl.dsp.window.close())
-- closeWindowBind:set_enabled(false)
hl.bind(mainMod .. " + M", hl.dsp.exec_cmd("command -v hyprshutdown >/dev/null 2>&1 && hyprshutdown || hyprctl dispatch 'hl.dsp.exit()'"))
hl.bind(mainMod .. " + E", hl.dsp.exec_cmd(fileManager))
-- Mod+V opens the clipboard history, as on other desktops; floating moves to Mod+Shift+V.
hl.bind(mainMod .. " + V", hl.dsp.exec_cmd("/opt/alvarium/scripts/clipboard-panel"))
hl.bind(mainMod .. " + period", hl.dsp.exec_cmd("/opt/alvarium/scripts/emoji-picker"))
-- Mod+A opens the Alvarium assistant, a chat with the local model.
hl.bind(mainMod .. " + A", hl.dsp.exec_cmd("/opt/alvarium/scripts/assistant"))
-- Mod+G: magic pointer mode on/off. While on, wiggle the pointer to point at something and ask about it.
hl.bind(mainMod .. " + G", hl.dsp.exec_cmd("quickshell ipc -p /opt/alvarium/shell.qml call magic-pointer toggle"))
hl.bind(mainMod .. " + SHIFT + V", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + R", hl.dsp.exec_cmd(menu))
-- Reload Hyprland and the Alvarium Quickshell configuration.
hl.bind(mainMod .. " + SHIFT + R", hl.dsp.exec_cmd("/opt/alvarium/scripts/reload-shell"))
hl.bind(mainMod .. " + L", hl.dsp.exec_cmd("/opt/alvarium/scripts/lock-screen"))
-- Keep awake: stop the screen sleeping or locking until pressed again.
hl.bind(mainMod .. " + SHIFT + A", hl.dsp.exec_cmd("quickshell ipc -p /opt/alvarium/shell.qml call idle toggleKeepAwake"))
-- Open the Alvarium power menu.
hl.bind(mainMod .. " + Escape", hl.dsp.exec_cmd("/opt/alvarium/scripts/power-menu"))
-- Pick a new random wallpaper from ~/Pictures/Wallpapers.
hl.bind(mainMod .. " + SHIFT + W", hl.dsp.exec_cmd("/opt/alvarium/scripts/random-wallpaper"))
-- Show the focused application's ID for custom icon filenames.
hl.bind(mainMod .. " + SHIFT + I", hl.dsp.exec_cmd("/opt/alvarium/scripts/show-app-id"))
hl.bind(mainMod .. " + P", hl.dsp.window.pseudo())
hl.bind(mainMod .. "+ F", hl.dsp.window.fullscreen({ mode = 0 }))
-- Capture all screens, save the screenshot, and copy it to the clipboard
hl.bind("Print", hl.dsp.exec_cmd("/opt/alvarium/scripts/screenshot"))

-- Open the screen capture toolbar (window, region or screen; screenshot or recording)
hl.bind(mainMod .. " + SHIFT + P", hl.dsp.exec_cmd("/opt/alvarium/scripts/capture-toolbar"))
-- Peek at the desktop and its widgets above the windows
hl.bind(mainMod .. " + D", hl.dsp.exec_cmd("/opt/alvarium/scripts/desktop-peek"))
-- Show every desk (workspace) with live window previews
hl.bind(mainMod .. " + Tab", hl.dsp.exec_cmd("/opt/alvarium/scripts/desks-overview"))
hl.bind(mainMod .. " + J", hl.dsp.layout("togglesplit"))    -- dwindle only

-- Move focus with mainMod + arrow keys
hl.bind(mainMod .. " + left",  hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + right", hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + up",    hl.dsp.focus({ direction = "up" }))
hl.bind(mainMod .. " + down",  hl.dsp.focus({ direction = "down" }))

-- Switch workspaces with mainMod + [0-9]
-- Move active window to a workspace with mainMod + SHIFT + [0-9]
for i = 1, 10 do
    local key = i % 10 -- 10 maps to key 0
    hl.bind(mainMod .. " + " .. key,             hl.dsp.focus({ workspace = i}))
    hl.bind(mainMod .. " + SHIFT + " .. key,     hl.dsp.window.move({ workspace = i }))
end

-- Example special workspace (scratchpad)
hl.bind(mainMod .. " + S",         hl.dsp.workspace.toggle_special("magic"))
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.window.move({ workspace = "special:magic" }))

-- Scroll through existing workspaces with mainMod + scroll
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + mouse_up",   hl.dsp.focus({ workspace = "e-1" }))

-- Move/resize windows with mainMod + LMB/RMB and dragging
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Laptop multimedia keys for volume and LCD brightness
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),      { locked = true, repeating = true })
hl.bind("XF86AudioMute",        hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),     { locked = true, repeating = true })
hl.bind("XF86AudioMicMute",     hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),   { locked = true, repeating = true })
hl.bind("XF86MonBrightnessUp",  hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%+"),                  { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown",hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%-"),                  { locked = true, repeating = true })

-- Requires playerctl
hl.bind("XF86AudioNext",  hl.dsp.exec_cmd("playerctl next"),       { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPlay",  hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPrev",  hl.dsp.exec_cmd("playerctl previous"),   { locked = true })


--------------------------------
---- WINDOWS AND WORKSPACES ----
--------------------------------

-- See https://wiki.hypr.land/configuring/core/rules/

-- Example window rules that are useful

local suppressMaximizeRule = hl.window_rule({
    -- Ignore maximize requests from all apps. You'll probably like this.
    name  = "suppress-maximize-events",
    match = { class = ".*" },

    suppress_event = "maximize",
})
-- suppressMaximizeRule:set_enabled(false)

hl.window_rule({
    -- Fix some dragging issues with XWayland
    name  = "fix-xwayland-drags",
    match = {
        class      = "^$",
        title      = "^$",
        xwayland   = true,
        float      = true,
        fullscreen = false,
        pin        = false,
    },

    no_focus = true,
})

-- Layer rules also return a handle.
-- local overlayLayerRule = hl.layer_rule({
--     name  = "no-anim-overlay",
--     match = { namespace = "^my-overlay$" },
--     no_anim = true,
-- })
-- overlayLayerRule:set_enabled(false)

-- Hyprland-run windowrule
hl.window_rule({
    name  = "move-hyprland-run",
    match = { class = "hyprland-run" },

    move  = "20 monitor_h-120",
    float = true,
})

-- Subtle background blur for the translucent Alvarium shelf.
hl.layer_rule({
    name = "alvarium-shelf-blur",
    match = { namespace = "^alvarium-shelf$" },
    blur = true,
    ignore_alpha = 0.01,
})

-- Frosted-glass notification popups. The high alpha cut-off blurs only the
-- translucent cards, not the soft shadows around them.
hl.layer_rule({
    name = "alvarium-notification-popups-blur",
    match = { namespace = "^alvarium-notification-popups$" },
    blur = true,
    ignore_alpha = 0.5,
})

-- Open Kitty windows floating by default.
hl.window_rule({
    name = "kitty-floating",
    match = { class = "^kitty$" },
    float = true,
    size = "960 540",
    center = true,
})

-- Keep browser picture-in-picture / pop-out videos visible across workspaces.
-- Pinning applies to floating windows, so request both together.
hl.window_rule({
    name = "video-popouts-sticky",
    match = { title = "(?i)^(picture[- ]in[- ]picture|video pop[- ]?out)$" },
    float = true,
    pin = true,
})

-- Dock PiP windows off a screen side, or drag them onto the shell's close target.
dofile("/opt/alvarium/hypr/pip.lua")

-- Keep the Pixel Buds webapp floating instead of tiling it.
hl.window_rule({
    name = "pixel-buds-floating",
    match = { class = "^crx_ckdjfcfapbgminighllemapmpdlpihia$" },
    float = true,
})

-- Keep the panel backdrop as a dimming scrim without desktop blur.
hl.layer_rule({
    name = "alvarium-panel-backdrop-blur",
    match = { namespace = "^alvarium-panel-backdrop$" },
    blur = false,
    ignore_alpha = 0.001,
})

-- Disable compositor title bars, including an already loaded Hyprbars plugin.
if hl.plugin and hl.plugin.hyprbars then
    hl.config({ plugin = { hyprbars = { enabled = false } } })
end

hl.env("XCURSOR_THEME", "Alvarium-Cursors")

-- Alvarium display settings (Settings > Display). Keep after the monitor rules above.
do local f = os.getenv("HOME") .. "/.config/hypr/alvarium-monitors.lua"; if io.open(f) then dofile(f) end end
