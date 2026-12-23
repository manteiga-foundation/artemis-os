-- The compositor under the greeter (nixos/arrival.nix): one surface, no shortcuts, no other program.
-- It leaves with the greeter. Run as the greeter's own account, never from a session.
local artemis = require("artemis")
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })

-- The desktop's own size, where the display is the one hyprland.lua sizes.
local modes = io.popen("cat /etc/artemis/display 2>/dev/null || head -1 /sys/class/drm/card*-Virtual-1/modes 2>/dev/null")
local first = modes and modes:read("*l") or ""
if modes then modes:close() end
local w, h = first:match("^(%d+)x(%d+)$")
if w and tonumber(w) >= 1600 then
    w, h = tonumber(w), tonumber(h)
    hl.monitor({ output = "Virtual-1", mode = string.format("%dx%d@60", w - w % 8, h - h % 8), position = "0x0", scale = 1.6 })
end

hl.config({
    misc = { force_default_wallpaper = 0, disable_hyprland_logo = true, disable_splash_rendering = true,
             background_color = tonumber("0xff02061a") },
    decoration = { rounding = 0, blur = { enabled = false }, shadow = { enabled = false } },
    animations = { enabled = false },
    ecosystem = { no_update_news = true, no_donation_nag = true },
})
-- A password is typed here: on the keyboard the machine declares, not on a US one.
local keys = artemis.keyboard()
hl.config({ input = { kb_layout = keys.layout, kb_variant = keys.variant, kb_model = keys.model, kb_options = keys.options } })
hl.env("XCURSOR_THEME", "Artemis")
hl.env("XCURSOR_SIZE", "32")
hl.config({ cursor = { inactive_timeout = 3 } })
hl.on("hyprland.start", function ()
    -- The pointer and the size the desktop will have (hyprland.lua, start-shell.sh). Named in the
    -- environment alone the cursor stays the compositor's own.
    local large = w and tonumber(w) / 1.6 >= 2560
    hl.exec_cmd("hyprctl setcursor Artemis " .. (large and 40 or 32))
    hl.exec_cmd((large and "QT_SCALE_FACTOR=1.25 " or "") .. "quickshell -p /etc/xdg/quickshell/artemis/greeter.qml; hyprctl dispatch 'hl.dsp.exit()'")
end)
