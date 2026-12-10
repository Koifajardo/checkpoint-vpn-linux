# VPN corporativa Check Point en Ubuntu + RDP

Guía para instalar el cliente VPN de Check Point (SNX/CShell) en Ubuntu, conectar a la VPN corporativa y acceder por RDP a un equipo de la red interna.

Probado en Ubuntu 24.04 con GNOME sobre **X11**. El instalador detecta X11 o Wayland y elige el cliente RDP correspondiente.

> Este repositorio no contiene datos personales, credenciales, certificados ni el instalador corporativo. Rellena `config.env` en tu equipo y no lo subas a Git.

## Aviso importante: Error 202 y permisos de acceso en Linux

Si la VPN funciona en Windows con el mismo certificado de la FNMT pero en Linux el cliente SNX devuelve:

```text
ID: 202 MSG:Failed to allocate IP. Please try again later.
```

**El certificado de la FNMT no es el problema.** Windows Endpoint Connect usa autenticación de máquina y otro perfil de cliente; el perfil SSL/SNX de Linux necesita que el administrador de la VPN habilite el acceso (Office Mode / pool de IP) para la identidad del certificado de la FNMT.

En el caso real, el mismo certificado de la FNMT funcionaba en Windows, pero el SAS tuvo que corregir los permisos del perfil SSL/Linux. Tras ese cambio, Linux conectó con el certificado de la FNMT que ya se tenía.

### Si el equipo es Linux

Además de solicitar la VPN, en un equipo Linux debes solicitar el **acceso a la VPN para Linux** mediante Ayuda Digital:

<https://www.sspa.juntadeandalucia.es/servicioandaluzdesalud/mics/element/r/26B8796EB40801FFA7BE001DD8C33212>

Sin esa solicitud/autorización, el perfil SSL/SNX puede no tener Office Mode/pool de IP y aparecer el Error 202 aunque el certificado de la FNMT esté bien instalado.

## Qué incluye

- `install.sh`: instala dependencias, el cliente RDP adecuado, los lanzadores y los accesos directos.
- `bin/vpn-connect.sh`: arranca CShell, abre el portal y espera a que `tunsnx` tenga IP.
- `bin/rdp-connect.sh`: comprueba la VPN y lanza RDP en 1080p a pantalla completa.
- `config.env.example`: plantilla de configuración (sin datos reales).
- `desktop/`: plantillas de los accesos directos.

## Requisitos

- Ubuntu 22.04 o 24.04 (probado en 24.04).
- Permisos de `sudo`.
- Cliente VPN oficial de Check Point (EPS/SNX/CShell) proporcionado por la organización.
- Certificado digital de la FNMT instalado, con clave privada (`.p12`/`.pfx`), válido para la VPN.
- Acceso al portal SSL de la organización.
- Google Chrome instalado (recomendado para usar el certificado de la FNMT).

## 1. Comprobar X11 o Wayland

```bash
echo "$XDG_SESSION_TYPE"
```

- `x11`: instala `freerdp3-x11`, que proporciona `xfreerdp3`.
- `wayland`: instala `freerdp3-wayland`, que proporciona `wlfreerdp3`.

En el equipo de referencia la sesión era `x11` (`ubuntu-xorg`). El `install.sh` hace esta detección automáticamente.

## 2. Instalación rápida

```bash
git clone https://github.com/<usuario>/checkpoint-vpn-linux.git
cd checkpoint-vpn-linux
chmod +x install.sh
./install.sh
```

El instalador:

1. Instala las dependencias y el cliente RDP según X11/Wayland.
2. Ejecuta el instalador EPS si existe en `packages/`.
3. Copia los lanzadores a `~/VPN_SAS`.
4. Crea `~/VPN_SAS/config.env` a partir de la plantilla.
5. Crea los accesos directos en el escritorio.

Después edita la configuración:

```bash
nano ~/VPN_SAS/config.env
```

Ejemplo de valores (sustituye todo lo que está entre `<>`):

```bash
PORTAL_URL="https://nisepvpn.juntadeandalucia.es/sslvpn/Login/Login?realm=ssl_vpn_MFA_Z_RCJdA"
VPN_INTERFACE="tunsnx"
RDP_HOST="<ip-rdp>"
RDP_DOMAIN="DMSAS"
RDP_USER="<usuario>"
RDP_SIZE="1920x1080"
```

