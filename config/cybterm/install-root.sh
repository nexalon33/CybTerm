#!/bin/sh
# Копирует конфиги CybTerm руту (копии, а не симлинки — рут не должен читать файлы, доступные на запись обычному юзеру).
# Запуск: sudo ~/.config/cybterm/install-root.sh
set -eu

if [ "$(id -u)" -ne 0 ]; then
  echo "Запусти через sudo: sudo $0" >&2
  exit 1
fi

if [ -n "${SUDO_USER:-}" ] && [ "$SUDO_USER" != "root" ]; then
  USER_HOME=$(getent passwd "$SUDO_USER" | cut -d: -f6)
else
  USER_HOME="$HOME"
fi

ZSHRC_SRC="$USER_HOME/.config/cybterm/zshrc"
NANORC_SRC="$USER_HOME/.config/nano/nanorc"

if [ ! -f "$ZSHRC_SRC" ] || [ ! -f "$NANORC_SRC" ]; then
  echo "Не найдены конфиги CybTerm в $USER_HOME/.config/" >&2
  exit 1
fi

install -m 644 -o root -g root "$ZSHRC_SRC" /root/.zshrc
install -d -m 755 -o root -g root /root/.config/nano
install -m 644 -o root -g root "$NANORC_SRC" /root/.config/nano/nanorc
echo "OK: /root/.zshrc и /root/.config/nano/nanorc обновлены"
