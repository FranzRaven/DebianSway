#!/usr/bin/env bash
set -euo pipefail

PREFIX="/opt/csound"
SRC_DIR="${HOME}/src/csound"
BUILD_DIR="${SRC_DIR}/build"
BRANCH_OR_TAG="${CSOUND_REF: 7.0.0}" # En csound/csound, Csound 7.x está en 'develop' o en tags como 7.0.0

echo "==> 1. Actualizando repositorios e instalando dependencias en Debian..."
sudo apt-get update
sudo apt-get install -y \
  build-essential \
  cmake \
  ninja-build \
  git \
  pkg-config \
  libsndfile1-dev libpipewire-0.3-dev libalsa-ocaml-dev bison  flex gettext \
  libasound2-dev \
  libpulse-dev \
  libjack-jackd2-dev \
  libportmidi-dev libportaudio-ocaml-dev \
  libfftw3-dev \
  liblo-dev \
  ladspa-sdk

echo "==> 2. Descargando Csound 7 desde GitHub..."
mkdir -p "$(dirname "$SRC_DIR")"
if [ -d "$SRC_DIR/.git" ]; then
  git -C "$SRC_DIR" fetch --all --tags
  git -C "$SRC_DIR" checkout "$BRANCH_OR_TAG"
  git -C "$SRC_DIR" pull --ff-only || true
else
  git clone --branch "$BRANCH_OR_TAG" --depth 1 https://github.com/csound/csound.git "$SRC_DIR"
fi

echo "==> 3. Configurando con CMake..."
cmake -S "$SRC_DIR" -B "$BUILD_DIR" -G Ninja -DCMAKE_BUILD_TYPE=Release

echo "==> 4. Compilando con cmake --build..."
cmake --build "$BUILD_DIR" --parallel "$(nproc)"

echo "==> 5. Instalando en ${PREFIX}..."
sudo cmake --install "$BUILD_DIR" --prefix "$PREFIX"

echo "==> 6. Verificando versión instalada..."
"${PREFIX}/bin/csound" --version

echo "==> 7. Enlazando ejecutables en /usr/local/bin..."
if [ -d "${PREFIX}/bin" ]; then
  for bin in "${PREFIX}/bin/"*; do
    [ -e "$bin" ] || continue
    name="$(basename "$bin")"
    sudo ln -sf "$bin" "/usr/local/bin/${name}"
  done
fi

echo "==> 8. Registrando librerías compartidas con ldconfig..."
LIB_DIRS=()
for d in "${PREFIX}/lib" "${PREFIX}/lib64" "${PREFIX}/lib/x86_64-linux-gnu"; do
  if [ -d "$d" ]; then
    LIB_DIRS+=("$d")
  fi
done

if [ "${#LIB_DIRS[@]}" -gt 0 ]; then
  printf '%s\n' "${LIB_DIRS[@]}" | sudo tee /etc/ld.so.conf.d/csound7.conf >/dev/null
  sudo ldconfig
fi

# Enlazar archivos .pc (pkg-config) si existen
if [ -d "${PREFIX}/lib/pkgconfig" ]; then
  sudo mkdir -p /usr/local/lib/pkgconfig
  for pc in "${PREFIX}/lib/pkgconfig/"*.pc; do
    [ -e "$pc" ] || continue
    sudo ln -sf "$pc" "/usr/local/lib/pkgconfig/$(basename "$pc")"
  done
fi

echo "==> 9. Verificación final desde el PATH del sistema..."
csound --version
