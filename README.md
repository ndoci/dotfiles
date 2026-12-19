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
└── macos/
    ├── nvim/init.lua
    └── wezterm/wezterm.lua
```

Windows configs are coming later.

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
