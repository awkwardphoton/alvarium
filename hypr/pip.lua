-- Alvarium picture-in-picture handling. Loaded from hyprland.lua.
--
-- Hyprland reports no drag start/end, so a non-consuming left-button bind
-- watches presses on PiP windows and a short timer follows the window while
-- the button is held. Near the shell's red target the pointer, and with it the
-- window, is eased onto the target and held there until pulled away. On
-- release the window is either dismissed (held on the target), tucked against a screen side with only a sliver
-- showing, or settled back inside the work area. The moves use Hyprland's
-- windowsMove animation, so they land on the configured spatial spring.
--
-- The shell draws the scrim and dismiss target (modules/desktop/PipDismissZone.qml)
-- and keeps TARGET_BOTTOM / MAGNET_RADIUS in step with the values below.

-- ALVARIUM_ROOT is set by hyprland.lua (session/adult.lua); older configs lack it.
local SHELL = (ALVARIUM_ROOT or (os.getenv("HOME") .. "/.config/alvarium")) .. "/shell.qml"

-- Lua patterns, matched against the lowercased title. They have no
-- alternation, so each title form is its own entry. Mirrors the
-- video-popouts-sticky rule in hyprland.lua.
local PIP_TITLES = { "^picture[- ]in[- ]picture$", "^video pop[- ]?out$" }

-- Dismiss target centre, measured up from the monitor's bottom edge. Logical pixels.
local TARGET_BOTTOM = 120
-- Cursor distance from the target that captures the window.
local MAGNET_RADIUS = 150
-- How far the hand has to pull, measured from the target, to break free.
local ESCAPE_RADIUS = 190
-- Share of the pull the captured window follows, so it strains toward the hand.
local MAGNET_GIVE = 0.2
-- Share of the remaining distance the pointer closes each tick (~60Hz).
local MAGNET_PULL = 0.3

-- Released with more than this share of the window past a side: dock it.
local DOCK_FRACTION = 0.3
-- Width left on screen while docked.
local DOCK_PEEK_MIN = 48
local DOCK_PEEK_FRACTION = 0.12
-- Gap kept from the work area edges when settling.
local MARGIN = 16
-- Cursor/window travel before a press counts as a drag.
local DRAG_SLOP = 3

local state = {
    window = nil,      -- address of the pressed PiP window
    pressAt = nil,     -- window position at press
    dragging = false,
    overTarget = false,
    magnet = nil,      -- while captured: pull offset and last warped cursor
    monitor = nil,
}
-- address -> "left" | "right" for docked windows
local docked = {}

local function isPip(w)
    if not (w and w.floating and w.mapped and w.title) then return false end
    local title = string.lower(w.title)
    for _, pattern in ipairs(PIP_TITLES) do
        if title:match(pattern) then return true end
    end
    return false
end

local function notify(fn, ...)
    local args = table.concat({...}, " ")
    hl.exec_cmd(string.format("quickshell ipc -p %s call pip %s %s", SHELL, fn, args))
end

local function windowUnderCursor()
    local c = hl.get_cursor_pos()
    if not c then return nil end
    for _, w in ipairs(hl.get_windows()) do
        if isPip(w) and c.x >= w.at.x and c.x < w.at.x + w.size.x and c.y >= w.at.y and c.y < w.at.y + w.size.y then
            return w
        end
    end
    return nil
end

local function find(address)
    return address and hl.get_window("address:" .. address) or nil
end

local function workArea(m)
    local r = m.reserved
    return {
        x = m.x + r.left,
        y = m.y + r.top,
        w = m.width - r.left - r.right,
        h = m.height - r.top - r.bottom,
    }
end

local function warp(x, y)
    hl.dispatch(hl.dsp.cursor.move({ x = x, y = y }))
end

-- Draws the pointer onto the target and holds it there. Hyprland's drag moves
-- the window with the pointer, so steering the pointer steers the window
-- without fighting the drag. Returns whether the window is captured.
local function magnet(m)
    local c = hl.get_cursor_pos()
    if not c or not m then return false end
    local tx = m.x + m.width / 2
    local ty = m.y + m.height - TARGET_BOTTOM
    local g = state.magnet
    if not g then
        local dx, dy = c.x - tx, c.y - ty
        if dx * dx + dy * dy > MAGNET_RADIUS * MAGNET_RADIUS then return false end
        g = { vx = dx, vy = dy, cx = c.x, cy = c.y }
        state.magnet = g
    else
        -- Movement since the last warp is the hand pulling against the magnet.
        g.vx = g.vx + c.x - g.cx
        g.vy = g.vy + c.y - g.cy
        if g.vx * g.vx + g.vy * g.vy > ESCAPE_RADIUS * ESCAPE_RADIUS then
            state.magnet = nil
            warp(tx + g.vx, ty + g.vy)
            return false
        end
    end
    g.cx = g.cx + (tx + g.vx * MAGNET_GIVE - g.cx) * MAGNET_PULL
    g.cy = g.cy + (ty + g.vy * MAGNET_GIVE - g.cy) * MAGNET_PULL
    warp(g.cx, g.cy)
    return true
