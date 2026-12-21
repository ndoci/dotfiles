# WezTerm config: notes for agents

> This is the owner's working guide for coding agents (Claude Code, Codex...). It reflects one person's preferences and workflow. Point your agent at it when you want help editing `wezterm.lua`, and adjust "How the user likes to work" and the vocabulary list to suit you. No guarantees: it's just what I use.

These notes cover how this WezTerm setup is customised, and how to preview changes with the user. The config is `windows/wezterm/wezterm.lua` in this repo, a single file on Windows 11, loaded through the `WEZTERM_CONFIG_FILE` environment variable, using the WezTerm GUI with PowerShell as the shell. Read this before changing the look of WezTerm.

## How the user likes to work

1. **Research first** when the idea is new: what people do online, and the WezTerm docs (wezterm.org/config/...). Give the user a short list of options with sources. Nothing changes yet.
2. **Plan** (they often ask with `/plan`): what will change, the options to preview, and the caveats.
3. **F9 preview pack:** a temporary block that cycles 4–17 variations live with **F9 / Shift+F9**. A dim `[n/N name]` label at the top left names the current one. The user replies with a number or name ("3/8", "keep 17").
4. **Make it permanent:** write the chosen option directly into the config and keep 1–2 runner-ups as **commented-out backups**. Add a plain comment for the user's future self on how to swap and what each knob does. Then **remove all preview code** (block, F9 keys, label).
5. They often want to combine or adjust options ("12 but darker", "slant + icons"). Add those as new entries in the running preview instead of finishing early.

Other things they've told us: no WezTerm plugins (they would take over the hooks that the Claude addon uses). Short replies are fine. Keep everything in this one file.

Their words: "top bar" = the tab bar; "gnome buttons/controls" = the Windows min/max/close buttons; "lance" = remove; "cooked" = broken; "scratch it" = drop the idea and remove its code.

**Already decided, don't re-offer as new:** underline cursor (passed over), Windows blur backdrops (bring the buttons back), `window_decorations = "NONE"` (cuts the window off), plain Saturn background and the "deep" bar (both now backups), an extra icon on Claude tabs (unwanted).

## Environment facts

- **WezTerm 20240203-110809-5046fc22** (the Feb 2024 stable). The docs at wezterm.org describe nightly builds too: check the "Since" note on a doc page before suggesting a setting, and test with the config builder (below).
- WezTerm **reloads the config on save**, so a preview appears as soon as the file is written; the user doesn't restart. If the config breaks, WezTerm keeps running on defaults: the user can press **Ctrl+Shift+L** (debug overlay) to see the Lua error.
- Palette used everywhere (rose-pine-moon): base `#232136`, surface `#2a273f`, overlay `#393552`, text `#e0def4`, subtle `#908caa`, muted `#6e6a86`, iris `#c4a7e7`, deepest `#191724`. Claude orange `#e8893b`.
- The Claude bar also depends on files outside this config: `~/.claude/settings.json` (`statusLine`), `windows/claude/write-usage-cache.py` and `refresh-usage.py` in this repo, `~/.claude/usage-cache`. Those change Claude Code itself, so ask before editing them.
- `config.status_update_interval = 5000`: the right status redraws every 5 s.
- **The config is in git.** Suggest a commit before a big change; `git diff` shows what changed and `git checkout -- <file>` undoes it.
- `wezterm cli list` shows the live panes, titles and tab ids of the running GUI, which is useful for checking what the user is looking at.

## Map of `wezterm.lua` (top to bottom)

| Section | What it holds |
|---|---|
| Appearance, colours | `rose-pine-moon` scheme, Hack Nerd Font 15, selection colours in `config.colors` |
| Background | `IMAGE` path, `GLOW` (dark rose-pine radial gradient + faint image, the default), `SATURN` (backup). Pick with `config.background = GLOW` / `-- = SATURN` |
| `config.keys` | Ctrl+Shift+B switches the background to a plain colour and back, using `background` in the window's config overrides. Other blocks add keys with `table.insert(config.keys, ...)` |
| Clean window | `window_decorations = "RESIZE"` (no min/max/close buttons). The backup line restores them, and then `RESERVE` must go back to 12 |
| Top bar | `local BAR` (clear by default, deep as backup) feeds `config.colors.tab_bar` |
| Cursor | BlinkingBar with a smooth fade (`animation_fps = 60`). Backup: SteadyBlock |
| **Claude addon** (`do ... end`, ~line 150 to the end) | Claude usage bar in the right status, plus **all tab drawing**. Its header comment explains the data flow (statusLine script, cache file, refresh script) |

Inside the Claude addon:
- `is_claude(pane)`: walks up the process tree, because Windows has no foreground process group.
- `window_has_claude`
- `show(window, st, items, w)`: sets the right status and records its width in `st.right_w`.
- `refresh(window)`: the body of `update-status`, callable straight from key callbacks.
- **Tab style** section: `TAB_STYLE = index_icons` (backups `slant_icons`, `index_only`). Browser-style sizing in `tab_budget` / `tab_width` (`RESERVE`, `CAP`, `ACTIVE_MIN`). `claude_title(tab)` marks a tab as Claude if **any** pane in it runs Claude. `bar_color(cfg)` reads the effective bar colour.