- `PORTAL_URL`: URL completa del login SSL. Si tu organización usa varios realms, incluye `?realm=...`.
- `RDP_*`: servidor, dominio y usuario de RDP. La contraseña no se guarda; el cliente la pide al conectar.
- `RDP_SIZE`: resolución remota; por defecto 1080p.

## 3. Instalar el cliente Check Point

El cliente es propietario y no se distribuye en este repositorio. Descárgalo del portal o del manual oficial de tu organización.

Si tienes el instalador oficial (por ejemplo, un `.sh` autocontenido), puedes colocarlo en `packages/` y ejecutar `./install.sh`; el script lo lanzará con `sudo`:

```bash
mkdir -p packages
cp /ruta/al/EPS_Ubuntu_*.sh packages/
./install.sh
```

También puedes instalarlo manualmente siguiendo el manual oficial. Al terminar, comprueba:

```bash
dpkg -l cpsba-sbox
ls -l /usr/bin/snx /usr/bin/cshell/launcher
```

El agente `cpsba-sbox`, el binario `snx` y el componente Java `cshell` son los que usa esta guía. Si tu instalador solo instala el agente, instala también SNX/CShell según el manual.

### Nota sobre Ubuntu 24.04

Algunos instaladores oficiales están preparados solo para Ubuntu 22.04 y abortan en 24.04 por la comprobación de versión.

El `install.sh` detecta esta situación y, si el instalador está en `packages/`, te pide confirmación para:

1. Crear una copia parcheada en `packages/eps-patched.sh` (no modifica el original).
2. Ajustar en la copia las comprobaciones de versión para aceptar Ubuntu 24.04.
3. Ejecutar la copia con `sudo`.

Es un parche no oficial y puede fallar. Si no quieres parchear, usa Ubuntu 22.04 o pide al SAS un instalador actualizado. La copia parcheada queda dentro de `packages/`, que está ignorado por Git; no la subas. La copia y el parcheo necesitan espacio temporal adicional similar al tamaño del instalador.

Si quieres revisar la comprobación manualmente:

```bash
grep -n 'is_ubuntu_22\|-le 22' EPS_Ubuntu_*.sh
```

No subas a Git el instalador original ni una copia parcheada: contiene configuración de la organización.

## 4. Importar el certificado de la FNMT

El certificado de la FNMT debe incluir la clave privada. Chrome y Chromium usan el almacén NSS `~/.pki/nssdb`.

Importación por línea de comandos:

```bash
pk12util -d sql:$HOME/.pki/nssdb -i /ruta/al/certificado_fnmt.p12
```

También puedes usar Chrome:

1. Configuración.
2. Privacidad y seguridad.
3. Seguridad.
4. Gestionar certificados.
5. Tus certificados.
6. Importar.

Comprueba que aparece:

```bash
certutil -L -d sql:$HOME/.pki/nssdb
```

Si usas Chromium instalado como snap y no ve el certificado de la FNMT, usa Google Chrome o importa el certificado de la FNMT en el almacén que use ese navegador.

## 5. Conectar la VPN

Haz doble clic en el acceso directo **VPN Corporativa** del escritorio o ejecuta:

```bash
~/VPN_SAS/vpn-connect.sh
```

El lanzador:

- Arranca CShell de forma desacoplada (`setsid`) si no está corriendo.
- Abre Chrome en una ventana privada con el portal.
- Espera hasta 180 segundos a que `tunsnx` tenga una IP.
- Muestra notificaciones de éxito o error.

En Chrome:

1. Selecciona el certificado de la FNMT.
2. Escribe la contraseña.
3. Pulsa **Connect**.

Comprueba la conexión:

```bash
ip -4 -o addr show dev tunsnx
```

Si aparece una IP, la VPN está activa. El log está en `$XDG_RUNTIME_DIR/vpn-connect.log` o en `/tmp/vpn-connect.log`.