end

local function moveTo(w, x, y)
    hl.dispatch(hl.dsp.window.move({ x = math.floor(x + 0.5), y = math.floor(y + 0.5), window = w }))
end

local function clamp(v, lo, hi)
    if hi < lo then return lo end
    return math.max(lo, math.min(hi, v))
end

local function settledY(w, area)
    return clamp(w.at.y, area.y + MARGIN, area.y + area.h - w.size.y - MARGIN)
end

-- Dock against a side, or bring the window fully back on screen.
local function settle(w)
    local m = w.monitor
    if not m then return end
    local area = workArea(m)
    local width = w.size.x
    local peek = math.max(DOCK_PEEK_MIN, math.floor(width * DOCK_PEEK_FRACTION))
    local pastLeft = (area.x - w.at.x) / width
    local pastRight = (w.at.x + width - (area.x + area.w)) / width
    local y = settledY(w, area)

    if pastLeft > DOCK_FRACTION then
        docked[w.address] = "left"
        moveTo(w, area.x + peek - width, y)
    elseif pastRight > DOCK_FRACTION then
        docked[w.address] = "right"
        moveTo(w, area.x + area.w - peek, y)
    else
        docked[w.address] = nil
        moveTo(w, clamp(w.at.x, area.x + MARGIN, area.x + area.w - width - MARGIN), y)
    end
end

local function undock(w)
    local side = docked[w.address]
    docked[w.address] = nil
    local m = w.monitor
    if not side or not m then return end
    local area = workArea(m)
    local x = side == "left" and area.x + MARGIN or area.x + area.w - w.size.x - MARGIN
    moveTo(w, x, settledY(w, area))
end

local function setFaded(w, faded)
    hl.dispatch(hl.dsp.window.set_prop({ prop = "opacity", value = faded and "0.55" or "1.0", window = w }))
end

local function reset()
    state.window, state.pressAt, state.dragging, state.overTarget, state.magnet, state.monitor = nil, nil, false, false, nil, nil
end

local follow
follow = hl.timer(function()
    local w = find(state.window)
    if not w then
        if state.dragging then notify("dragEnded", "false") end
        follow:set_enabled(false)
        reset()
        return
    end
    if not state.dragging then
        local dx, dy = w.at.x - state.pressAt.x, w.at.y - state.pressAt.y
        if math.abs(dx) + math.abs(dy) < DRAG_SLOP then return end
        state.dragging = true
        state.monitor = w.monitor
        notify("dragStarted", state.monitor and state.monitor.name or "")
    end
    -- The cursor decides the monitor once the window crosses outputs.
    local m = hl.get_monitor_at_cursor() or state.monitor
    if m and state.monitor and m.name ~= state.monitor.name then
        state.monitor = m
        state.magnet = nil
        notify("dragStarted", m.name)
    end
    local over = magnet(state.monitor)
    if over ~= state.overTarget then
        state.overTarget = over
        setFaded(w, over)
        notify("targetHovered", over and "true" or "false")
    end
end, { timeout = 16, type = "repeat" })
follow:set_enabled(false)

local function onPress()
    local w = windowUnderCursor()
    if not w then return end
    state.window = w.address
    state.pressAt = { x = w.at.x, y = w.at.y }
    state.dragging = false
    state.overTarget = false
    state.magnet = nil
    follow:set_enabled(true)
end

local function finish()
    follow:set_enabled(false)
    local w = find(state.window)
    local dragging, over = state.dragging, state.overTarget
    reset()
    if not w then
        if dragging then notify("dragEnded", "false") end
        return
    end
    if not dragging then
        -- A tap on a docked sliver pulls the window back out.
        if docked[w.address] then undock(w) end
        return
    end
    if over then
        docked[w.address] = nil
        notify("dragEnded", "true")
        hl.dispatch(hl.dsp.window.close({ window = w }))
    else
        notify("dragEnded", "false")
        settle(w)
    end
end

local function onRelease()
    if not state.window then return end
    -- Let Hyprland finish its own drag before repositioning the window.
    -- A oneshot timer cannot be re-armed after it fires, so make one per release.
    hl.timer(finish, { timeout = 1, type = "oneshot" })
end

hl.bind("mouse:272", onPress, { non_consuming = true, ignore_mods = true, transparent = true })
hl.bind("mouse:272", onRelease, { non_consuming = true, ignore_mods = true, transparent = true, release = true })

hl.on("window.destroy", function(w)
    if w then docked[w.address] = nil end
end)

-- Exposed for testing from `hyprctl repl`.
return { settle = settle, undock = undock, magnet = magnet }
