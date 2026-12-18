#!/usr/bin/env bash
# Restaura as configs em outro PC com Omarchy ja instalado
set -e
DIR="$(cd "$(dirname "$0")" && pwd)"
mkdir -p "$HOME/.config"
for p in "$DIR"/config/*; do
  n=$(basename "$p")
  [ -e "$HOME/.config/$n" ] && mv "$HOME/.config/$n" "$HOME/.config/$n.old.$(date +%s)"
done
rsync -a "$DIR/config/" "$HOME/.config/"
[ -s "$DIR/theme.txt" ] && omarchy theme set "$(cat "$DIR/theme.txt")" || true
[ -s "$DIR/font.txt" ]  && omarchy font set "$(cat "$DIR/font.txt")" || true
omarchy restart shell 2>/dev/null || true
hyprctl reload 2>/dev/null || true
echo "Restaurado. Os originais ficaram como *.old.<data>."
echo "Pacotes: so para consulta, veja pacman-explicit.txt"
