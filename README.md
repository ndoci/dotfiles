# dotfiles

My personal development environments across macOS and Windows,
primarily configured for agentic software development.

Built around a terminal-first, keyboard-driven workflow with
WezTerm and Neovim.

## Environment

| Component | macOS | Windows |
|-----------|-------|---------|
| Terminal | WezTerm | WezTerm |
| Editor | Neovim | Neovim |
| Shell | Zsh | PowerShell / WSL |
| Coding agents | Claude Code, Codex | Claude Code, Codex |

## Repository structure

```text
.
├── macos/
│   ├── nvim/init.lua
│   └── wezterm/wezterm.lua
└── windows/
    ├── claude/             # scripts behind the WezTerm Claude usage bar
    ├── nvim/               # init.lua + lazy-lock.json (lazy.nvim)
    └── wezterm/            # wezterm.lua, wezterm.md (agent guide), background.jpg
```

## Installation

### macOS

Install Neovim, WezTerm and Hack Nerd Font with [Homebrew](https://brew.sh/).

```sh
brew install neovim
brew install --cask wezterm font-hack-nerd-font
```

WezTerm includes Rosé Pine Moon. Neovim uses [Rosé Pine](https://github.com/rose-pine/neovim)
and [render-markdown.nvim](https://github.com/MeanderingProgrammer/render-markdown.nvim)
as native packages. Install them once before starting Neovim.

```sh
git clone https://github.com/rose-pine/neovim.git \
  ~/.local/share/nvim/site/pack/themes/opt/rose-pine
git clone https://github.com/MeanderingProgrammer/render-markdown.nvim.git \
  ~/.local/share/nvim/site/pack/plugins/start/render-markdown.nvim
```

My WezTerm shortcuts assume Control and Command are swapped in macOS
Keyboard settings. Review the [keybindings](macos/wezterm/wezterm.lua) if you use the defaults.

Back up any existing configs first. The copy commands skip files that already exist.

```sh
git clone https://github.com/ndoci/dotfiles.git ~/dotfiles
mkdir -p ~/.config/nvim
cp -n ~/dotfiles/macos/nvim/init.lua ~/.config/nvim/init.lua
cp -n ~/dotfiles/macos/wezterm/wezterm.lua ~/.wezterm.lua
```

### Windows

Install WezTerm, Neovim and Hack Nerd Font (download it from
[Nerd Fonts](https://www.nerdfonts.com/font-downloads) and install for your user).

```powershell
winget install wez.wezterm Neovim.Neovim
```

The configs run straight from the clone, so edits show up in `git status`.
Neovim plugins install themselves through [lazy.nvim](https://github.com/folke/lazy.nvim)
on first start, pinned by `lazy-lock.json`.

```powershell
git clone https://github.com/ndoci/dotfiles.git $HOME\dotfiles

# WezTerm: point it at the repo config (takes precedence over ~/.wezterm.lua)
[Environment]::SetEnvironmentVariable('WEZTERM_CONFIG_FILE', "$HOME\dotfiles\windows\wezterm\wezterm.lua", 'User')

# Neovim: junction the config folder to the repo (no admin needed).
# Move any existing %LOCALAPPDATA%\nvim out of the way first.
cmd /c mklink /J "%LOCALAPPDATA%\nvim" "%USERPROFILE%\dotfiles\windows\nvim"
```

Close every WezTerm window, then relaunch it. A new window in a running WezTerm
keeps the old config.

Shortcuts: Ctrl+Shift+B switches the background to a plain colour and back;
right-click pastes.

#### Claude Code usage bar (optional)

`wezterm.lua` shows Claude Code's 5-hour and 7-day usage in the tab bar while Claude runs.
It needs Python (with `pythonw`) on `PATH` and this entry in `~/.claude/settings.json`:

```json
"statusLine": {
  "type": "command",
  "command": "python C:/Users/<you>/dotfiles/windows/claude/write-usage-cache.py"
}
```

Without it the bar falls back to running `claude -p "/usage"` occasionally, or stays hidden.

#### Editing with an agent

[`windows/wezterm/wezterm.md`](windows/wezterm/wezterm.md) is the guide I give coding agents
before they touch the WezTerm config: layout, a live preview workflow, how to test without
seeing the screen, and gotchas. It's tuned to my preferences; adapt it to yours.
