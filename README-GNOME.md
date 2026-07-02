# DriftWM-GNOME

> A **GNOME-shell-flavored** infinite canvas Wayland compositor, built on top of
> [driftwm](https://github.com/malbiruk/driftwm) (Smithay, Rust).
>
> Instead of traditional workspaces, windows float on an infinite 2D canvas.
> Pan, zoom, and pinch gestures navigate the canvas. The GNOME Activities overlay
> lets you zoom out to see every window at a glance and click to jump to one.

## Features

| Feature | How |
|---|---|
| **Activities overview** | Tap **Super** (press & release with no other key) → zoom-out to see all windows; click a window to jump to it; tap Super again to dismiss |
| **Top panel** | GNOME-style `waybar` with centered clock, taskbar, system tray, notification badge |
| **App launcher** | `Mod+D` or panel button → `fuzzel` (GNOME-style search) |
| **Notifications** | `swaync` — click the bell icon or use `Ctrl+Space` |
| **Infinite canvas** | 2-finger pinch to zoom, 3-finger swipe to pan, 4-finger pinch-in for Activities |
| **Trackpad-first** | Momentum, edge-pan, snap, cluster drag all driven by touchpad gestures |
| **X11 support** | `xwayland-satellite` launched automatically |
| **Config hot-reload** | Edit `config.toml` and changes apply immediately |

## Screenshots

![Activities overview](docs/screenshots/activities.png)
*The Activities overlay — all windows visible, click to select.*

![Top panel](docs/screenshots/panel.png)
*GNOME-style waybar with centered clock and system tray.*

*(Screenshots are placeholders — add real ones after running on a Linux system.)*

## Install

### Arch Linux (AUR)

```bash
git clone https://github.com/<your-fork>/driftwm.git
cd driftwm
makepkg -si
```

### Ubuntu / Debian (automated script)

```bash
git clone https://github.com/<your-fork>/driftwm.git
cd driftwm
chmod +x scripts/install-ubuntu.sh
./scripts/install-ubuntu.sh
```

### From source (any distro)

```bash
# Prerequisites: Rust 1.88+, libdisplay-info, libinput, seatd, mesa, libxkbcommon
git clone https://github.com/<your-fork>/driftwm.git
cd driftwm
cargo build --release
sudo make install

# Copy GNOME configs
sudo mkdir -p /usr/share/driftwm-gnome
sudo cp configs/driftwm-gnome.toml /etc/driftwm/
sudo cp configs/waybar/config.jsonc configs/waybar/style.css /usr/share/driftwm-gnome/waybar/
sudo cp configs/fuzzel.ini /usr/share/driftwm-gnome/
sudo mkdir -p /usr/share/driftwm-gnome/swaync
sudo cp configs/swaync/config.json configs/swaync/style.css /usr/share/driftwm-gnome/swaync/
```

## Quick start

```bash
# From a TTY (native DRM backend):
driftwm --backend udev --config /etc/driftwm/driftwm-gnome.toml

# Nested inside an existing Wayland session (for testing):
driftwm --config ~/.config/driftwm-gnome.toml

# Session wrapper (for display managers like GDM):
driftwm-session --config /etc/driftwm/driftwm-gnome.toml
```

## Keybindings

All bindings use **Super** (`mod_key = super`) by default:

| Key | Action |
|---|---|
| `Super` (tap) | Activities overview |
| `Super+D` / `Super+Space` | App launcher (fuzzel) |
| `Super+Enter` | Terminal |
| `Super+Q` | Close window |
| `Super+F` | Toggle fullscreen |
| `Super+M` | Fit window to viewport |
| `Super+C` | Center focused window |
| `Super+A` | Home (canvas origin) |
| `Super+W` | Zoom-to-fit all windows |
| `Super+↑↓←→` | Navigate to nearest window |
| `Super+Ctrl+↑↓←→` | Pan viewport |
| `Super+=` / `Super+-` | Zoom in / out |
| `Super+0` / `Super+Z` | Zoom reset (100%) |
| `Super+L` | Lock screen |
| `Super+Shift+Q` | Quit compositor |
| `Alt+Tab` / `Alt+Shift+Tab` | Cycle windows |

### Gestures (trackpad)

| Gesture | Action |
|---|---|
| 2-finger pinch | Zoom |
| 3-finger swipe | Pan viewport |
| 4-finger pinch-in | Activities overview |
| 4-finger pinch-out | Home toggle |

## Configuration

The GNOME config lives at `/etc/driftwm/driftwm-gnome.toml` (system) or
`~/.config/driftwm-gnome.toml` (user override).

Key sections:

```toml
mod_key = "super"

[autostart]
panel = "waybar -c /usr/share/driftwm-gnome/waybar/config.jsonc ..."
notif = "swaync -c /usr/share/driftwm-gnome/swaync/config.json ..."

[keybindings]
"super" = "activities-toggle"

[navigation]
animation_speed = 0.18
```

For the full reference, see [`config.reference.toml`](config.reference.toml).

## Architecture

DriftWM-GNOME extends driftwm with:

- **`src/state/activities.rs`** — Activities mode: entry (zoom-to-fit), click-to-select,
  exit (restore saved view).
- **`src/config/types.rs`** — `Action::ActivitiesToggle` variant.
- **`src/input/pointer.rs`** — Activities-aware click dispatch.
- **`configs/`** — GNOME-style waybar, fuzzel, and swaync configurations.

See [`dev/docs/DRIFTWM-GNOME-ARCHITECTURE.md`](dev/docs/DRIFTWM-GNOME-ARCHITECTURE.md) for details.

## License

GPL-3.0-or-later (inherits from [driftwm](https://github.com/malbiruk/driftwm)).
