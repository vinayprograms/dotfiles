#!/bin/bash

test -z "$(command -v entr)" && { echo >&2 "I require entr but it's not installed.  Aborting."; exit 1; }
test -z "$(command -v fzf)" && { echo >&2 "I require fzf but it's not installed.  Aborting."; exit 1; }
test -z "$(command -v bat || command -v batcat)" && { echo >&2 "I require bat but it's not installed.  Aborting."; exit 1; }

SCRIPT_DIR=$( cd -- "$( dirname -- "$(readlink -f ${BASH_SOURCE[0]})" )" &> /dev/null && pwd )

echo "source $SCRIPT_DIR/.bash_profile" > "$HOME"/.bash_profile
echo "source $SCRIPT_DIR/.bashrc" > "$HOME"/.bashrc
touch "$HOME"/.gtdrc
echo "Please add 'ZETDIR' and 'PRJDIR' paths to $HOME/.gtdrc"

ln -sf "$HOME/.local/dotfiles/.tmux.conf" "$HOME/.tmux.conf"
ln -sf "$HOME/.local/dotfiles/.vimrc" "$HOME/.vimrc"
ln -sf "$HOME/.local/dotfiles/.inputrc" "$HOME/.inputrc"
config_home="${XDG_CONFIG_HOME:-$HOME/.config}"
nvim_config="$config_home/nvim"
if [ -e "$nvim_config" ] || [ -L "$nvim_config" ]; then
  if [ ! "$nvim_config" -ef "$SCRIPT_DIR/nvim" ]; then
    printf 'Leaving existing Neovim config untouched: %s\n' "$nvim_config" >&2
  fi
else
  mkdir -p "$config_home" && ln -s "$SCRIPT_DIR/nvim" "$nvim_config" || exit 1
fi

# Git should ignore ctags files everywhere
echo "tags" >> ~/.global_ignore
git config --global core.excludesfile $HOME/.global_ignore

