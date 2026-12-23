-- Windows: what the desktop needs and Hyprland leaves to its configuration. Minimise (Hyprland
-- has none: the window is held on a workspace nobody looks at, tagged with the one it came from),
-- restore, maximise, close, and the way to the Glass and back. One place for it: the title bar's
-- buttons, the keys, an application's own request and the shell's rail all call these, the rail
-- and the buttons through
--     hyprctl eval 'require("windows").minimize("address:0x...")'
-- A window is named by a selector ("address:0x...", "pid:..."); without one, the active window.
-- Nothing is remembered here: where a window came from rides on the window itself as a tag, so a
-- reload of the configuration (every resize of the VM's window causes one) loses nothing.

local M = {}

M.held = "special:minimized" -- the workspace minimised windows wait on (shell/world/windows.mjs reads it)
M.mark = "minimized-from-"   -- the tag: this, then the id of the workspace it left

local function pick(sel)
    if sel == nil or sel == "" then return hl.get_active_window() end
    return hl.get_window(sel)
end

-- The workspace a held window left, and the tag that says so.
local function origin(w)
    for _, tag in ipairs(w.tags or {}) do
        tag = tostring(tag)
        if tag:sub(1, #M.mark) == M.mark then return tonumber(tag:sub(#M.mark + 1)), tag end
    end
end

-- In use, and over the windows it overlaps: Hyprland's focus alone leaves a floating window where it
-- lies in the pile.
local function forward(w)
    hl.dispatch(hl.dsp.focus({ window = w }))
    hl.dispatch(hl.dsp.window.alter_zorder({ mode = "top", window = w }))
end

function M.is_held(w)
    return w ~= nil and w.workspace ~= nil and w.workspace.name == M.held
end

function M.minimize(sel)
    local w = pick(sel)
    if not w or not w.workspace or w.workspace.special then return false end
    hl.dispatch(hl.dsp.window.tag({ tag = "+" .. M.mark .. w.workspace.id, window = w }))
    hl.dispatch(hl.dsp.window.move({ workspace = M.held, follow = false, window = w }))
    return true
end

-- Back to the workspace it left (the one in view if that is not known), and to the front.
function M.restore(sel)
    local w = pick(sel)
    if not M.is_held(w) then return false end
    local to, tag = origin(w)
    local here = hl.get_active_workspace()
    hl.dispatch(hl.dsp.window.move({ workspace = to or (here and here.id) or 1, follow = true, window = w }))
    if tag then hl.dispatch(hl.dsp.window.tag({ tag = "-" .. tag, window = w })) end
    forward(w)
    return true
end

-- The last window minimised comes back (the one most recently in use among those held).
function M.restore_last()
    local last
    for _, w in ipairs(hl.get_windows()) do
        if M.is_held(w) and (not last or w.focus_history_id < last.focus_history_id) then last = w end
    end
    return last ~= nil and M.restore(last)
end

-- A press on a window's place in the rail: a held window comes back, the window in use is
-- minimised, any other comes to the front (its workspace with it).
function M.press(sel)
    local w = pick(sel)
    if not w then return false end
    if M.is_held(w) then return M.restore(w) end
    if w.active then return M.minimize(w) end
    forward(w)
    return true
end

-- Into a window from the Glass: a held one comes back, any other is brought forward. Unlike a press
-- on the rail it never minimises.
function M.enter(sel)
    local w = pick(sel)
    if not w then return false end
    if M.is_held(w) then return M.restore(w) end
    forward(w)
    return true
end

function M.maximize(sel)
    local w = pick(sel)
    if not w then return false end
    if M.is_held(w) then M.restore(w) end
    hl.dispatch(hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle", window = w }))
    return true
end

function M.close(sel)
    local w = pick(sel)
    if not w then return false end
    hl.dispatch(hl.dsp.window.close({ window = w }))
    return true
end

-- To the Glass: the first workspace with nothing on it. Again, from there: back to the windows.
function M.glass()
    local here = hl.get_active_workspace()
    if here and here.windows == 0 then
        hl.dispatch(hl.dsp.focus({ workspace = "previous" }))
    else
        hl.dispatch(hl.dsp.focus({ workspace = "empty" }))
    end
    return true
end

-- On the Glass the arrow keys turn the ring of open work and Return enters the window in front;
-- among windows the arrows move between them as before.
local function on_glass()
    local here = hl.get_active_workspace()
    return here ~= nil and here.windows == 0
end
local function tell(call)
    hl.dispatch(hl.dsp.exec_cmd("quickshell ipc -c artemis call artemis " .. call))
end
function M.side(direction)
    if on_glass() then tell("work " .. (direction == "left" and "previous" or "next"))
    else hl.dispatch(hl.dsp.focus({ direction = direction })) end
end
function M.go()
    if on_glass() then tell("work enter") end
end

-- Give ordinary application windows a free frame. Leave dialogs, special
-- workspaces and clients with their own floating rules where they asked to be.
local function place(w)
    if not w or not w.workspace or w.workspace.special or not w.monitor or w.floating
       or w.fullscreen ~= 0 or not w.accepts_input or w.title == "Parallels Shared Clipboard" then return end
    local m = w.monitor
    local sw, sh = math.floor(m.width / m.scale + 0.5), math.floor(m.height / m.scale + 0.5)
    local top, bottom = m.reserved.top + 56, sh - m.reserved.bottom - 20
    local width = math.floor(math.min(1020, sw * 0.62))
    local height = math.floor(math.min(650, (bottom - top) * 0.76))
    -- Stagger the first four frames. Opening a neighbour must not move or
    -- resize the ones already in use. The top bar stays exposed at every step.
    local dx = math.floor(math.min(144, (sw - width - 40) / 3))
    local dy = math.floor(math.min(48, (bottom - top - height) / 3))
    local x = m.position.x + math.floor((sw - width - 3 * dx) / 2)
    local y = m.position.y + top + math.floor((bottom - top - height - 3 * dy) / 2)
    -- Reuse gaps left by closed or moved frames. Cycle only when all four are occupied.
    local occupied = {}
    for _, other in ipairs(hl.get_windows()) do
        if other.address ~= w.address and other.floating and other.workspace and other.workspace.id == w.workspace.id then
            local at = other.at
            for i = 0, 3 do
                if math.abs(at.x - (x + i * dx)) <= 2 and math.abs(at.y - (y + i * dy)) <= 2 then
                    occupied[i] = true
                end
            end
        end
    end
    local slot = math.max(0, w.workspace.windows - 1) % 4
    for i = 0, 3 do
        if not occupied[i] then slot = i; break end
    end
    hl.dispatch(hl.dsp.window.float({ window = w, action = "set" }))
    hl.dispatch(hl.dsp.window.resize({ window = w, x = width, y = height, relative = false }))
    hl.dispatch(hl.dsp.window.move({ window = w, x = x + slot * dx, y = y + slot * dy, relative = false }))

    -- An application may insist on more room than its frame, and then grows from the middle, past the
    -- edge of the screen. Once it has its size, bring it back in: the title bar first, then the rest.
    local address = "address:" .. w.address
    local function settle()
        local now = hl.get_window(address)
        if not now or not now.floating or now.fullscreen ~= 0 or not now.workspace or now.workspace.special then return end
        if now.size.x <= width + 2 and now.size.y <= height + 2 then return end
        local left, high = m.position.x + 14, m.position.y + m.reserved.top + 44
        local nx = math.max(left, math.min(now.at.x, m.position.x + sw - 14 - now.size.x))
        local ny = math.max(high, math.min(now.at.y, m.position.y + bottom - now.size.y))
        if nx ~= now.at.x or ny ~= now.at.y then
            hl.dispatch(hl.dsp.window.move({ window = now, x = nx, y = ny, relative = false }))
        end
    end
    for _, wait in ipairs({ 250, 1200 }) do hl.timer(settle, { timeout = wait, type = "oneshot" }) end
end

-- Keys, and an application asking to be minimised (its own button, a toolkit's shortcut).
function M.apply(mod)
    hl.config({
        input = { follow_mouse = 0, float_switch_override_focus = 0 },
        general = { snap = { enabled = true, monitor_gap = 14, window_gap = 10 } },
    })
    hl.on("window.open", place)
    hl.bind(mod .. " + N", function () M.minimize() end, { description = "Minimise the window" })
    hl.bind(mod .. " + SHIFT + N", function () M.restore_last() end, { description = "Bring back the last window minimised" })
    hl.bind(mod .. " + F", function () M.maximize() end, { description = "Maximise the window, or put it back" })
    hl.bind(mod .. " + G", function () M.glass() end, { description = "To the Glass, and back to the windows" })
    hl.bind(mod .. " + left", function () M.side("left") end, { description = "The window to the left; on the Glass, the previous one" })
    hl.bind(mod .. " + right", function () M.side("right") end, { description = "The window to the right; on the Glass, the next one" })
    hl.bind(mod .. " + Return", function () M.go() end, { description = "On the Glass, into the window in front" })
    hl.on("window.minimize", function (w) if w then M.minimize(w) end end)
end

return M
