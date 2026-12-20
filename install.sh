#!/usr/bin/env bash
# CybTerm installer for Ubuntu (22.04 / 24.04 / 26.04+)
# One-command install:
#   curl -fsSL https://raw.githubusercontent.com/nexalon33/CybTerm/main/install.sh | bash
set -euo pipefail

REPO_OWNER="nexalon33"
REPO_NAME="CybTerm"
REPO_BRANCH="main"
TARBALL_URL="https://github.com/${REPO_OWNER}/${REPO_NAME}/archive/refs/heads/${REPO_BRANCH}.tar.gz"

SKIP_APT=0
SKIP_CHSH=0
SKIP_DEFAULT_TERM=0
WITH_ROOT=0

usage() {
  cat <<'EOF'
Установка CybTerm (kitty + zsh + nano) на Ubuntu.

Использование:
  ./install.sh [опции]

Опции:
  --no-apt               Не устанавливать пакеты через apt (только конфиги)
  --no-chsh              Не менять оболочку по умолчанию на zsh
  --no-default-terminal  Не назначать CybTerm терминалом по умолчанию
  --with-root            Также скопировать конфиги zsh и nano в /root
  -h, --help             Показать эту справку
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --no-apt) SKIP_APT=1 ;;
    --no-chsh) SKIP_CHSH=1 ;;
    --no-default-terminal) SKIP_DEFAULT_TERM=1 ;;
    --with-root) WITH_ROOT=1 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Неизвестная опция: $1" >&2; usage >&2; exit 1 ;;
  esac
  shift
done

if [ "$(id -u)" -eq 0 ]; then
  echo "Не запускай install.sh от root. Запускай от обычного пользователя (sudo запросится сам)." >&2
  exit 1
fi

CYAN='\033[1;36m'
GREEN='\033[1;32m'
YELLOW='\033[1;33m'
PINK='\033[1;35m'
RESET='\033[0m'

info() { printf "${CYAN}▍${RESET} %s\n" "$*"; }
ok()   { printf "${GREEN}✓${RESET} %s\n" "$*"; }
warn() { printf "${YELLOW}!${RESET} %s\n" "$*"; }

# --- 1. Найти исходники (локальная папка или скачивание архива при curl | bash) ---
TMP_DIR=""
cleanup() {
  if [ -n "$TMP_DIR" ]; then
    rm -rf "$TMP_DIR"
  fi
}
trap cleanup EXIT

SCRIPT_DIR=""
if [ -n "${BASH_SOURCE[0]:-}" ] && [ -f "${BASH_SOURCE[0]}" ]; then
  SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
fi

if [ -n "$SCRIPT_DIR" ] && [ -f "$SCRIPT_DIR/config/kitty/kitty.conf" ]; then
  SRC_DIR="$SCRIPT_DIR"
else
  info "Скачиваю ${REPO_NAME} с GitHub..."
  TMP_DIR="$(mktemp -d)"
  if command -v curl >/dev/null 2>&1; then
    curl -fsSL "$TARBALL_URL" | tar -xz -C "$TMP_DIR"
  elif command -v wget >/dev/null 2>&1; then
    wget -qO- "$TARBALL_URL" | tar -xz -C "$TMP_DIR"
  else
    echo "Нужен curl или wget для загрузки CybTerm." >&2
    exit 1
  fi
  SRC_DIR="$TMP_DIR/${REPO_NAME}-${REPO_BRANCH}"
  if [ ! -f "$SRC_DIR/config/kitty/kitty.conf" ]; then
    echo "Не удалось распаковать файлы CybTerm из архива." >&2
    exit 1
  fi
fi

