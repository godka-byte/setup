#!/usr/bin/env bash
# Copia as configs atuais do Omarchy (incluindo tema e fonte) para esta pasta
set -e
DIR="$(cd "$(dirname "$0")" && pwd)"
ITEMS=(omarchy hypr alacritty foot kitty ghostty btop lazygit starship.toml git nvim tmux mpv imv
  xdg-terminals.list environment.d chromium-flags.conf mimeapps.list hyprland-mimeapps.list
  gtk-3.0 gtk-4.0 fcitx5 user-dirs.dirs)
for i in "${ITEMS[@]}"; do
  [ -e "$HOME/.config/$i" ] && rsync -a --delete --exclude='*.bak.*' "$HOME/.config/$i" "$DIR/config/"
done
omarchy theme current > "$DIR/theme.txt"
omarchy font current  > "$DIR/font.txt"
pacman -Qqe > "$DIR/pacman-explicit.txt"
echo "Backup feito em $DIR (tema: $(cat "$DIR/theme.txt"), fonte: $(cat "$DIR/font.txt"))"
