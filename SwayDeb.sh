#!/usr/bin/env bash
set -euo pipefail

# Evitar ejecutar el script completo directamente como root con sudo ./script.sh
# para que $HOME y ~/.config correspondan a tu usuario normal.
if [[ "${EUID}" -eq 0 ]]; then
  echo "Ejecutá este script como tu usuario normal (él pedirá sudo cuando haga falta)."
  exit 1
fi

echo "=== [1/6] Actualizando índices e instalando Sway, herramientas Wayland y lxpolkit ==="
sudo apt update
sudo apt install -y \
  sway swaybg swayidle swaylock xwayland \
  xdg-desktop-portal-wlr grim slurp foot wofi mako-notifier \
  pipewire wireplumber lxpolkit wget ca-certificates gnupg

echo "=== [2/6] Instalando Noctalia desde el repositorio de Debian Trixie ==="
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "${TMP_DIR}"' EXIT

wget -qO "${TMP_DIR}/nickh-archive-keyring.deb" \
  "https://pkg.noctalia.dev/deb/nickh-archive-keyring.deb"
sudo dpkg -i "${TMP_DIR}/nickh-archive-keyring.deb"

sudo wget -qO /etc/apt/sources.list.d/noctalia-trixie.sources \
  "https://pkg.noctalia.dev/deb/noctalia-trixie.sources"

sudo apt update
sudo apt install -y noctalia

echo "=== [3/6] Configurando keybinds y autostart de Noctalia en Sway ==="
SWAY_DIR="${HOME}/.config/sway"
SWAY_CFG="${SWAY_DIR}/config"
mkdir -p "${SWAY_DIR}"

if [[ -f "${SWAY_CFG}" ]]; then
  cp "${SWAY_CFG}" "${SWAY_CFG}.bak.$(date +%Y%m%d-%H%M%S)"
fi
touch "${SWAY_CFG}"

# Agrega el bloque de Noctalia solo si aún no está presente
if ! grep -q "# --- NOCTALIA & LXPOLKIT ---" "${SWAY_CFG}"; then
  cat <<'EOF' >> "${SWAY_CFG}"

# --- NOCTALIA & LXPOLKIT ---
exec noctalia
exec --no-startup-id lxpolkit &
set $ipc noctalia msg

# Core binds
bindsym $mod+d exec $ipc panel-toggle launcher
bindsym $mod+p exec $ipc panel-toggle control-center
bindsym $mod+comma exec $ipc settings-toggle
bindsym $mod+m exec $ipc bar-toggle
EOF
fi

echo "=== [4/6] Instalando PipeWire y soporte JACK ==="
sudo apt install -y pipewire-jack pipewire-audio wireplumber libspa-0.2-jack

# Enlazar librerías JACK de PipeWire a nivel del sistema
if compgen -G "/usr/share/doc/pipewire/examples/ld.so.conf.d/pipewire-jack-*.conf" > /dev/null; then
  sudo cp /usr/share/doc/pipewire/examples/ld.so.conf.d/pipewire-jack-*.conf /etc/ld.so.conf.d/
  sudo ldconfig
else
  echo "Aviso: no se encontraron archivos de ejemplo pipewire-jack en /usr/share/doc/pipewire/examples/ld.so.conf.d/"
fi

echo "=== [5/6] Latencia baja para audio / JACK (opcional) ==="
read -rp "¿Querés configurar latencia baja (128/48000) para JACK en PipeWire? [s/N]: " low_latency
if [[ "${low_latency,,}" == "s" || "${low_latency,,}" == "y" ]]; then
  mkdir -p "${HOME}/.config/pipewire/jack.conf.d"
  cat <<'EOF' > "${HOME}/.config/pipewire/jack.conf.d/custom.conf"
jack.properties = {
    node.latency = 128/48000
    node.lock-quantum = true
}
EOF
  echo "Configuración de latencia guardada en ~/.config/pipewire/jack.conf.d/custom.conf"
fi

echo "=== [6/6] Instalando Flatpak y agregando Flathub ==="
read -rp "¿Querés instalar Flatpak y configurar Flathub? [S/n]: " install_fp
if [[ "${install_fp,,}" != "n" ]]; then
  sudo apt install -y flatpak
  flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
fi

echo "Listo. Reiniciá o iniciá sesión en Sway para aplicar todos los cambios."