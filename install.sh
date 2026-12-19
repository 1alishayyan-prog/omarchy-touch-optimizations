#!/usr/bin/env bash
set -euo pipefail

REPO_URL="https://github.com/1alishayyan-prog/omarchy-touch-optimizations.git"
INSTALL_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/omarchy-touch-optimizations"

echo "==> Omarchy Touch Optimizations"

# Ensure git and GTK4/Libadwaita Python bindings are available for the GUI installer
missing_pkgs=()
command -v git >/dev/null 2>&1 || missing_pkgs+=(git)
command -v python3 >/dev/null 2>&1 || missing_pkgs+=(python)
python3 -c "import gi; gi.require_version('Gtk', '4.0'); gi.require_version('Adw', '1')" >/dev/null 2>&1 || missing_pkgs+=(python-gobject gtk4 libadwaita)

if ((${#missing_pkgs[@]} > 0)); then
  echo "==> Installing installer prerequisites: ${missing_pkgs[*]}"
  if command -v omarchy >/dev/null 2>&1; then
    omarchy pkg add "${missing_pkgs[@]}" || sudo pacman -S --noconfirm --needed "${missing_pkgs[@]}"
  else
    sudo pacman -S --noconfirm --needed "${missing_pkgs[@]}"
  fi
fi

# Clone or update the repository
if [[ -d "$INSTALL_DIR/.git" ]]; then
  echo "==> Updating $INSTALL_DIR..."
  git -C "$INSTALL_DIR" pull --ff-only
else
  echo "==> Cloning Omarchy Touch Optimizations to $INSTALL_DIR..."
  mkdir -p "$(dirname "$INSTALL_DIR")"
  git clone --depth 1 "$REPO_URL" "$INSTALL_DIR"
fi

chmod +x "$INSTALL_DIR/scripts/engine.py" "$INSTALL_DIR/gui/installer.py" "$INSTALL_DIR/gui/congratulations.py"

if [[ -n "${WAYLAND_DISPLAY:-}${DISPLAY:-}" ]]; then
  echo "==> Launching GUI Installer..."
  exec python3 "$INSTALL_DIR/gui/installer.py" "$@"
else
  echo "==> No graphical session detected. Running CLI installer..."
  exec python3 "$INSTALL_DIR/scripts/engine.py" install
fi
