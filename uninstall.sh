#!/usr/bin/env bash
# Удаление конфигов и ярлыков CybTerm (системные пакеты kitty/zsh/nano не удаляются)
set -euo pipefail

echo "Удаляю конфиги и ярлыки CybTerm..."

rm -rf "$HOME/.config/cybterm"
rm -f "$HOME/.config/kitty/kitty.conf" \
      "$HOME/.config/kitty/tab_bar.py" \
      "$HOME/.config/kitty/open_path.py" \
      "$HOME/.config/kitty/smart_keys.py"
rm -f "$HOME/.config/nano/nanorc"
rm -f "$HOME/.local/share/applications/cybterm.desktop" \
      "$HOME/.local/share/applications/kitty.desktop"
rm -f "$HOME/.local/share/icons/hicolor/scalable/apps/cybterm.svg"

if [ -f "$HOME/.config/xdg-terminals.list" ] && grep -qx 'cybterm.desktop' "$HOME/.config/xdg-terminals.list"; then
  rm -f "$HOME/.config/xdg-terminals.list"
fi

if [ -f "$HOME/.zshrc" ]; then
  tmp_zshrc="$(mktemp)"
  grep -Fv 'source ~/.config/cybterm/zshrc' "$HOME/.zshrc" > "$tmp_zshrc" || true
  mv "$tmp_zshrc" "$HOME/.zshrc"
fi

command -v update-desktop-database >/dev/null 2>&1 && update-desktop-database "$HOME/.local/share/applications" 2>/dev/null || true
command -v gtk-update-icon-cache >/dev/null 2>&1 && gtk-update-icon-cache -f -t "$HOME/.local/share/icons/hicolor" 2>/dev/null || true

echo "Готово: CybTerm удален. Если до установки делался бэкап, он лежит в ~/.config/cybterm-backup-*"
