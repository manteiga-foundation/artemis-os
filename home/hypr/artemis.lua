-- Artemis look for Hyprland: palette and frame language from the Artemis console
-- (ArtemisRev2 src/views.ts). One place for every colour the desktop uses.

local artemis = {}

artemis.palette = {
    night   = "0b1220",  -- stage background behind everything
    deep    = "071441",  -- Cosmos deep: a title bar's ground
    mist    = "a9bdf7",  -- Cosmos mist: a title bar's words and marks
    white   = "eef3ff",
    neon    = "ffffff",
    azure   = "4c6fe0",
    mint    = "8fcfb3",
    steel   = "a5afc3",
    cosmos  = "1034a6",  -- Cosmos base, Egyptian blue
    gold    = "e0b85c",  -- accent
    viridian = "005d2c", -- Browser base
    line    = "009561",  -- Browser line
    purple  = "9fb6ff",  -- Artemis (Player Two)
    trail   = "ff8a00",  -- her marks
}

local p = artemis.palette

function artemis.rgba(hex, alpha)
    return "rgba(" .. hex .. (alpha or "ff") .. ")"
end

function artemis.apply()
    hl.config({
        general = {
            gaps_in  = 6,
            gaps_out = 18,
            border_size = 1,
            col = {
                -- A hairline, one colour: the window in use is told by its edge, not by a light round it.
                active_border = artemis.rgba(p.mist, "8c"),
                inactive_border = artemis.rgba(p.azure, "38"),
            },
        },
        decoration = {
            rounding = 0,  -- angular, like the console's chamfered frames
            shadow = {
                enabled      = true,
                -- Depth only: neutral, and falling below the window as from a light above it.
                range        = 28,
                render_power = 3,
                offset       = "0 10",
                color        = "rgba(00000099)",
                color_inactive = "rgba(00000059)",
            },
            glow = { enabled = false },
            blur = { enabled = false },
        },
        misc = {
            force_default_wallpaper = 0,
            disable_hyprland_logo   = true,
            disable_splash_rendering = true,
            background_color = tonumber("0xff" .. p.night),
        },
    })
end

-- What nixos/arrival.nix writes from the machine's configuration; US where there is nothing to read.
function artemis.keyboard()
    local found, keys = pcall(dofile, "/etc/artemis/keyboard.lua")
    keys = found and type(keys) == "table" and keys or {}
    return { layout = keys.layout or "us", variant = keys.variant or "", model = keys.model or "", options = keys.options or "" }
end

-- A title bar on every window (the hyprbars plugin, the system's: nixos/desktop.nix): the
-- window's own title at the left; at the right minimise, maximise and close, drawn as marks
-- with no disc behind them (the plugin draws a button as a disc, and nothing here is round).
-- The bar is dragged to move the window and pressed twice to maximise it. What the buttons do
-- lives in windows.lua.
function artemis.frames(plugin, large)
    local function grown(n) return large and math.floor(n * 1.25 + 0.5) or n end
    local file = io.open(plugin, "r")
    if not file then return false end -- a system without the plugin keeps its plain frames
    file:close()
    hl.plugin.load(plugin)
    if not hl.plugin.hyprbars then return false end
    hl.config({
        general = {
            resize_on_border        = true, -- an edge or a corner is dragged to resize
            extend_border_grab_area = 12,
        },
        plugin = {
            hyprbars = {
                bar_height                 = grown(30),
                bar_color                  = artemis.rgba(p.night), -- the window's own ground: bar and content are one piece
                ["col.text"]               = artemis.rgba("d6e0fc"),
                bar_text_font              = "Titillium Web",
                bar_text_weight            = "medium",
                bar_text_size              = grown(11),
                bar_text_align             = "left",
                bar_padding                = 14,
                bar_button_padding         = 12,
                bar_part_of_window         = true,
                bar_precedence_over_border = true, -- the frame's line runs round the bar too
                on_double_click            = [[hyprctl eval 'require("windows").maximize()']],
            },
        },
    })
    hl.window_rule({
        name = "resting-title", match = { focus = false },
        ["hyprbars:bar_color"] = artemis.rgba("090e1a"),
        ["hyprbars:title_color"] = artemis.rgba("7a879f"),
    })
    -- Applications that draw a header of their own keep that one, with the same three marks in it
    -- (home/gtk-4.0, nixos/appearance.nix): two bars on one window is one too many.
    hl.window_rule({
        name = "own-header",
        match = { class = "^(org\\.gnome\\..*|firefox|thunderbird|org\\.pulseaudio\\.pavucontrol)$" },
        ["hyprbars:no_bar"] = true,
    })
    -- Keep the application's own title, including directory and document changes.
    local function caption(w)
        if not w or not w.workspace or w.workspace.special or not w.accepts_input then return end
        local name = w.title ~= "" and w.title or w.class
        hl.plugin.hyprbars.set_title(w, name)
    end
    hl.on("window.open", caption)
    hl.on("window.title", caption)
    -- Right to left. The marks are the Symbols Nerd Font's window glyphs.
    local marks = {
        { "\u{F05AD}", "close", p.steel },
        { "\u{F05AF}", "maximize", p.steel },
        { "\u{F05B0}", "minimize", p.steel },
    }
    for _, mark in ipairs(marks) do
        hl.plugin.hyprbars.add_button({
            bg_color = "rgba(00000000)",
            fg_color = artemis.rgba(mark[3]),
            size     = grown(22),
            icon     = mark[1],
            action   = string.format([[hyprctl eval 'require("windows").%s()']], mark[2]),
        })
    end
    return true
end

return artemis
