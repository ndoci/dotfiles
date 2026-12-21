-- Agents: read wezterm.md next to this file first (how this config is laid out, the F9 preview workflow,
-- how to test changes without seeing the screen, and gotchas).
local wezterm = require("wezterm")
local config = wezterm.config_builder()

-- Appearance
config.color_scheme = "rose-pine-moon"
config.font = wezterm.font("Hack Nerd Font")
config.font_size = 15.0

-- Make mouse selection visible
config.colors = {
    selection_bg = "#c4a7e7",
    selection_fg = "#232136",
}

-- Background. Two setups; pick one with the config.background lines below.
local IMAGE = wezterm.config_dir .. "/background.jpg"

-- "Glow" (default): a dark rose-pine radial glow (lighter purple toward the bottom right)
-- with the image faintly on top. Drawn by WezTerm itself; no Windows blur/backdrop, which
-- would bring back the min/max/close buttons.
local GLOW = {
    { -- Layer 1 (bottom): the glow. colors run centre -> edge; cx/cy = glow centre (0-1)
        source = { Gradient = {
            colors = { "#262145", "#171523", "#0e0d14" },
            orientation = { Radial = { cx = 0.7, cy = 0.75, radius = 1.1 } },
            noise = 48, -- slight grain so the gradient doesn't band
        } },
        width = "100%", height = "100%", opacity = 1.0,
    },
    { -- Layer 2 (top): the image, faint
        source = { File = IMAGE },
        width = "Cover", height = "Cover", horizontal_align = "Center", vertical_align = "Middle",
        opacity = 0.3,                               -- how much of the image shows
        hsb = { brightness = 0.3, saturation = 0.8 },
    },
}

-- "Saturn" (backup, the original): the image dimmed under a purple tint
local SATURN = {
    { -- Layer 1 (bottom): the image
        source = { File = IMAGE },
        width = "Cover", height = "Cover", horizontal_align = "Center", vertical_align = "Middle",
        opacity = 1,
        hsb = {
            brightness = 0.1,     -- main readability knob: lower = darker image
            saturation = .8,      -- slightly less colourful
        },
    },
    { -- Layer 2 (top): rose-pine-moon base colour as a tint
        source = { Color = "#232136" },
        width = "100%", height = "100%",
        opacity = 0.90,           -- higher = darker/more readable, less image
    },
}

config.background = GLOW
-- config.background = SATURN

-- Ctrl+Shift+B: switch the background (glow or Saturn) to a plain colour and back, to concentrate
config.keys = {
    {
        key = "b",
        mods = "CTRL|SHIFT",
        action = wezterm.action_callback(function(window, _)
            local overrides = window:get_config_overrides() or {}
            if overrides.background then
                overrides.background = nil -- back to the image
            else
                overrides.background = {
                    {
                        source = { Color = "#232136" },
                        width = "100%",
                        height = "100%",
                        opacity = 0.95,
                    },
                }
            end
            window:set_config_overrides(overrides)
        end),
    },
}

-- Right-click to paste from clipboard
config.mouse_bindings = {
    {
        event = { Down = { streak = 1, button = "Right" } },
        mods = "NONE",
        action = wezterm.action.PasteFrom("Clipboard"),
    },
}

-- Clean window
-- Window buttons (min/max/close) removed; use Win+Down / Win+Up / Alt+F4 instead.
-- Drag the window by empty tab bar space. To bring the buttons back: swap these two
-- lines AND set RESERVE back to 12 in the "Tab style" section of the Claude block.
config.window_decorations = "RESIZE"
-- config.window_decorations = "INTEGRATED_BUTTONS|RESIZE"
config.enable_tab_bar = true
config.hide_tab_bar_if_only_one_tab = false
config.use_fancy_tab_bar = false

