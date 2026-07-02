#!/usr/bin/env bash
# =============================================================================
# install-ubuntu.sh — Build and install DriftWM-GNOME on Ubuntu (22.04+ / 24.04+)
# =============================================================================
# This script:
#   1. Installs system build dependencies
#   2. Installs Rust (via rustup) if not present
#   3. Compiles driftwm --release
#   4. Installs the binary + session files + GNOME configs
#   5. Installs UI components (waybar, fuzzel, swaync) from apt or cargo
#
# Run from the repo root:
#   chmod +x scripts/install-ubuntu.sh
#   sudo ./scripts/install-ubuntu.sh
#
# Or without sudo (user-local install):
#   ./scripts/install-ubuntu.sh --prefix=$HOME/.local
# =============================================================================

set -euo pipefail

# --- Defaults ---
PREFIX="${PREFIX:-/usr/local}"
ETC_DIR="${ETC_DIR:-/etc/driftwm}"
SHARE_DIR="$PREFIX/share/driftwm-gnome"
BINDIR="$PREFIX/bin"
SYSUNIT_DIR="/usr/lib/systemd/user"

# --- Colors ---
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

info()  { echo -e "${GREEN}[INFO]${NC}  $*"; }
warn()  { echo -e "${YELLOW}[WARN]${NC}  $*"; }
error() { echo -e "${RED}[ERROR]${NC} $*" >&2; }

# --- Parse optional flags ---
for arg in "$@"; do
    case "$arg" in
        --prefix=*) PREFIX="${arg#*=}" ;;
        --etc=*)     ETC_DIR="${arg#*=}" ;;
        --help|-h)
            echo "Usage: $0 [--prefix=/usr/local] [--etc=/etc/driftwm]"
            echo ""
            echo "Options:"
            echo "  --prefix=DIR  Install binaries and configs to DIR (default: /usr/local)"
            echo "  --etc=DIR     System config dir (default: /etc/driftwm)"
            exit 0
            ;;
        *)
            error "Unknown argument: $arg"
            exit 1
            ;;
    esac
done

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

cd "$REPO_DIR"

# --- Check we're in the driftwm repo ---
if [ ! -f "Cargo.toml" ]; then
    error "Cargo.toml not found — run this script from the driftwm repo root."
    exit 1
fi

# --- 1. Install build dependencies ---
info "Installing build dependencies..."
sudo apt-get update -qq

BUILD_DEPS=(
    build-essential pkg-config libssl-dev
    libdisplay-info-dev libinput-dev libxkbcommon-dev
    libseat-dev libegl-dev libgbm-dev libdrm-dev
    libwayland-dev mesa-common-dev
    # For extras (optional but recommended)
    libpulse-dev libpipewire-0.3-dev libfontconfig1-dev
)

# Install waybar/fuzzel/swaync from apt (available in 24.04+ universe)
UI_APPS=(
    waybar fuzzel swaync swaylock grim slurp wl-clipboard
    brightnessctl playerctl
    xdg-desktop-portal xdg-desktop-portal-gtk
    polkitd gir1.2-polkit-1.0
    dbus-x11
)

sudo apt-get install -y --no-install-recommends "${BUILD_DEPS[@]}"

# Try UI apps — some may not be available on older Ubuntu
UI_AVAILABLE=()
for pkg in "${UI_APPS[@]}"; do
    if apt-cache show "$pkg" &>/dev/null; then
        UI_AVAILABLE+=("$pkg")
    else
        warn "$pkg not found in apt — you may need to build it from source"
    fi
done

