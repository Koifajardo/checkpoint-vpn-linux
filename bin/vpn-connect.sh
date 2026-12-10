#!/usr/bin/env bash
set -u
set -o pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_FILE="$SCRIPT_DIR/config.env"
APP_LOG="${XDG_RUNTIME_DIR:-/tmp}/vpn-connect.log"
CSHELL_LOG="/var/log/cshell/cshell.elg"
CSHELL_LAUNCHER="/usr/bin/cshell/launcher"
WAIT="${VPN_WAIT:-180}"

exec > "$APP_LOG" 2>&1
echo "===== $(date '+%F %T') VPN ====="

if [ -f "$CONFIG_FILE" ]; then
  . "$CONFIG_FILE"
fi

PORTAL_URL="${PORTAL_URL:-}"
VPN_INTERFACE="${VPN_INTERFACE:-tunsnx}"
RDP_HOST="${RDP_HOST:-}"

if [ -z "$PORTAL_URL" ]; then
  echo "[!] Falta PORTAL_URL en $CONFIG_FILE"
  exit 1
fi

if [ -z "${DBUS_SESSION_BUS_ADDRESS:-}" ] && [ -S "/run/user/$(id -u)/bus" ]; then
  export DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$(id -u)/bus"
fi

notify() {
  local title="$1" body="${2:-}" urgency="${3:-normal}"
  if command -v notify-send >/dev/null 2>&1; then
    notify-send -a "VPN" -u "$urgency" "$title" "$body" || true
  elif command -v zenity >/dev/null 2>&1; then
    zenity --info --title="$title" --text="$body" --timeout=6 >/dev/null 2>&1 &
  fi
}

if ip -4 -o addr show dev "$VPN_INTERFACE" 2>/dev/null | grep -q 'inet '; then
  IP=$(ip -4 -o addr show dev "$VPN_INTERFACE" | awk '{print $4}' | cut -d/ -f1 | head -1)
  notify "VPN ya conectada" "IP $IP"
  exit 0
fi

if ! pgrep -f 'CShell.jar' >/dev/null 2>&1; then
  if [ -x "$CSHELL_LAUNCHER" ]; then
    echo "[*] Iniciando CShell detached..."
    setsid "$CSHELL_LAUNCHER" >/tmp/cshell_launcher.log 2>&1 < /dev/null &
    disown 2>/dev/null || true
    for _ in $(seq 1 15); do
      ss -tln 2>/dev/null | grep -q '14186' && break
      sleep 1
    done
  fi
fi

if ! pgrep -f 'CShell.jar' >/dev/null 2>&1; then
  echo "[!] CShell no esta corriendo."
  notify "VPN" "No se pudo iniciar CShell. Revisa /tmp/cshell_launcher.log" critical
  exit 1
fi

echo "[*] Abriendo portal..."
if command -v google-chrome >/dev/null 2>&1; then
  setsid google-chrome --incognito --new-window "$PORTAL_URL" >/dev/null 2>&1 < /dev/null &
elif command -v chromium >/dev/null 2>&1; then
  setsid chromium --incognito --new-window "$PORTAL_URL" >/dev/null 2>&1 < /dev/null &
else
  setsid xdg-open "$PORTAL_URL" >/dev/null 2>&1 < /dev/null &
fi
disown 2>/dev/null || true
notify "VPN" "Selecciona el certificado, escribe la contrasena y pulsa Connect."

echo "[*] Esperando $VPN_INTERFACE con IP (max ${WAIT}s)..."
OK=0
for ((i=0; i<WAIT; i+=2)); do
  if ip -4 -o addr show dev "$VPN_INTERFACE" 2>/dev/null | grep -q 'inet '; then
    OK=1
    break
  fi
  sleep 2
done

if [ "$OK" -eq 1 ]; then
  IP=$(ip -4 -o addr show dev "$VPN_INTERFACE" | awk '{print $4}' | cut -d/ -f1 | head -1)
  echo "[OK] VPN conectada: $IP"
  if [ -n "$RDP_HOST" ] && command -v nc >/dev/null 2>&1 && nc -z -w 4 "$RDP_HOST" 3389 >/dev/null 2>&1; then
    notify "VPN conectada" "IP $IP. RDP 3389 accesible."
  else
    notify "VPN conectada" "IP $IP."
  fi
else
  echo "[X] No se creo $VPN_INTERFACE con IP en ${WAIT}s."
  ERR=$(grep -aE 'ID: [0-9]+|Error [0-9]+|allocate' "$CSHELL_LOG" 2>/dev/null | tail -1)
  echo "[X] Ultimo error: ${ERR:-desconocido}"
  notify "VPN no conectada" "${ERR:-No se creo $VPN_INTERFACE. Revisa el portal.}" critical
fi