-- Top bar (tab bar + min/max/close buttons), applies to every WezTerm window.
-- BAR is the bar and inactive-tab background. Pick one:
--   "clear": fully transparent, the background (glow) runs behind the tabs (current)
--   "deep":  solid, a shade darker than the terminal so the bar stands apart
local BAR = "rgba(35, 33, 54, 0)"          -- clear
-- local BAR = "#191724"                   -- deep (swap the comment with the line above)
-- Partial see-through also works, e.g. "rgba(35, 33, 54, 0.5)" (last number = opacity 0-1).
-- Claude tabs are coloured orange separately, in the Claude usage bar block below.
config.colors.tab_bar = {
    background = BAR,
    active_tab = { bg_color = "#393552", fg_color = "#e0def4" },
    inactive_tab = { bg_color = BAR, fg_color = "#908caa" },
    inactive_tab_hover = { bg_color = "#2a273f", fg_color = "#e0def4" },
    new_tab = { bg_color = BAR, fg_color = "#908caa" },
    new_tab_hover = { bg_color = "#2a273f", fg_color = "#e0def4" },
}

-- Cursor: thin bar with a smooth fade blink (colour comes from the colour scheme).
-- To go back to WezTerm's default solid, non-blinking block: comment out the 5 lines
-- below. Other shapes: "BlinkingBlock", "BlinkingUnderline", "SteadyBar", "SteadyBlock".
-- Programs (vim, Claude Code) can still set their own cursor shape while they run.
config.default_cursor_style = "BlinkingBar"
config.cursor_blink_rate = 700                 -- ms per blink
config.cursor_blink_ease_in = "EaseInOut"      -- smooth fade; "Constant" = hard on/off blink
config.cursor_blink_ease_out = "EaseInOut"
config.animation_fps = 60                      -- needed for the fade to look smooth (default 10)
-- config.default_cursor_style = "SteadyBlock" -- backup: the original solid block

-- Native Windows shell
config.default_prog = { "powershell.exe", "-NoLogo" }

-- Spacing
config.window_padding = {
    left = 12,
    right = 12,
    top = 8,
    bottom = 8,
}

-- Dim inactive panes
config.inactive_pane_hsb = {
    saturation = 1,
    brightness = 0.6,
}

