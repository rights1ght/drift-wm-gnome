# Maintainer: DriftWM-GNOME contributors <https://github.com/malbiruk/driftwm>
# Based on upstream driftwm PKGBUILD with GNOME UI integration.

pkgname=driftwm-gnome
pkgver=0.13.0
pkgrel=1
pkgdesc="A trackpad-first infinite canvas Wayland compositor with GNOME-style Activities overlay"
url="https://github.com/malbiruk/driftwm"
arch=('x86_64')
license=('GPL-3.0-or-later')
depends=(
    'libdisplay-info' 'libinput' 'mesa' 'libxkbcommon' 'seatd'
    'waybar' 'fuzzel' 'swaync' 'swaylock' 'grim' 'slurp' 'wl-clipboard'
    'brightnessctl' 'playerctl' 'pipewire' 'wireplumber'
    'xdg-desktop-portal' 'xdg-desktop-portal-gtk'
    'polkit-gnome' 'dbus'
)
makedepends=('rust' 'cargo' 'git' 'pkg-config' 'clang')
optdepends=(
    'xwayland-satellite: X11 application support'
    'foot: default terminal emulator'
)
provides=('driftwm')
conflicts=('driftwm')
options=('!lto')  # let cargo handle LTO via Cargo.toml
source=("git+https://github.com/malbiruk/driftwm.git#tag=v${pkgver}"
        "driftwm-gnome-configs")
sha256sums=('SKIP'
            'SKIP')

# Build with the GNOME Activities patch applied.
# The patch adds Action::ActivitiesToggle and click-to-select to the compositor.
# Since we build from the repo with the patch already applied (in the source tree),
# no extra prepare() step is needed — the user clones driftwm-gnome (this repo)
# which has the patch already committed.

prepare() {
    cd "$srcdir/driftwm"
    # Submodules / pinned smithay are handled by Cargo.toml git revs.
    export RUSTUP_TOOLCHAIN=stable
    cargo fetch --locked --target "$(rustc -vV | sed -n 's/host: //p')"
}

build() {
    cd "$srcdir/driftwm"
    export RUSTUP_TOOLCHAIN=stable
    export CARGO_TARGET_DIR=target
    cargo build --release --frozen
}

package() {
    cd "$srcdir/driftwm"

    # Binary
    install -Dm755 target/release/driftwm "$pkgdir/usr/bin/driftwm"
    install -Dm755 resources/driftwm-session "$pkgdir/usr/bin/driftwm-session"

    # Session registration
    install -Dm644 resources/driftwm.desktop \
        "$pkgdir/usr/share/wayland-sessions/driftwm-gnome.desktop"
    sed -i 's/Name=driftwm/Name=DriftWM (GNOME)/; s/Exec=driftwm-session/Exec=driftwm-session --config \/etc\/driftwm\/driftwm-gnome.toml/' \
        "$pkgdir/usr/share/wayland-sessions/driftwm-gnome.desktop"
    install -Dm644 resources/driftwm-portals.conf \
        "$pkgdir/usr/share/xdg-desktop-portal/driftwm-portals.conf"

    # Systemd user units
    install -Dm644 resources/driftwm.service \
        "$pkgdir/usr/lib/systemd/user/driftwm.service"
    install -Dm644 resources/driftwm-shutdown.target \
        "$pkgdir/usr/lib/systemd/user/driftwm-shutdown.target"

    # Reference config (upstream defaults)
    install -Dm644 config.reference.toml \
        "$pkgdir/etc/driftwm/config.reference.toml"

    # DriftWM-GNOME config and UI configs
    install -Dm644 "$srcdir/driftwm-gnome-configs/driftwm-gnome.toml" \
        "$pkgdir/etc/driftwm/driftwm-gnome.toml"
    install -Dm644 "$srcdir/driftwm-gnome-configs/waybar/config.jsonc" \
        "$pkgdir/usr/share/driftwm-gnome/waybar/config.jsonc"
    install -Dm644 "$srcdir/driftwm-gnome-configs/waybar/style.css" \
        "$pkgdir/usr/share/driftwm-gnome/waybar/style.css"
    install -Dm644 "$srcdir/driftwm-gnome-configs/fuzzel.ini" \
        "$pkgdir/usr/share/driftwm-gnome/fuzzel.ini"
    install -Dm644 "$srcdir/driftwm-gnome-configs/swaync/config.json" \
        "$pkgdir/usr/share/driftwm-gnome/swaync/config.json"
    install -Dm644 "$srcdir/driftwm-gnome-configs/swaync/style.css" \
        "$pkgdir/usr/share/driftwm-gnome/swaync/style.css"

    # Wallpapers
    for f in extras/wallpapers/*.glsl extras/wallpapers/*/*.glsl; do
        [ -e "$f" ] || continue
        rel="${f#extras/wallpapers/}"
        install -Dm644 "$f" "$pkgdir/usr/share/driftwm/wallpapers/$rel"
    done
}