if [ ${#UI_AVAILABLE[@]} -gt 0 ]; then
    sudo apt-get install -y --no-install-recommends "${UI_AVAILABLE[@]}"
fi

# --- 2. Install Rust ---
if ! command -v rustc &>/dev/null; then
    info "Rust not found — installing via rustup..."
    curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y --default-toolchain stable
    source "$HOME/.cargo/env"
fi

RUST_VERSION="$(rustc --version 2>/dev/null | grep -oP '\d+\.\d+')"
RUST_MAJOR="${RUST_VERSION%%.*}"

if [ "${RUST_MAJOR:-0}" -lt 88 ]; then
    warn "DriftWM requires Rust 1.88+. Current: $(rustc --version)"
    info "Updating Rust via rustup..."
    rustup update stable
fi

info "Rust version: $(rustc --version)"

# --- 3. Build ---
info "Building driftwm --release (this may take 10-20 minutes)..."
export RUSTFLAGS="-C target-cpu=native"
cargo build --release 2>&1

if [ $? -ne 0 ]; then
    error "Build failed! See errors above."
    exit 1
fi

info "Build succeeded: $(ls -lh target/release/driftwm | awk '{print $5, $NF}')"

# --- 4. Install ---
info "Installing to $PREFIX ..."

# Binary
sudo install -Dm755 target/release/driftwm "$BINDIR/driftwm"
if [ -f "resources/driftwm-session" ]; then
    sudo install -Dm755 resources/driftwm-session "$BINDIR/driftwm-session"
fi

# Session file (with GNOME config)
if [ -f "resources/driftwm.desktop" ]; then
    sudo mkdir -p "$PREFIX/share/wayland-sessions"
    sed "s|Exec=driftwm-session|Exec=driftwm-session --config $ETC_DIR/driftwm-gnome.toml|" \
        resources/driftwm.desktop > /tmp/driftwm-gnome.desktop
    sudo install -Dm644 /tmp/driftwm-gnome.desktop "$PREFIX/share/wayland-sessions/driftwm-gnome.desktop"
    rm -f /tmp/driftwm-gnome.desktop
fi

# Portal config
if [ -f "resources/driftwm-portals.conf" ]; then
    sudo install -Dm644 resources/driftwm-portals.conf \
        "$PREFIX/share/xdg-desktop-portal/driftwm-portals.conf"
fi

# Systemd user units
if [ -f "resources/driftwm.service" ]; then
    sudo install -Dm644 resources/driftwm.service "$SYSUNIT_DIR/driftwm.service"
fi
if [ -f "resources/driftwm-shutdown.target" ]; then
    sudo install -Dm644 resources/driftwm-shutdown.target "$SYSUNIT_DIR/driftwm-shutdown.target"
fi

# --- 5. Install GNOME configs ---
info "Installing GNOME configs to $SHARE_DIR ..."

# Main compositor config
sudo mkdir -p "$ETC_DIR"
sudo install -Dm644 configs/driftwm-gnome.toml "$ETC_DIR/driftwm-gnome.toml"

# Waybar
sudo mkdir -p "$SHARE_DIR/waybar"
if [ -f "configs/waybar/config.jsonc" ]; then
    sudo install -Dm644 configs/waybar/config.jsonc "$SHARE_DIR/waybar/config.jsonc"
fi
if [ -f "configs/waybar/style.css" ]; then
    sudo install -Dm644 configs/waybar/style.css "$SHARE_DIR/waybar/style.css"
fi

# Fuzzel
if [ -f "configs/fuzzel.ini" ]; then
    sudo install -Dm644 configs/fuzzel.ini "$SHARE_DIR/fuzzel.ini"
fi

# swaync
sudo mkdir -p "$SHARE_DIR/swaync"
if [ -f "configs/swaync/config.json" ]; then
    sudo install -Dm644 configs/swaync/config.json "$SHARE_DIR/swaync/config.json"
fi
if [ -f "configs/swaync/style.css" ]; then
    sudo install -Dm644 configs/swaync/style.css "$SHARE_DIR/swaync/style.css"
fi

# Wallpapers
if [ -d "extras/wallpapers" ]; then
    for f in extras/wallpapers/*.glsl extras/wallpapers/*/*.glsl; do
        [ -e "$f" ] || continue
        rel="${f#extras/wallpapers/}"
        sudo install -Dm644 "$f" "$PREFIX/share/driftwm/wallpapers/$rel"
    done
fi

# Update the autostart paths in the config to point to installed locations
sudo sed -i "s|\${DRIFTWM_GNOME_CONFIG_DIR:-\$HOME/.config/driftwm-gnome}|$SHARE_DIR|g" "$ETC_DIR/driftwm-gnome.toml"

# --- 6. Done ---
echo ""
echo "========================================================================="
info "DriftWM-GNOME installed successfully!"
echo ""
echo "  Binary:     $BINDIR/driftwm"
echo "  Config:     $ETC_DIR/driftwm-gnome.toml"
echo "  UI configs: $SHARE_DIR/"
echo ""
echo "To start:"
echo "  From a TTY:     driftwm --backend udev --config $ETC_DIR/driftwm-gnome.toml"
echo "  Nested (test):   driftwm --config $ETC_DIR/driftwm-gnome.toml"
echo ""
echo "For display managers (GDM/LightDM), select 'DriftWM (GNOME)' at login."
echo "========================================================================="
