#!/usr/bin/env bash
set -u
set -o pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_FILE="$SCRIPT_DIR/config.env"

if [ -f "$CONFIG_FILE" ]; then
  . "$CONFIG_FILE"
fi

RDP_HOST="${RDP_HOST:-}"
RDP_DOMAIN="${RDP_DOMAIN:-}"
RDP_USER="${RDP_USER:-}"
RDP_SIZE="${RDP_SIZE:-1920x1080}"
VPN_INTERFACE="${VPN_INTERFACE:-tunsnx}"

if [ -z "$RDP_HOST" ] || [ -z "$RDP_USER" ]; then
  echo "[!] Faltan RDP_HOST o RDP_USER en $CONFIG_FILE"
  [ -t 0 ] && read -r -p "Pulsa Enter para cerrar..." _
  exit 1
fi

if ! ip -4 -o addr show dev "$VPN_INTERFACE" 2>/dev/null | grep -q 'inet '; then
  echo "[!] La VPN no esta conectada. Lanza primero el acceso VPN."
  [ -t 0 ] && read -r -p "Pulsa Enter para cerrar..." _
  exit 1
fi

SESSION_TYPE="${XDG_SESSION_TYPE:-}"
if [ -z "$SESSION_TYPE" ] && [ -n "${WAYLAND_DISPLAY:-}" ]; then
  SESSION_TYPE="wayland"
fi
if [ -z "$SESSION_TYPE" ]; then
  SESSION_TYPE="x11"
fi

if [ "$SESSION_TYPE" = "wayland" ] && command -v wlfreerdp3 >/dev/null 2>&1; then
  RDP_BIN="wlfreerdp3"
elif command -v xfreerdp3 >/dev/null 2>&1; then
  RDP_BIN="xfreerdp3"
elif command -v xfreerdp >/dev/null 2>&1; then
  RDP_BIN="xfreerdp"
else
  echo "[!] Instala freerdp3-x11 (X11) o freerdp3-wayland (Wayland)."
  [ -t 0 ] && read -r -p "Pulsa Enter para cerrar..." _
  exit 1
fi

ARGS=(/v:"$RDP_HOST" /u:"$RDP_USER" /size:"$RDP_SIZE" +smart-sizing +f /cert:ignore +clipboard)
if [ -n "$RDP_DOMAIN" ]; then
  ARGS+=(/d:"$RDP_DOMAIN")
fi

"$RDP_BIN" "${ARGS[@]}"
STATUS=$?
if [ -t 0 ]; then
  echo
  read -r -p "RDP cerrado (codigo $STATUS). Pulsa Enter para cerrar..." _
fi