# --- 2. Установка пакетов Ubuntu ---
if [ "$SKIP_APT" -eq 0 ]; then
  if ! command -v apt-get >/dev/null 2>&1; then
    warn "apt-get не найден — пропускаю установку пакетов. Убедись, что kitty, zsh, nano, python3 и JetBrains Mono установлены вручную."
  else
    info "Устанавливаю пакеты Ubuntu (потребуется sudo)..."
    sudo apt-get update -qq
    CORE_PKGS=(
      kitty
      zsh
      zsh-autosuggestions
      zsh-syntax-highlighting
      nano
      python3
      fonts-jetbrains-mono
      libnotify-bin
    )
    sudo apt-get install -y "${CORE_PKGS[@]}"

    # Дополнительные утилиты (если доступны в репозиториях текущей версии Ubuntu)
    OPT_PKGS=()
    for pkg in fzf zoxide bat; do
      if apt-cache show "$pkg" >/dev/null 2>&1; then
        OPT_PKGS+=("$pkg")
      fi
    done
    if [ "${#OPT_PKGS[@]}" -gt 0 ]; then
      sudo apt-get install -y "${OPT_PKGS[@]}" || warn "Некоторые дополнительные пакеты не установились — не критично."
    fi
    ok "Пакеты установлены"
  fi
fi

# --- 3. Бэкап существующих конфигов ---
BACKUP_DIR="$HOME/.config/cybterm-backup-$(date +%Y%m%d-%H%M%S)"
backed_up=0
backup_if_exists() {
  local target="$1"
  if [ -e "$target" ]; then
    mkdir -p "$BACKUP_DIR"
    cp -a "$target" "$BACKUP_DIR/"
    backed_up=1
  fi
}

backup_if_exists "$HOME/.config/kitty"
backup_if_exists "$HOME/.config/cybterm"
backup_if_exists "$HOME/.config/nano/nanorc"
backup_if_exists "$HOME/.zshrc"
if [ "$backed_up" -eq 1 ]; then
  info "Старые конфиги сохранены в $BACKUP_DIR"
fi

# --- 4. Копирование конфигов ---
info "Устанавливаю конфиги kitty, zsh и nano..."
mkdir -p "$HOME/.config/kitty" "$HOME/.config/cybterm" "$HOME/.config/nano"

install -m 644 "$SRC_DIR/config/kitty/kitty.conf"    "$HOME/.config/kitty/kitty.conf"
install -m 644 "$SRC_DIR/config/kitty/tab_bar.py"    "$HOME/.config/kitty/tab_bar.py"
install -m 644 "$SRC_DIR/config/kitty/open_path.py"  "$HOME/.config/kitty/open_path.py"
install -m 644 "$SRC_DIR/config/kitty/smart_keys.py" "$HOME/.config/kitty/smart_keys.py"

install -m 644 "$SRC_DIR/config/cybterm/zshrc"           "$HOME/.config/cybterm/zshrc"
install -m 755 "$SRC_DIR/config/cybterm/notify.sh"       "$HOME/.config/cybterm/notify.sh"
install -m 755 "$SRC_DIR/config/cybterm/install-root.sh" "$HOME/.config/cybterm/install-root.sh"

install -m 644 "$SRC_DIR/config/nano/nanorc" "$HOME/.config/nano/nanorc"

# Подключаем ~/.config/cybterm/zshrc из ~/.zshrc без дублирования
SOURCE_LINE='source ~/.config/cybterm/zshrc'
if [ -f "$HOME/.zshrc" ]; then
  if ! grep -Fqx "$SOURCE_LINE" "$HOME/.zshrc" && ! grep -Fq '$HOME/.config/cybterm/zshrc' "$HOME/.zshrc"; then
    tmp_zshrc="$(mktemp)"
    {
      echo '# CybTerm'
      echo "$SOURCE_LINE"
      echo ''
      cat "$HOME/.zshrc"
    } > "$tmp_zshrc"
    mv "$tmp_zshrc" "$HOME/.zshrc"
  fi
else
  {
    echo '# CybTerm'
    echo "$SOURCE_LINE"
  } > "$HOME/.zshrc"
fi
ok "Конфиги установлены"