## F9 preview pack: the template

Two kinds, depending on what is being previewed.

### A. Config settings (colours, cursor, background, opacity...): per window, through overrides

```lua
-- ---- XYZ PREVIEW (temporary): F9 / Shift+F9 cycle ... in this window only ----
do
    local OPTIONS = {
        { name = "current" },                      -- option 1 is always "no change"
        { name = "bar blink", default_cursor_style = "BlinkingBar" },
        -- ...
    }
    local idx = {} -- window id -> option index
    local function cycle(step)
        return wezterm.action_callback(function(window, _)
            local id = window:window_id()
            local i = ((idx[id] or 1) - 1 + step) % #OPTIONS + 1
            idx[id] = i
            local o = OPTIONS[i]
            local ov = window:get_config_overrides() or {}   -- keep other overrides (Ctrl+Shift+B uses .background)
            ov.default_cursor_style = o.default_cursor_style -- nil = back to the config's value
            window:set_config_overrides(ov)
            window:set_left_status(wezterm.format({ { Foreground = { Color = "#6e6a86" } },
                { Text = string.format(" [%d/%d %s] ", i, #OPTIONS, o.name) } }))
        end)
    end
    table.insert(config.keys, { key = "F9", mods = "NONE", action = cycle(1) })
    table.insert(config.keys, { key = "F9", mods = "SHIFT", action = cycle(-1) })
end
-- ---- END XYZ PREVIEW ----
```

Rules:
- **`colors` in the overrides replaces the whole `config.colors` table.** Copy `config.colors` (and `config.colors.tab_bar` if it changes) into a new table, then change the copy. Otherwise selection and tab bar colours are lost.
- Set every key the pack touches on **every** option, to the value or `nil`. Stale values from an earlier option would otherwise stay.
- Clear leftovers from earlier experiments in that window too (for example `ov.window_decorations = nil`).
- Place the block before `-- Native Windows shell`. It must come after `config.colors` / `config.background` exist, because options may copy them.

### B. Event-driven drawing (tab titles, right status): a shared index plus redraw

`format-tab-title` gets no window, so it can't read a per-window value. Use `wezterm.GLOBAL.<name>` (shared by all windows, survives a config reload). The style functions sit in a table (`STYLES[i].fn(t)`), and the existing handler calls the selected one. The key callback updates the GLOBAL and sets the label:
- **Tabs:** setting the left status (or any override) redraws the tab bar straight away.
- **Status bar:** call `refresh(window)` directly so the user doesn't wait for the 5-second tick, and clear `st.shown` first if needed.

Per-style config settings (`tab_max_width`, `show_new_tab_button_in_tab_bar`) still go through `set_config_overrides` in the callback.

### Making it permanent
- Keep only the chosen option, written directly in its section. Add a commented-out backup line (`-- config.x = ...  -- backup: ...`) or a `local A = ...` / `local B = ...` pair with a `config.x = A` / `-- config.x = B` switch.
- Add a comment that says what each knob does and how to switch back.
- Delete the preview block, the F9 `table.insert`s and anything only the preview used.
- Tell the user that windows where they pressed F9 **keep the preview overrides and the `[n/N]` label until closed**, since reloading doesn't clear them. Closing the window does.

## Testing without seeing the screen

The agent can't see WezTerm, so check everything from the command line. Put scratch files in the session scratchpad, not next to the config.

1. **Does the config load?** `wezterm show-keys --lua`. Grep for `'F9'` (present or gone as expected) **and for the user's Ctrl+Shift+B** (`key = 'B', mods = 'CTRL'`). A broken config quietly falls back to the defaults, so a missing custom key means a Lua error. Also grep for `rror`.
2. **Are the values valid?** A scratch config that assigns the values to a fresh `wezterm.config_builder()` inside `pcall`. The builder rejects unknown keys and bad values. Run it with `wezterm --config-file <scratch.lua> show-keys` and print results with `wezterm.log_error("TAG ...")`, then grep for the tag.
3. **Do the glyphs and colours exist?** `pcall(function() return wezterm.nerdfonts.<name> end)` and `wezterm.color.parse("rgba(...)")`.
4. **Do the event handlers work?** A harness that captures them. Monkeypatch `wezterm.on` before `dofile`-ing the real config, then call the handlers with fake objects:
   ```lua
   local wezterm = require("wezterm")
   local handlers, real_on = {}, wezterm.on
   wezterm.on = function(name, fn) handlers[name] = fn end
   -- stub mux lookups the code uses (window width, panes, process info):
   wezterm.mux.get_tab = function(id) return {
       get_size = function() return { cols = 120 } end,
       panes = function() return { fake_pane } end,
       window = function() return { window_id = function() return 1 end } end } end
   wezterm.mux.get_pane = function(id) return fake_pane end
   local config = dofile(os.getenv("WEZTERM_CONFIG_FILE")) -- the real config
   wezterm.on = real_on
   local out = handlers["format-tab-title"](tab, tabs, {}, config, false, 26)
   local txt = wezterm.format(out):gsub("\27%[[%d;:]*m", "")   -- strip colour codes
   wezterm.log_error("TAB [" .. txt .. "] w=" .. wezterm.column_width(txt))
   return config
   ```
   Fake panes need `pane_id()`, `get_title()`, `get_foreground_process_name()` and `get_foreground_process_info()` (returning `{ executable = "C:/x/claude.exe", ppid = 0 }` to look like Claude). A fake window for `update-status` needs `window_id`, `is_focused`, `active_tab():get_size()`, `mux_window():tabs()` and `set_right_status`, which captures the output. That runs the real usage bar against the real cache file.
   - Check the widths: tabs plus the right status must fit in the window's columns. Test 1–30 tabs at 60/80/120/200 columns. Overlap only in impossible cases (20+ tabs in 60 columns) is accepted.
