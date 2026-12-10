#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
INSTALL_DIR="${INSTALL_DIR:-$HOME/VPN_SAS}"
SESSION_TYPE="${XDG_SESSION_TYPE:-}"
if [ -z "$SESSION_TYPE" ] && [ -n "${WAYLAND_DISPLAY:-}" ]; then
  SESSION_TYPE="wayland"
fi
if [ -z "$SESSION_TYPE" ]; then
  SESSION_TYPE="x11"
fi

if [ "$SESSION_TYPE" = "wayland" ]; then
  RDP_PKG="freerdp3-wayland"
else
  RDP_PKG="freerdp3-x11"
fi

echo "Sesion detectada: $SESSION_TYPE"
echo "Cliente RDP: $RDP_PKG"

sudo apt update
if ! dpkg --print-foreign-architectures | grep -qx 'i386'; then
  sudo dpkg --add-architecture i386
  sudo apt update
fi
sudo apt install -y libnss3-tools xterm libnotify-bin libpam0g:i386 "$RDP_PKG"

EPS_INSTALLER=$(compgen -G "$REPO_DIR/packages/EPS_Ubuntu_*.sh" | head -1 || true)
if [ -n "$EPS_INSTALLER" ]; then
  echo "Ejecutando instalador EPS local..."
  sudo bash "$EPS_INSTALLER"
else
  echo "No hay instalador EPS en packages/."
  echo "Instala el cliente Check Point con el manual oficial."
fi

if [ ! -x /usr/bin/snx ] || [ ! -x /usr/bin/cshell/launcher ]; then
  echo "Aviso: no se detecta snx/cshell. Instala el cliente VPN oficial antes de usar el lanzador."
fi

mkdir -p "$INSTALL_DIR"
install -m 0755 "$REPO_DIR/bin/vpn-connect.sh" "$INSTALL_DIR/vpn-connect.sh"
install -m 0755 "$REPO_DIR/bin/rdp-connect.sh" "$INSTALL_DIR/rdp-connect.sh"

if [ ! -f "$INSTALL_DIR/config.env" ]; then
  install -m 0600 "$REPO_DIR/config.env.example" "$INSTALL_DIR/config.env"
  echo "Edita $INSTALL_DIR/config.env con tus datos."
else
  echo "Conservando $INSTALL_DIR/config.env existente."
fi

DESKTOP_DIR="$(xdg-user-dir DESKTOP 2>/dev/null || true)"
if [ -z "$DESKTOP_DIR" ]; then
  DESKTOP_DIR="$HOME/Desktop"
fi
mkdir -p "$DESKTOP_DIR"

for name in vpn-connect rdp-connect; do
  sed "s|@INSTALL_DIR@|$INSTALL_DIR|g" "$REPO_DIR/desktop/$name.desktop.in" > "$DESKTOP_DIR/$name.desktop"
  chmod +x "$DESKTOP_DIR/$name.desktop"
  if command -v gio >/dev/null 2>&1; then
    gio set "$DESKTOP_DIR/$name.desktop" metadata::trusted true 2>/dev/null || true
  fi
done

echo "Instalado en $INSTALL_DIR"
echo "Accesos directos en $DESKTOP_DIR"
