#!/usr/bin/env bash
set -eo pipefail   # no -u: nvm.sh reads unset variables

# Node through nvm, in the home folder: per-project node versions, and global npm installs that need no
# root. .bashrc already loads nvm when it is there. PROFILE=/dev/null keeps nvm's installer from adding
# its lines to .bashrc, which is a link into this repo.
NVM_VERSION=v0.42.0
NODE_VERSION=24
export NVM_DIR="$HOME/.nvm"

echo "📦 Installing nvm and node $NODE_VERSION..."

if [[ -s "$NVM_DIR/nvm.sh" ]]; then
  echo "✅ nvm already installed"
else
  curl -fsSL "https://raw.githubusercontent.com/nvm-sh/nvm/$NVM_VERSION/install.sh" | PROFILE=/dev/null bash
fi

# --no-use: loading nvm with no node installed yet would otherwise end with an error.
. "$NVM_DIR/nvm.sh" --no-use
# Only when no node of this major is here yet: `nvm install 24` on a machine that has 24.x would fetch the
# newest 24.x beside it and move the default, leaving the global npm packages behind in the old one.
if nvm ls "$NODE_VERSION" >/dev/null 2>&1; then
  echo "✅ node $NODE_VERSION already installed"
else
  nvm install "$NODE_VERSION"
fi
nvm alias default "$NODE_VERSION"

echo "✅ node installed. Version:"
node --version
