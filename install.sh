#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "[1/5] Installing system dependencies..."
if command -v apt-get >/dev/null 2>&1; then
    sudo apt-get update -qq
    sudo apt-get install -y -qq python3-gi gir1.2-gtk-3.0 python3-xlib xclip xdotool
fi

echo "[2/5] Installing /usr/local/bin/clipslot..."
sudo install -m 0755 "$REPO_DIR/bin/clipslot" /usr/local/bin/clipslot

echo "[3/5] Installing man page..."
sudo mkdir -p /usr/local/share/man/man1
sudo cp -f "$REPO_DIR/man/clipslot.1" /usr/local/share/man/man1/clipslot.1
sudo gzip -f /usr/local/share/man/man1/clipslot.1
sudo mandb -q 2>/dev/null || true

echo "[4/5] Configuring desktop autostart..."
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

echo "[5/5] Starting clipslot daemon..."
nohup /usr/local/bin/clipslot daemon >/dev/null 2>&1 &
sleep 0.3
/usr/local/bin/clipslot status
echo "Installation complete! Run 'man clipslot' or 'clipslot --help' for usage."
