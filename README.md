# dotfiles

My MacOS configuration files.

- [Neogurt](https://github.com/williamhCode/neogurt) (native Neovim frontend)
- [Neovim](https://neovim.io/) (editor)
- [kitty](https://sw.kovidgoyal.net/kitty/) (terminal emulator)
- [fish](https://fishshell.com/) (shell)
- [Sioyek](https://sioyek.info/) (pdf viewer with vimtex sync)
- [OmniWM](https://omniwm.app/) (window manager and status bar replacement)
- [skhd.zig](https://github.com/jackielii/skhd.zig) (hotkey daemon)
  <br/><br/>

Best effort to use [Nord](https://www.nordtheme.com/) wherever possible

### Installation

1. Install [Homebrew](https://brew.sh/).
2. Clone this repository and run the bootstrap script:

   ```bash
   git clone https://github.com/Xiione/dotfiles.git ~/dotfiles
   cd ~/dotfiles
   ./script/bootstrap
   ```

3. Install [Oh My Fish](https://github.com/oh-my-fish/oh-my-fish), `bobthefish`, and the Nord theme.

### OmniWM KeePassXC widget

To build the provider executable:

```sh
nord="$HOME/.config/omniwm/shell/nord"
mkdir -p "$nord/fonts"
cp "$HOME/Library/Fonts/sketchybar-app-font.ttf" "$nord/fonts/"
make -C "$nord" keepassxc
"$nord/widgets/keepassxc/keepassxc-provider" --status
```

Use `make -B -C "$nord" keepassxc` to rebuild after switching Xcode versions.
OmniWM and MacOS will probably ask you to (re)approve the executable when it changes.

### Codex notifications

When `~/.codex/bin/codex-notify` is configured as Codex's notification command, clicking a completion notification focuses the sidekick running the thread that produced it. Add Thread ID anywhere in Codex's `/statusline` to suppress the notifs when the particular thread is already focused.

`CODEX_NOTIFY_ACTION` can be `activate-codex`, `open-cwd`, `reveal-cwd`, or `none`

### Homebrew maintenance

Check or explicitly upgrade this repo's dependencies with:

```bash
HOMEBREW_BUNDLE_NO_UPGRADE=1 brew bundle check --file Brewfile
brew bundle upgrade --file Brewfile
```

Put machine-specific `brew`, `cask`, and `tap` entries in the gitignored `Brewfile.local`.

To upgrade separately:

```bash
brew bundle upgrade --file Brewfile.local
```
