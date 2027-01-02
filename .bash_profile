# ~/.bash_profile
if [ -f "$HOME/.bashrc" ]; then
  . "$HOME/.bashrc"
fi

[ -f "$HOME/.cargo/env" ] && . "$HOME/.cargo/env"   # only where Rust is installed
