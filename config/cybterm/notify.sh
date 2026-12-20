#!/bin/sh
# Уведомление о завершении долгой команды (вызывает kitty: $1 команда, $2 код выхода)
command -v notify-send >/dev/null 2>&1 || exit 0
cmd=$(printf '%s' "$1" | cut -c1-80)
if [ "$2" = "0" ]; then
  notify-send -a CybTerm -i cybterm "✓ Готово" "$cmd"
else
  notify-send -a CybTerm -i cybterm -u critical "✗ Ошибка (код $2)" "$cmd"
fi