Cerrar una terminal o la ventana de Chrome no desconecta la VPN: CShell y Chrome se lanzan desacoplados. Si una instancia antigua de CShell se inició desde una terminal y se cae al cerrarla, reiníciala una vez con el lanzador nuevo.

## 6. Conectar por RDP

Haz doble clic en **RDP Corporativo** o ejecuta:

```bash
~/VPN_SAS/rdp-connect.sh
```

El lanzador comprueba que `tunsnx` tenga IP, elige `xfreerdp3` en X11 o `wlfreerdp3` en Wayland, y conecta en 1080p a pantalla completa. La contraseña se pide en la terminal del lanzador.

Comando manual para X11:

```bash
xfreerdp3 /v:<ip-rdp> /d:<dominio> /u:<usuario> \
  /size:1920x1080 +smart-sizing +f /cert:ignore +clipboard
```

Para Wayland, cambia `xfreerdp3` por `wlfreerdp3`.

Si no quieres escalado y prefieres la resolución nativa del monitor, quita `/size:1920x1080 +smart-sizing` y deja `+f`.

## 7. Solución de problemas

### Error 202: Failed to allocate IP

Como se explica arriba, el certificado de la FNMT es válido; el administrador debe habilitar Office Mode / pool de IP para la identidad del certificado. En Linux, además de la solicitud general de VPN, hay que solicitar el acceso VPN para Linux en Ayuda Digital (ver el aviso del principio).

Para aportar evidencia al administrador:

```bash
grep -aE 'User Name|Error [0-9]+|allocate|DISCONNECTED' /var/log/cshell/cshell.elg | tail -20
```

Si en Windows conecta con Endpoint Connect y el mismo certificado de la FNMT, indica que el problema está en el perfil SSL/SNX de Linux, no en el certificado de la FNMT.

### CShell no arranca o no hay `tunsnx`

```bash
pgrep -af CShell.jar
ss -tln | grep 14186
/usr/bin/cshell/launcher
```

Revisa:

```bash
/var/log/cshell/cshell.elg
/tmp/cshell_launcher.log
```

### El certificado de la FNMT no aparece en Chrome

- Comprueba que está en `~/.pki/nssdb`.
- Usa Google Chrome, no un Chromium snap con otro almacén.
- Reimporta el `.p12` con `pk12util`.

### El puerto 3389 de RDP no responde

```bash
ip -4 -o addr show dev tunsnx
ip route get <ip-rdp>
nc -z -w 4 <ip-rdp> 3389
```

El ping puede estar bloqueado aunque RDP funcione. Si `nc` falla, revisa la VPN, las rutas y los permisos/firewall del servidor.

### Wayland

Instala `freerdp3-wayland` y usa `wlfreerdp3`. Si el cliente Wayland da problemas, puedes probar `xfreerdp3` bajo XWayland o Remmina con el plugin RDP.

### Eliminar la consola

El acceso **VPN Corporativa** usa `Terminal=false`. El acceso **RDP Corporativo** usa `Terminal=true` porque `xfreerdp3`/`wlfreerdp3` piden ahí la contraseña.

## 8. Privacidad y seguridad

- No subas `config.env`, `packages/`, certificados ni logs a Git.
- El `.gitignore` excluye `config.env`, `packages/`, `*.p12`, `*.pfx`, `*.cer`, `*.crt`, `*.pem`, `*.key` y `*.log`.
- No guardes contraseñas en `config.env`; el cliente RDP las pide al conectar.
- Este repositorio solo contiene código y ejemplos con marcadores de posición.

## 9. Estructura

```text
checkpoint-vpn-linux/
├── install.sh
├── config.env.example
├── bin/
│   ├── vpn-connect.sh
│   └── rdp-connect.sh
├── desktop/
│   ├── vpn-connect.desktop.in
│   └── rdp-connect.desktop.in
├── .gitignore
└── README.md
```

## 10. Desinstalar

```bash
rm -rf ~/VPN_SAS
rm -f "$(xdg-user-dir DESKTOP)/vpn-connect.desktop"
rm -f "$(xdg-user-dir DESKTOP)/rdp-connect.desktop"
```

Los paquetes del sistema (Check Point, FreeRDP, dependencias) se desinstalan aparte si se desea.
