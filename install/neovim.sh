#!/usr/bin/env bash
set -euo pipefail

# Paths
DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
NVIM_BIN="/usr/local/bin/nvim"
NVIM_HOME="$HOME/.config/nvim"
NVIM_DOTFILES="$DOTFILES_DIR/.config/nvim"
LAZYVIM_STARTER_DIR="$DOTFILES_DIR/.config/nvim-upstream"
LAZYVIM_REPO="https://github.com/LazyVim/starter"
LAZYPATH="$HOME/.local/share/nvim/lazy/lazy.nvim"
TMP_DIR="$(mktemp -d)"

echo "⬇️ Installing Neovim (release tarball)..."
# The release tarball, unpacked under /opt, with a link in /usr/local/bin. Not the AppImage: its file name
# changed upstream (the old URL answers "Not Found"), and it needs FUSE. -f makes curl fail on an HTTP
# error, so a missing file stops the install here and never lands as a fake binary.
case "$(uname -m)" in
  x86_64) NVIM_ARCH=x86_64 ;;
  aarch64|arm64) NVIM_ARCH=arm64 ;;
  *) echo "Unsupported architecture for Neovim: $(uname -m)" >&2; exit 1 ;;
esac
URL="https://github.com/neovim/neovim/releases/latest/download/nvim-linux-${NVIM_ARCH}.tar.gz"
curl -fLo "$TMP_DIR/nvim.tar.gz" "$URL"
sudo rm -rf "/opt/nvim-linux-${NVIM_ARCH}"
sudo tar -C /opt -xzf "$TMP_DIR/nvim.tar.gz"
sudo ln -sfn "/opt/nvim-linux-${NVIM_ARCH}/bin/nvim" "$NVIM_BIN"
rm -rf "$TMP_DIR"
echo "✅ Neovim installed: $($NVIM_BIN --version | head -n 1)"

echo "🔧 Installing dependencies..."
sudo apt install -y \
  ripgrep \
  fd-find \
  git \
  curl \
  unzip \
  build-essential \
  python3-pip \
  zenity \
  luarocks \
  lua5.1
# luarocks + lua5.1: lazy.nvim builds some plugins' rocks with them. Without them it falls back to building
# its own (hererocks), which failed on Ubuntu 26.04 with "luarocks is required" on many plugins.

# Ensure fd is available as `fd`
if ! command -v fd >/dev/null 2>&1; then
  echo "🔗 Creating symlink: fd → fdfind"
  mkdir -p "$HOME/.local/bin"
  ln -sf "$(which fdfind)" "$HOME/.local/bin/fd"
fi

# Step 1: Pull/update LazyVim starter repo to a temporary folder
if [[ ! -d "$LAZYVIM_STARTER_DIR/.git" ]]; then
  echo "📦 Cloning LazyVim starter..."
  git clone "$LAZYVIM_REPO" "$LAZYVIM_STARTER_DIR"
else
  echo "🔁 Updating LazyVim starter..."
  git -C "$LAZYVIM_STARTER_DIR" pull --ff-only
fi

# Step 2: Sync upstream LazyVim changes into your dotfiles, EXCLUDING user/plugins
echo "🧩 Syncing LazyVim starter → $NVIM_DOTFILES (excluding your custom config)..."
rsync -a --delete \
  --exclude='.git' \
  --exclude='.gitignore' \
  --exclude='init.lua' \
  --exclude='lua/plugins/' \
  --exclude='lua/user/' \
  "$LAZYVIM_STARTER_DIR/" "$NVIM_DOTFILES/"

# Step 3: Ensure symlink ~/.config/nvim → dotfiles/.config/nvim
if [[ ! -L "$NVIM_HOME" ]]; then
  echo "🔗 Creating symlink: $NVIM_HOME → $NVIM_DOTFILES"
  rm -rf "$NVIM_HOME"
  ln -s "$NVIM_DOTFILES" "$NVIM_HOME"
else
  echo "✅ ~/.config/nvim is already symlinked"
fi

# Step 4: Bootstrap Lazy.nvim plugin manager (optional safety check)
if [[ ! -d "$LAZYPATH" ]]; then
  echo "📦 Installing Lazy.nvim plugin manager..."
  git clone --filter=blob:none https://github.com/folke/lazy.nvim.git --branch=stable "$LAZYPATH"
else
  echo "✅ Lazy.nvim already installed"
fi

# Step 5: Sync plugins
echo "📦 Syncing Lazy.nvim plugins..."
nvim --headless "+Lazy! sync" +qa

echo "✅ Neovim + LazyVim setup complete."