-- =====================================================================
-- CUSTOM ADDON: Claude Code usage bar (5h / 7d subscription limits)
-- =====================================================================
-- Shows "✻ 5h ━━────── 8% (11:10am)  7d 57%" in the right status
-- while any pane in the window is running Claude Code. The bottom of the block
-- also draws ALL tabs (style picker "Tab style": index + icons, Claude tabs
-- orange, sized to avoid the usage bar). Self-contained in this do...end block;
-- deleting it also removes the custom tab style (WezTerm's default tabs return).
--
-- Data flow (the scripts live in windows/claude/ in this repo):
--   1. Primary, no extra requests: ~/.claude/settings.json "statusLine" runs
--      windows/claude/write-usage-cache.py after each Claude reply, which
--      copies rate_limits from Claude's statusLine payload into the cache.
--   2. Fallback: when the cache is >180s old, the window is focused and Claude
--      is in the window, this block spawns windows/claude/refresh-usage.py
--      (pythonw, no console), which runs `claude -p "/usage"` and parses it.
--      Lock file ~/.claude/usage-refresh.lock prevents overlapping runs.
--   Cache: ~/.claude/usage-cache, one line:
--      "5h: 8% | 7d: 57%|<written unix ts>|<5h reset time text, e.g. 11:10am>"
--
-- Gotchas for future edits:
--   - Windows has no foreground process group, so Claude detection walks up the
--     process tree (see is_claude). Do not match on pane titles or full paths:
--     titles never contain "claude", and the home dir path does.
--   - Request budget: refresh at most once per 30s, only when cache is >180s old.
--   - To fully remove: delete this block, the "statusLine" key in
--     ~/.claude/settings.json, windows/claude/{write-usage-cache,refresh-usage}.py
--     and ~/.claude/usage-cache.
-- =====================================================================
do
    config.status_update_interval = 5000
    local HOME = wezterm.home_dir
    local CACHE = HOME .. "/.claude/usage-cache"
    local last_spawn = 0

    -- Windows has no foreground process group: WezTerm reports Claude's newest descendant
    -- (tool shell, hook, MCP server), so walk up the parent chain looking for claude.exe.
    -- Returns true/false, or nil when a process lookup fails (unknown).
    local function is_claude(pane)
        local info = pane:get_foreground_process_info()
        for _ = 1, 12 do
            if not info then return nil end
            -- basename only: the home dir path itself contains "claude"
            local exe = (info.executable or ""):lower():match("[^/\\]*$")
            if exe:find("^claude") then return true end
            if exe:find("^wezterm") or not info.ppid or info.ppid == 0 then return false end
            info = wezterm.procinfo.get_info_for_pid(info.ppid)
        end
        return false
    end

    -- Usage is per account, so any Claude pane in any tab of the window counts.
    -- st.hit remembers the last Claude pane: the steady state is one process walk per tick.
    local function window_has_claude(window, st)
        if st.hit then
            local ok, p = pcall(wezterm.mux.get_pane, st.hit)
            if ok and p and is_claude(p) then return true end
            st.hit = nil
        end
        local result = false
        for _, tab in ipairs(window:mux_window():tabs()) do
            for _, p in ipairs(tab:panes()) do
                local c = is_claude(p)
                if c then st.hit = p:pane_id(); return true end
                if c == nil then result = nil end
            end
        end
        return result
    end

    local GRACE = 10 -- seconds to keep the bar while detection is unknown (lookup failed)
    local state = {} -- per window id: hit, last_claude, text, shown
    local ORANGE, MUTED, DIM, DARK = "#e8893b", "#908caa", "#6e6a86", "#232136"
    -- warning colours override the normal one: >90% red, >75% gold
    local function warn(n, default) return n > 90 and "#eb6f92" or n > 75 and "#f6c177" or default end

    local function plain(items) -- text of format items, for measuring width
        local s = ""
        for _, it in ipairs(items) do if type(it) == "table" and it.Text then s = s .. it.Text end end
        return s
    end
    -- Set the right status (only redrawing on change) and record its width for tab_budget.
    local function show(window, st, items, w)
        local out = #items > 0 and wezterm.format(items) or ""
        st.right_w = w
        if out ~= st.shown then
            st.shown = out
            window:set_right_status(out)
        end
    end

    local function refresh(window)
        local st = state[window:window_id()] or {}
        state[window:window_id()] = st
        local now = os.time()
        local claude = window_has_claude(window, st)
        if claude then st.last_claude = now end
        if claude == false or not st.last_claude or now - st.last_claude > GRACE then
            st.last_claude = nil
            st.text = nil
            show(window, st, {}, 0) -- no Claude: clear the bar
            return
        end

        local f = io.open(CACHE, "r")
        local age = math.huge
        if f then
            local body, ts, reset = (f:read("*l") or ""):match("^(.-)|(%d+)|?(.*)$")
            f:close()
            -- a failed read (file mid-replace) keeps the last good text
            if body then st.text, st.reset, age = body, reset, now - tonumber(ts) end
        end

        if claude and window:is_focused() and age > 180 and now - last_spawn > 30 then
            last_spawn = now
            -- pythonw: no console window; refresh-usage.py holds the real lock
            wezterm.background_child_process({ "pythonw", wezterm.config_dir .. "/../claude/refresh-usage.py" })
        end

        local h5, d7 = (st.text or ""):match("5h: (%d+)%%"), (st.text or ""):match("7d: (%d+)%%")
        if not (h5 and d7) then return end
        -- "✻ 5h ━━────── 8% (11:10am)  7d 57%": glyph and 5h fill orange, 7d plain %
        local h, d = tonumber(h5), tonumber(d7)
        local filled = math.min(8, math.floor(h / 12.5 + 0.5))
        local extra = (st.reset or "") ~= "" and (" (" .. st.reset .. ")") or ""
        local bar = {
            { Foreground = { Color = ORANGE } }, { Text = "✻ " },
            { Foreground = { Color = MUTED } }, { Text = "5h " },
            { Foreground = { Color = warn(h, ORANGE) } }, { Text = ("━"):rep(filled) },
            { Foreground = { Color = DIM } }, { Text = ("─"):rep(8 - filled) },
            { Foreground = { Color = warn(h, MUTED) } }, { Text = string.format(" %d%%%s  ", h, extra) },
            { Foreground = { Color = MUTED } }, { Text = "7d " },
            { Foreground = { Color = warn(d, MUTED) } }, { Text = d .. "% " },
        }
        show(window, st, bar, wezterm.column_width(plain(bar)))
    end

    wezterm.on("update-status", function(window, _) refresh(window) end)

    -- ---- Tab style (all tabs, every window) ----
    -- Only the first format-tab-title handler in the file runs, so all tab drawing lives here.
    -- Claude tabs are orange in every style (filled when active, orange text otherwise) and
    -- show Claude's own title glyph instead of an icon (the usage bar already has the ✻).
    --
    -- Pick the style with TAB_STYLE further down. Options:
    --   index_icons  " 1 󰨊 "  number + program icon, compact (default)
    --   slant_icons  "◢ 󰨊 powershell ◤"  slanted active tab, icon + title, dim flat inactive tabs
    --   index_only   " 1 "  numbers only, most compact
    -- All three shrink like browser tabs so they never run into the Claude usage bar.
    local ACT_BG, BRIGHT = "#393552", "#e0def4"
    local nf = wezterm.nerdfonts
    local ICONS = { -- process basename (no .exe) -> icon; anything else gets a generic terminal icon
        powershell = nf.md_powershell, pwsh = nf.md_powershell, nvim = nf.custom_neovim,
        vim = nf.custom_vim, git = nf.dev_git, python = nf.md_language_python,
    }
    local function bg(c) return { Background = { Color = c } } end
    local function fgc(c) return { Foreground = { Color = c } } end
    -- t: n (1-based index), title, proc, active, claude, hover, max, tab_id, ntabs, bar (bar colour)
    local function accent_bg(t) return t.claude and ORANGE or ACT_BG end
    local function accent_fg(t) return t.claude and DARK or BRIGHT end
    local function idle_fg(t) return t.claude and ORANGE or (t.hover and BRIGHT or MUTED) end
    local function first_char(s) return s:match("^[%z\1-\127\194-\244][\128-\191]*") or "?" end
    local function glyph(t) return t.claude and first_char(t.title) or ICONS[t.proc] or nf.cod_terminal end

    -- Browser-style sizing. WezTerm itself only shrinks tabs when they overflow the whole bar
    -- (it ignores the right status) and then cuts them off, so each style sizes itself to
    -- the bar width minus the Claude usage bar (st.right_w) minus RESERVE.
    local RESERVE = 3     -- cells kept for padding (12 when the min/max/close buttons are on); raise if tabs touch the usage bar
    local CAP = 26        -- widest a tab gets
    local ACTIVE_MIN = 16 -- the active tab keeps at least this many cells while there is room
    config.tab_max_width = CAP
    config.show_new_tab_button_in_tab_bar = false
    local function tab_budget(t) -- cells available to all tabs in this tab's window
        local ok, cols, wid = pcall(function()
            local mt = wezterm.mux.get_tab(t.tab_id)
            return mt:get_size().cols, mt:window():window_id()
        end)
        if not ok or not cols then return t.max * t.ntabs end
        local st = state[wid] or {}
        return cols - (st.right_w or 0) - RESERVE
    end
    local function tab_width(t)
        local avail, n = math.max(tab_budget(t), 1), math.max(t.ntabs, 1)
        local share = math.floor(avail / n)
        local w
        if share >= CAP then
            w = CAP
        else
            -- active tab: at least ACTIVE_MIN if the others can still keep 3 cells each
            local aw = math.min(CAP, math.max(share, math.min(ACTIVE_MIN, avail - (n - 1) * 3)))
            w = t.active and aw or math.floor((avail - aw) / math.max(n - 1, 1))
        end
        return math.max(math.min(w, t.max), 1)
    end
    local function fit_e(s, n) -- truncate with an ellipsis
        if wezterm.column_width(s) <= n then return s end
        if n <= 1 then return wezterm.truncate_right(s, math.max(n, 0)) end
        return wezterm.truncate_right(s, n - 1) .. "…"
    end
    local function flat(t, text) -- active filled, inactive on the bar
        if t.active then return { bg(accent_bg(t)), fgc(accent_fg(t)), { Text = text } } end
        return { bg(t.bar), fgc(idle_fg(t)), { Text = text } }
    end

    -- " 1 󰨊 " -> " 1 " -> "1" as space runs out
    local function index_icons(t)
        local w, text = tab_width(t), " " .. t.n .. " " .. glyph(t) .. " "
        if w < wezterm.column_width(text) then text = " " .. t.n .. " " end
        if w < wezterm.column_width(text) then text = tostring(t.n) end
        return flat(t, text)
    end

    -- " 1 " -> "1" as space runs out
    local function index_only(t)
        local text = " " .. t.n .. " "
        if tab_width(t) < wezterm.column_width(text) then text = tostring(t.n) end
        return flat(t, text)
    end

    -- "◢ 󰨊 title… ◤" (active) / " 󰨊 title… " -> icon only -> icon without padding or edges
    local function slant_icons(t)
        local w = tab_width(t)
        local icon = (not t.claude) and glyph(t) or nil -- Claude: its title already starts with its glyph
        local g = glyph(t)
        local text
        if w >= 9 then
            local lead = icon and (icon .. " ") or ""
            text = " " .. lead .. fit_e(t.title, w - (t.active and 2 or 0) - 2 - wezterm.column_width(lead)) .. " "
        elseif w >= 4 then
            text = (t.active and w < 5) and g or (" " .. g .. " ")
        else
            text = w >= 3 and (" " .. g .. " ") or g
        end
        if t.active and w >= 4 then
            return { bg(t.bar), fgc(accent_bg(t)), { Text = nf.ple_lower_right_triangle },
                bg(accent_bg(t)), fgc(accent_fg(t)), { Text = text },
                bg(t.bar), fgc(accent_bg(t)), { Text = nf.ple_upper_left_triangle } }
        end
        return flat(t, text)
    end

    local TAB_STYLE = index_icons     -- default
    -- local TAB_STYLE = slant_icons  -- backup: slanted active tab with icon + title
    -- local TAB_STYLE = index_only   -- backup: numbers only

    -- Claude's spinner retitles the tab constantly, so the process walk is cached per pane
    -- and redone only when the foreground process changes.
    local tab_cache = {} -- pane id -> { fg = process name, yes = bool }
    local bar_ok = {} -- colour string -> parses as a colour
    local function bar_color(cfg) -- falls back to BAR if the effective config's value is unusable
        local b = cfg and cfg.colors and cfg.colors.tab_bar and cfg.colors.tab_bar.background
        if type(b) ~= "string" then return BAR end
        if bar_ok[b] == nil then bar_ok[b] = pcall(wezterm.color.parse, b) end
        return bar_ok[b] and b or BAR
    end
    -- Is this pane running Claude? Cached per pane by foreground process name.
    local function pane_is_claude(p, fg)
        local id = p:pane_id()
        local c = tab_cache[id]
        if not c or c.fg ~= fg then
            local r = is_claude(p)
            if r == nil then return false end -- lookup failed: not Claude this redraw, retry next
            c = { fg = fg, yes = r }
            tab_cache[id] = c
        end
        return c.yes
    end
    -- Title of the first pane in the tab running Claude (any pane, not just the focused one),
    -- or nil. So a tab still shows as Claude while you're focused on nvim in a split beside it.
    local function claude_title(tab)
        local ok, panes = pcall(function() return wezterm.mux.get_tab(tab.tab_id):panes() end)
        if not ok or not panes then -- fall back to the focused pane only
            local pok, p = pcall(wezterm.mux.get_pane, tab.active_pane.pane_id)
            panes = (pok and p) and { p } or {}
        end
        for _, p in ipairs(panes) do
            local fok, fg = pcall(function() return p:get_foreground_process_name() or "" end)
            if fok and pane_is_claude(p, fg) then return p:get_title() end
        end
        return nil
    end
    wezterm.on("format-tab-title", function(tab, tabs, _, cfg, hover, max_width)
        local pane = tab.active_pane
        local fg = pane.foreground_process_name or ""
        local ctitle = claude_title(tab)
        local claude = ctitle ~= nil
        local proc = (fg:match("([^/\\]+)$") or ""):lower():gsub("%.exe$", "")
        -- short title: the tab's own title, Claude's pane title (task + spinner), else the focused
        -- pane's process name
        local title = tab.tab_title ~= "" and tab.tab_title
            or claude and ctitle or (proc == "" and pane.title) or proc
        return TAB_STYLE({ n = tab.tab_index + 1, title = title, proc = proc, active = tab.is_active,
            claude = claude, hover = hover, max = max_width, tab_id = tab.tab_id, ntabs = #tabs,
            -- bar colour from the effective config (window overrides included), so tabs match it
            bar = bar_color(cfg) })
    end)
end
-- ===================== END CUSTOM ADDON: Claude usage bar =====================

return config
