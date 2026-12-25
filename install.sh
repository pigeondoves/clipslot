#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "[1/6] Installing system dependencies..."
if command -v apt-get >/dev/null 2>&1; then
    sudo apt-get update -qq
    sudo apt-get install -y -qq python3-gi gir1.2-gtk-3.0 python3-xlib xclip xdotool
fi

echo "[2/6] Installing /usr/local/bin/clipslot..."
sudo install -m 0755 "$REPO_DIR/bin/clipslot" /usr/local/bin/clipslot

echo "[3/6] Installing man page..."
sudo mkdir -p /usr/local/share/man/man1
sudo cp -f "$REPO_DIR/man/clipslot.1" /usr/local/share/man/man1/clipslot.1
sudo gzip -f /usr/local/share/man/man1/clipslot.1
sudo mandb -q 2>/dev/null || true

echo "[4/6] Configuring desktop autostart..."
mkdir -p "$HOME/.config/autostart"
cat << 'DESKTOP' > "$HOME/.config/autostart/clipslot.desktop"
[Desktop Entry]
Type=Application
Name=Clipslot Dual Clipboard Daemon
Comment=Intercepts Ctrl+V in Firefox to paste Image + Text slots atomically
Exec=/usr/local/bin/clipslot daemon
Hidden=false
NoDisplay=false
X-GNOME-Autostart-enabled=true
DESKTOP
chmod 644 "$HOME/.config/autostart/clipslot.desktop"

echo "[5/6] Configuring ~/.zshrc auto-capture hook..."
if [ -f "$HOME/.zshrc" ]; then
    python3 -c '
import pathlib
zshrc = pathlib.Path.home() / ".zshrc"
src = zshrc.read_text(encoding="utf-8")
marker = "# === CLEAN DUAL-SLOT CLIPBOARD ENGINE ==="
idx = src.find(marker)
if idx != -1:
    src = src[:idx].rstrip()
hook = """
# === CLEAN DUAL-SLOT CLIPBOARD ENGINE ===
alias c="tocb"
alias toimg="clipslot img"

tocb() {
  local tmp=$(mktemp /dev/shm/clipslot_cmd.XXXXXX)
  "$@" 2>&1 | tee "$tmp"
  printf "\\n[конец буфера обмена - влезло всё]\\n" >> "$tmp"
  clipslot text "$tmp"
  rm -f "$tmp"
  echo "[конец буфера обмена - влезло всё]"
}

if [[ -z "$_CB_HOOK_LOADED" ]]; then
  _CB_HOOK_LOADED=1
  _cb_active=0
  _cb_preexec() {
    case "$1" in
      ""|tocb*|c\\ *|toimg*|clipslot*|vi\\ *|vim\\ *|nano\\ *|less\\ *|more\\ *|man\\ *|top*|htop*|ssh\\ *|tmux*|screen*|exec\\ *) return ;;
    esac
    : > /dev/shm/clipslot/text.txt
    exec 3>&1 4>&2
    exec > >(tee -a /dev/shm/clipslot/text.txt) 2>&1
    _cb_active=1
  }
  _cb_precmd() {
    if [[ $_cb_active -eq 1 ]]; then
      exec 1>&3 2>&4 3>&- 4>&-
      _cb_active=0
      sleep 0.04
      local sz=$(wc -c < /dev/shm/clipslot/text.txt 2>/dev/null || echo 0)
      if [[ $sz -gt 0 ]]; then
        printf "\\n[конец буфера обмена - влезло всё]\\n" >> /dev/shm/clipslot/text.txt
        clipslot text /dev/shm/clipslot/text.txt
      fi
    fi
  }
  autoload -Uz add-zsh-hook
  add-zsh-hook preexec _cb_preexec
  add-zsh-hook precmd _cb_precmd
fi

if ! pgrep -f "/usr/local/bin/clipslot daemon" >/dev/null 2>&1; then
  nohup /usr/local/bin/clipslot daemon >>/dev/shm/clipslot/daemon.log 2>&1 &!
fi
"""
zshrc.write_text(src + hook, encoding="utf-8")
'
fi

echo "[6/6] Starting clipslot daemon..."
mkdir -p /dev/shm/clipslot
nohup /usr/local/bin/clipslot daemon >>/dev/shm/clipslot/daemon.log 2>&1 &
sleep 0.3
/usr/local/bin/clipslot status
echo "Installation complete! Run 'man clipslot' or 'clipslot --help' for usage."