5. Tell the user honestly which parts were tested this way and which only they can judge on screen.

## WezTerm gotchas we've hit

- **Only the first `format-tab-title` handler runs.** All tab drawing lives in the Claude addon. Don't register a second one.
- **WezTerm shrinks tabs only once they overflow the whole bar.** It ignores the right status and then cuts tabs off. Hence the custom `tab_budget` = window columns − `st.right_w` − `RESERVE`. The left-status label is not counted, so a preview label can push the last tab a few cells over; accepted because it's temporary. Anything that changes the right status must update `st.right_w`, which `show()` does.
- **`win32_system_backdrop` (Acrylic/Mica/Tabbed) brings the Windows min/max/close buttons back** with `window_decorations = "RESIZE"`. `"NONE"` hides them but cuts the window off. The user liked the Tabbed *colours* (taken from their desktop wallpaper), so the fix was a WezTerm `Gradient` background layer instead of a backdrop.
- Background `Gradient` layers: `{ source = { Gradient = { colors = {...}, orientation = { Radial = { cx, cy, radius } } or { Linear = { angle } }, noise = 48 } }, width = "100%", height = "100%", opacity = ... }`. Layers stack bottom to top.
- `config.background` layers vs `window_background_opacity`: with layers set, each layer's opacity decides the look. `background = {}` (no layers) was used to let `window_background_opacity` decide. The builder accepts it, but how it behaves on screen was never confirmed.
- `format-tab-title`'s 4th argument is the effective config (window overrides included). Read the bar colour from it (`bar_color(cfg)`) so tabs match an overridden bar.
- Claude Code puts its own spinner glyph (`✳`/`✻`) at the start of its pane title. Claude tabs show that glyph instead of an icon. The usage bar already has a ✻, so don't add another.
- Programs (nvim, Claude Code) can set their own cursor shape. Compare cursor options at a plain PowerShell prompt.
- **Ctrl+Shift+B sets `overrides.background` to nil or to a plain colour.** During a background preview, pressing it throws the preview away until the next F9. Warn the user, or make the preview's options go through the same override.
- `config.colors.tab_bar` colours the whole bar only because `use_fancy_tab_bar = false` (retro bar). The fancy bar takes its background from `window_frame` instead, and the tab drawing here assumes the retro bar.
- A preview of type B leaves its `wezterm.GLOBAL.<name>` behind (it survives reloads). Give each new preview a fresh name so an old index doesn't leak in.
- `wezterm.on` handlers and `config.keys` from earlier blocks: a preview must `table.insert` into `config.keys`, never reassign it.

## Editing gotchas (Windows)

- `wezterm.lua` uses **CRLF** line endings in the working copy. Git Bash `sed -i` quietly converted the whole file to LF once. For anything beyond a one-line change, use the Edit tool, or a small Python script that detects the line ending and splits on it (see the scratchpad `splice.py` / `cut-preview.py` pattern: find unique marker lines, `assert` exactly one match, replace the range, write the bytes back with the same line ending). Afterwards, check with Python that the file has no bare LF.
- PowerShell mangles quotes in `python -c "..."`. Put Python in a `.py` file in the scratchpad and run `python -I script.py args`.
- Write scratch Lua as UTF-8 **without** BOM (`[IO.File]::WriteAllText(path, text, (New-Object Text.UTF8Encoding $false))` in PowerShell, or a heredoc in Bash).
- Before big splices, make sure the config is committed (or the user is fine with `git diff` as the record).

## Ideas the user has seen but not adopted

- **Motivational quote** to the left of the Claude bar: 7 formats (dim italic, orange ❝ ❞, icon, divider...), 12 correctly credited short quotes rotating every 30 minutes, hidden when quote + bar > 60% of the width. They liked it but dropped it "for now". Re-adding means putting the quote items in front of `bar` in `show()` and adding the quote width to `st.right_w`.
- Other ideas offered and not yet tried: a window border that turns orange while Claude runs, colour scheme cycling, fonts (JetBrains Mono comes with WezTerm, ligatures, `line_height`), clock or folder in the right status, pane divider styling.
