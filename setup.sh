#!/usr/bin/env sh
# Install packages and symlink the dotfiles into place. Safe to re-run:
# existing symlinks are replaced, real files are moved aside to *.backup.

set -eu

DOTFILES="$(cd "$(dirname "$0")" && pwd)"

link() {
  src="$DOTFILES/$1"
  dest="$2"

  if [ ! -e "$src" ]; then
    echo "skip   $1 (not in repo)"
    return
  fi

  mkdir -p "$(dirname "$dest")"

  if [ -e "$dest" ] && [ ! -L "$dest" ]; then
    backup="$dest.backup"
    [ -e "$backup" ] && backup="$dest.backup.$(date +%Y%m%d%H%M%S)"
    mv "$dest" "$backup"
    echo "backup $dest -> $backup"
  fi

  ln -sfn "$src" "$dest"
  echo "link   $dest -> $src"
}

if command -v brew >/dev/null 2>&1; then
  echo "Installing Homebrew bundle"
  brew bundle --file="$DOTFILES/homebrew/Brewfile"
else
  echo "Homebrew not found, skipping brew bundle (https://brew.sh)"
fi

echo "Linking files in ~"
link homebrew/Brewfile   "$HOME/.Brewfile"
link gitignore_global    "$HOME/.gitignore_global"
link pdbrc               "$HOME/.pdbrc"
link pryrc               "$HOME/.pryrc"
link pylint.rc           "$HOME/.pylintrc"
link tmux.conf           "$HOME/.tmux.conf"
link vimrc               "$HOME/.vimrc"
link vim                 "$HOME/.vim"

echo "Linking files in ~/.config"
link config/fish          "$HOME/.config/fish"
link config/bat           "$HOME/.config/bat"
link config/starship.toml "$HOME/.config/starship.toml"
link config/alacritty.toml "$HOME/.config/alacritty/alacritty.toml"
link config/config        "$HOME/.config/ghostty/config"
link ghostty/themes       "$HOME/.config/ghostty/themes"
link git/attributes       "$HOME/.config/git/attributes"
link ruff.toml            "$HOME/.config/ruff/ruff.toml"
link solargraph/config.yml "$HOME/.config/solargraph/config.yml"

echo "Linking Neovim"
link init.lua "$HOME/.config/nvim/init.lua"
link vim/lua  "$HOME/.config/nvim/lua"

if command -v lazygit >/dev/null 2>&1; then
  link config/lazygit/config.yml "$(lazygit --print-config-dir)/config.yml"
fi

# Include the shared gitconfig from ~/.gitconfig so name, email and
# signing key stay machine-local. Skip if ~/.gitconfig already is it.
if [ "$(readlink "$HOME/.gitconfig" 2>/dev/null || true)" != "$DOTFILES/gitconfig" ]; then
  if ! git config --global --get-all include.path | grep -qxF "$DOTFILES/gitconfig"; then
    git config --global --add include.path "$DOTFILES/gitconfig"
    echo "added  include.path $DOTFILES/gitconfig to ~/.gitconfig"
  fi
fi

if command -v swiftc >/dev/null 2>&1; then
  src="$DOTFILES/tools/aicommit.swift"
  bin="$DOTFILES/bin/aicommit"
  if [ ! -x "$bin" ] || [ "$src" -nt "$bin" ]; then
    echo "Building aicommit"
    swiftc -O "$src" -o "$bin" || echo "aicommit build failed (needs macOS 26 with Apple Intelligence)"
  fi
fi

if command -v fish >/dev/null 2>&1; then
  echo "Installing fish plugins"
  fish -c "fisher update" || echo "fisher update failed"
fi

echo "Done"