# --- 5. Иконка и ярлык приложения ---
info "Устанавливаю иконку и ярлык CybTerm..."
ICON_DIR="$HOME/.local/share/icons/hicolor/scalable/apps"
APP_DIR="$HOME/.local/share/applications"
mkdir -p "$ICON_DIR" "$APP_DIR"

install -m 644 "$SRC_DIR/assets/cybterm.svg"        "$ICON_DIR/cybterm.svg"
install -m 644 "$SRC_DIR/assets/cybterm.desktop"    "$APP_DIR/cybterm.desktop"
install -m 644 "$SRC_DIR/assets/kitty-hide.desktop" "$APP_DIR/kitty.desktop"

command -v update-desktop-database >/dev/null 2>&1 && update-desktop-database "$APP_DIR" 2>/dev/null || true
command -v gtk-update-icon-cache >/dev/null 2>&1 && gtk-update-icon-cache -f -t "$HOME/.local/share/icons/hicolor" 2>/dev/null || true
command -v fc-cache >/dev/null 2>&1 && fc-cache -f 2>/dev/null || true
ok "Ярлык и иконка установлены"

# --- 6. Назначение терминалом по умолчанию ---
if [ "$SKIP_DEFAULT_TERM" -eq 0 ]; then
  printf 'cybterm.desktop\n' > "$HOME/.config/xdg-terminals.list"
  if command -v gsettings >/dev/null 2>&1 && gsettings list-schemas 2>/dev/null | grep -qx 'org.gnome.desktop.default-applications.terminal'; then
    if command -v xdg-terminal-exec >/dev/null 2>&1; then
      gsettings set org.gnome.desktop.default-applications.terminal exec 'xdg-terminal-exec' 2>/dev/null || true
      gsettings set org.gnome.desktop.default-applications.terminal exec-arg '--' 2>/dev/null || true
    else
      gsettings set org.gnome.desktop.default-applications.terminal exec 'kitty' 2>/dev/null || true
      gsettings set org.gnome.desktop.default-applications.terminal exec-arg '--class cybterm -e' 2>/dev/null || true
    fi
  fi
  ok "CybTerm назначен терминалом по умолчанию"
fi

# --- 7. Оболочка по умолчанию (zsh) ---
if [ "$SKIP_CHSH" -eq 0 ] && command -v zsh >/dev/null 2>&1; then
  ZSH_BIN="$(command -v zsh)"
  CURRENT_SHELL="$(getent passwd "$USER" 2>/dev/null | cut -d: -f7 || echo "${SHELL:-}")"
  if [ "$CURRENT_SHELL" != "$ZSH_BIN" ]; then
    if [ "$SKIP_APT" -eq 0 ] && command -v sudo >/dev/null 2>&1; then
      sudo chsh -s "$ZSH_BIN" "$USER" && ok "Оболочка по умолчанию изменена на $ZSH_BIN" || warn "Не удалось сменить shell автоматически. Выполни: chsh -s $ZSH_BIN"
    elif [ -t 0 ]; then
      chsh -s "$ZSH_BIN" && ok "Оболочка по умолчанию изменена на $ZSH_BIN" || warn "Не удалось сменить shell. Выполни: chsh -s $ZSH_BIN"
    else
      warn "Чтобы сделать zsh оболочкой по умолчанию, выполни: chsh -s $ZSH_BIN"
    fi
  fi
fi

# --- 8. Опционально: конфиги для root ---
if [ "$WITH_ROOT" -eq 1 ]; then
  info "Копирую конфиги CybTerm для root..."
  sudo "$HOME/.config/cybterm/install-root.sh"
fi

printf "\n${PINK}▍ CybTerm установлен!${RESET}\n"
echo "  • Запусти CybTerm из меню приложений или командой: kitty --class cybterm"
echo "  • Внутри терминала введи: cybterm help"
echo "  • Для красного промпта и удобного nano под root (sudo -i): sudo ~/.config/cybterm/install-root.sh"
