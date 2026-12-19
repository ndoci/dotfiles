local wezterm = require 'wezterm'
local config = wezterm.config_builder()

-- Appearance from Kun Chen's WezTerm configuration.
config.color_scheme = 'rose-pine-moon'
if wezterm.target_triple:find('apple%-darwin') then
  config.font_dirs = { wezterm.home_dir .. '/Library/Fonts' }
end
config.font = wezterm.font('Hack Nerd Font')
config.font_size = 15
config.window_background_opacity = 0.8
config.macos_window_background_blur = 50
config.hide_tab_bar_if_only_one_tab = true
config.window_decorations = 'RESIZE'

wezterm.on('window-focus-changed', function(window)
  local overrides = window:get_config_overrides() or {}
  local hsb = overrides.foreground_text_hsb
  if window:is_focused() then
    if not hsb and not overrides.window_background_opacity then return end
    overrides.foreground_text_hsb = nil
    overrides.window_background_opacity = nil
  else
    if hsb and hsb.hue == 1 and hsb.saturation == 0.25 and hsb.brightness == 0.45
      and overrides.window_background_opacity == 0.62 then return end
    overrides.foreground_text_hsb = { hue = 1, saturation = 0.25, brightness = 0.45 }
    overrides.window_background_opacity = 0.62
  end
  window:set_config_overrides(overrides)
end)

if wezterm.target_triple:find('apple%-darwin') and wezterm.gui then
  -- The keyboard's macOS settings exchange physical Ctrl and Win.
  local function swap_modifiers(bindings)
    for _, binding in ipairs(bindings) do
      binding.mods = binding.mods:gsub('%a+', { CTRL = 'SUPER', SUPER = 'CTRL' })
    end
    return bindings
  end

  -- Forward Ctrl chords to the shell or editor unless WezTerm handles them.
  local keys = { 'Space', 'Tab', 'Enter', 'Backspace', 'Escape', 'Delete', 'Insert',
    'Home', 'End', 'PageUp', 'PageDown', 'LeftArrow', 'RightArrow', 'UpArrow', 'DownArrow' }
  for code = 33, 126 do
    table.insert(keys, 'mapped:' .. string.char(code))
  end
  for i = 1, 24 do
    table.insert(keys, 'F' .. i)
  end

  local bindings = {}
  for _, extra in ipairs { '', 'SHIFT|', 'ALT|', 'SHIFT|ALT|' } do
    for _, key in ipairs(keys) do
      table.insert(bindings, {
        key = key, mods = extra .. 'SUPER',
        action = wezterm.action.SendKey { key = key, mods = extra .. 'CTRL' },
      })
    end
  end

  -- Explicit terminal actions take priority over forwarding to the pane.
  for _, binding in ipairs(swap_modifiers(wezterm.gui.default_keys())) do
    table.insert(bindings, binding)
  end
  -- Accept the Mac quote key before character translation, with either Ctrl mapping.
  local split_below = wezterm.action.SplitVertical { domain = 'CurrentPaneDomain' }
  table.insert(bindings, { key = 'F6', mods = 'NONE', action = split_below })
  table.insert(bindings, { key = 'F7', mods = 'NONE', action = wezterm.action.SplitHorizontal { domain = 'CurrentPaneDomain' } })
  for _, mods in ipairs { 'SUPER|SHIFT|ALT', 'CTRL|SHIFT|ALT' } do
    for _, key in ipairs { 'raw:39', 'phys:Quote', "mapped:'", 'mapped:"' } do
      table.insert(bindings, { key = key, mods = mods, action = split_below })
    end
  end
  config.disable_default_key_bindings = true
  config.keys = bindings
  config.key_tables = wezterm.gui.default_key_tables()
  for _, bindings_in_mode in pairs(config.key_tables) do
    swap_modifiers(bindings_in_mode)
  end
end

return config
