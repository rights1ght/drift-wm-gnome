#!/usr/bin/env bash
# =============================================================================
# setup-gnome.sh — Quick deploy DriftWM-GNOME on a fresh Ubuntu system
# =============================================================================
# One-command setup: extract, build, install, launch.
#
# Usage:
#   ./setup-gnome.sh              # build + install + show instructions
#   ./setup-gnome.sh --launch     # build + install + launch on TTY
#   ./setup-gnome.sh --install-only # build + install, no launch
# =============================================================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

# If running from the archive root (this file is next to configs/)
if [ -f "$SCRIPT_DIR/configs/driftwm-gnome.toml" ]; then
    REPO_DIR="$SCRIPT_DIR"
else
    # If running from scripts/ subdir of the repo
    REPO_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
fi

cd "$REPO_DIR"

# Ensure install script is executable and run it
chmod +x "$REPO_DIR/scripts/install-ubuntu.sh"

case "${1:-}" in
    --launch)
        sudo "$REPO_DIR/scripts/install-ubuntu.sh"
        echo ""
        echo "Launching DriftWM-GNOME..."
        echo "Press Ctrl+Alt+F1 to switch to TTY if you don't see the compositor."
        sleep 2
        exec /usr/local/bin/driftwm --backend udev --config /etc/driftwm/driftwm-gnome.toml
        ;;
    --install-only)
        sudo "$REPO_DIR/scripts/install-ubuntu.sh"
        ;;
    *)
        sudo "$REPO_DIR/scripts/install-ubuntu.sh"
        echo ""
        echo "--- Quick start ---"
        echo "  To test nested:  driftwm --config /etc/driftwm/driftwm-gnome.toml"
        echo "  To launch TTY:   $0 --launch"
        echo ""
        echo "  Or select 'DriftWM (GNOME)' at the GDM login screen."
        ;;
esac
