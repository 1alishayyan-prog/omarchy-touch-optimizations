#!/usr/bin/env python3
"""
Omarchy Touch Optimizations — Install & Uninstall Engine
Safely backs up existing user configs, installs selected touch modules,
merges shell.json without wiping personal preferences, and supports
complete one-click rollback to initial state.
"""

import argparse
import json
import os
import shutil
import subprocess
import sys
import time
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent
PAYLOAD = REPO_ROOT / "payload"
HOME = Path.home()
STATE_DIR = Path(os.environ.get("XDG_STATE_HOME", HOME / ".local/state")) / "omarchy-touch"
BACKUP_DIR = STATE_DIR / "backup"
MANIFEST_FILE = STATE_DIR / "manifest.json"
GREETD_CONFIG = Path("/etc/greetd/config.toml")
GREETD_BACKUP = Path("/etc/greetd/config.toml.before-touch-keyboard")
GREETD_TARGET = Path("/usr/local/share/omarchy-touch-greeter")

GESTURE_BINS = [
    "omarchy-touch-gestures-set",
    "omarchy-touch-paste-if-empty",
    "omarchy-touch-terminal-paste",
    "restore-minimized-window",
    "restore-window-position",
    "snap-window-half",
    "toggle-workspace-layout",
    "touch-scroll-windows",
    "touch-window-shelf",
    "omarchy-desktop-pin",
    "omarchy-tablet-performance",
    "omarchy-tablet-power-button",
]

KEYBOARD_BINS = [
    "wvkbd-mobintl",
    "ensure-onscreen-keyboard",
    "set-onscreen-keyboard-mode",
    "toggle-onscreen-keyboard",
    "watch-onscreen-keyboard",
    "onscreen-keyboard-window-transition",
]

TOUCH_PLUGINS = [
    "thedrdeveloper.bar",
    "thedrdeveloper.dock",
    "thedrdeveloper.favorites-toggle",
    "thedrdeveloper.gestures",
    "thedrdeveloper.keyboard-toggle",
    "thedrdeveloper.minimized-apps",
    "thedrdeveloper.monitor",
    "thedrdeveloper.network",
    "thedrdeveloper.power",
    "thedrdeveloper.quick-paste",
    "thedrdeveloper.screenshot-toggle",
    "thedrdeveloper.settings",
    "thedrdeveloper.themes",
    "thedrdeveloper.workspaces",
]


def log(msg: str) -> None:
    print(msg, flush=True)


def run(cmd: list[str], check: bool = False) -> subprocess.CompletedProcess:
    return subprocess.run(cmd, text=True, capture_output=True, check=check)


def load_manifest() -> dict:
    if MANIFEST_FILE.exists():
        try:
            return json.loads(MANIFEST_FILE.read_text())
        except Exception:
            pass
    return {
        "installed_at": None,
        "modules": [],
        "created_files": [],
        "created_dirs": [],
        "backed_up_files": {},
        "greetd_installed": False,
        "passwordless_configured": False,
    }


def save_manifest(manifest: dict) -> None:
    STATE_DIR.mkdir(parents=True, exist_ok=True)
    MANIFEST_FILE.write_text(json.dumps(manifest, indent=2) + "\n")


def backup_path(target: Path, manifest: dict) -> None:
    """Back up an existing file once (preserving the original pre-install version)."""
    key = str(target)
    if key in manifest["backed_up_files"]:
        return
    if target.exists() or target.is_symlink():
        rel = target.relative_to(HOME) if target.is_relative_to(HOME) else Path(str(target).lstrip("/"))
        dest = BACKUP_DIR / rel
        dest.parent.mkdir(parents=True, exist_ok=True)
        if target.is_dir() and not target.is_symlink():
            if dest.exists():
                shutil.rmtree(dest)
            shutil.copytree(target, dest, symlinks=True)
        else:
            shutil.copy2(target, dest, follow_symlinks=False)
        manifest["backed_up_files"][key] = str(dest)


def install_file(src: Path, dst: Path, manifest: dict, executable: bool = False) -> None:
    dst.parent.mkdir(parents=True, exist_ok=True)
    if dst.exists() or dst.is_symlink():
        backup_path(dst, manifest)
    elif str(dst) not in manifest["created_files"]:
        manifest["created_files"].append(str(dst))
    shutil.copy2(src, dst)
    if executable:
        dst.chmod(dst.stat().st_mode | 0o755)


def install_dir(src: Path, dst: Path, manifest: dict) -> None:
    dst.parent.mkdir(parents=True, exist_ok=True)
    if dst.exists():
        backup_path(dst, manifest)
        shutil.rmtree(dst)
    elif str(dst) not in manifest["created_dirs"]:
        manifest["created_dirs"].append(str(dst))
    shutil.copytree(src, dst, symlinks=True)


def ensure_packages(pkgs: list[str]) -> None:
    missing = [p for p in pkgs if run(["pacman", "-Q", p]).returncode != 0]
    if not missing:
        log(f"✓ All required packages already installed ({', '.join(pkgs)})")
        return
    log(f"Installing missing packages: {', '.join(missing)} ...")
    if shutil.which("omarchy"):
        res = run(["omarchy", "pkg", "add", *missing])
        if res.returncode == 0:
            log(f"✓ Installed packages via omarchy pkg add: {', '.join(missing)}")
            return
    # Fallback to pkexec pacman
    cmd = ["pacman", "-S", "--noconfirm", "--needed", *missing]
    if shutil.which("omarchy-shell"):
        run([
            "omarchy-shell", "-q", "omarchy.polkit", "expect",
            " ".join(cmd),
            "Omarchy Touch Optimizations needs required packages",
        ])
    res = run(["pkexec", *cmd])
    if res.returncode != 0:
        log(f"⚠ Could not install some packages automatically ({', '.join(missing)}): {res.stderr.strip()}")
    else:
        log(f"✓ Installed packages: {', '.join(missing)}")


def merge_shell_json(manifest: dict) -> None:
    shell_path = HOME / ".config/omarchy/shell.json"
    backup_path(shell_path, manifest)

    data = {}
    if shell_path.exists():
        try:
            data = json.loads(shell_path.read_text())
        except Exception:
            data = {}
    else:
        if str(shell_path) not in manifest["created_files"]:
            manifest["created_files"].append(str(shell_path))

    bar = data.setdefault("bar", {})
    bar.setdefault("background", "glassy")
    bar["id"] = "thedrdeveloper.bar"
    bar.setdefault("position", "top")

    layout = bar.setdefault("layout", {})
    left = layout.setdefault("left", [{"id": "omarchy.menu"}])
    right = layout.setdefault("right", [])

    def upsert_widget(section: list, widget_id: str, replace_id: str | None = None, prepend: bool = False) -> None:
        if any(isinstance(item, dict) and item.get("id") == widget_id for item in section):
            return
        if replace_id:
            for item in section:
                if isinstance(item, dict) and item.get("id") == replace_id:
                    item["id"] = widget_id
                    return
        entry = {"id": widget_id}
        if prepend:
            section.insert(0, entry)
        else:
            section.append(entry)

    # Left touch controls
    upsert_widget(left, "thedrdeveloper.power", replace_id="omarchy.power")
    upsert_widget(left, "thedrdeveloper.themes")
    upsert_widget(left, "thedrdeveloper.gestures")
    upsert_widget(left, "thedrdeveloper.workspaces", replace_id="omarchy.workspaces")
    upsert_widget(left, "thedrdeveloper.minimized-apps")

    # Right touch toggles & panels
    upsert_widget(right, "thedrdeveloper.keyboard-toggle", prepend=True)
    upsert_widget(right, "thedrdeveloper.favorites-toggle")
    upsert_widget(right, "thedrdeveloper.screenshot-toggle")
    upsert_widget(right, "thedrdeveloper.network", replace_id="omarchy.network")
    upsert_widget(right, "thedrdeveloper.monitor", replace_id="omarchy.monitor")

    # Replace stock dock with touch dock & enable quick-paste
    disabled = data.setdefault("disabledPlugins", [])
    if "omarchy.dock" not in disabled:
        disabled.append("omarchy.dock")

    plugins = data.setdefault("plugins", [])
    for pid in ("thedrdeveloper.dock", "thedrdeveloper.quick-paste"):
        if not any(isinstance(p, dict) and p.get("id") == pid for p in plugins):
            plugins.append({"id": pid})

    data.setdefault("version", 1)
    shell_path.parent.mkdir(parents=True, exist_ok=True)
    shell_path.write_text(json.dumps(data, indent=2) + "\n")
    log("✓ Merged touch widgets into ~/.config/omarchy/shell.json (preserved your personal settings)")


def install_gestures(manifest: dict) -> None:
    log("\n[Module] Touch Gestures, Hyprgrass & Floating Window Controls")
    ensure_packages(["ydotool", "jq", "wl-clipboard"])

    local_bin = HOME / ".local/bin"
    for name in GESTURE_BINS:
        install_file(PAYLOAD / "bin" / name, local_bin / name, manifest, executable=True)

    plugin_dst = HOME / ".local/lib/hyprland/plugins/hyprgrass-touch-corners.so"
    install_file(PAYLOAD / "lib/hyprland/plugins/hyprgrass-touch-corners.so", plugin_dst, manifest)

    hypr_dir = HOME / ".config/hypr"
    for rel in ["hyprland.lua", "input.lua", "bindings.lua", "default/hypr/workspace-modes.lua"]:
        install_file(PAYLOAD / "hypr" / rel, hypr_dir / rel, manifest)

    install_file(PAYLOAD / "touch-gestures.json", HOME / ".config/omarchy/touch-gestures.json", manifest)
    install_file(
        PAYLOAD / "systemd/omarchy-touch-terminal-paste.service",
        HOME / ".config/systemd/user/omarchy-touch-terminal-paste.service",
        manifest,
    )

    run(["systemctl", "--user", "daemon-reload"])
    run(["systemctl", "--user", "enable", "--now", "ydotool.service"])
    run(["systemctl", "--user", "enable", "--now", "omarchy-touch-terminal-paste.service"])
    log("✓ Installed Hyprgrass gestures, floating-window toggle, terminal tap-paste, and ydotool service")


def install_keyboard(manifest: dict) -> None:
    log("\n[Module] On-Screen Keyboard (wvkbd) & Auto-Show")
    ensure_packages(["socat", "jq"])

    local_bin = HOME / ".local/bin"
    for name in KEYBOARD_BINS:
        install_file(PAYLOAD / "bin" / name, local_bin / name, manifest, executable=True)

    autostart_path = HOME / ".config/hypr/autostart.lua"
    line = 'o.launch_on_start((os.getenv("HOME") or "") .. "/.local/bin/watch-onscreen-keyboard")'
    if autostart_path.exists():
        content = autostart_path.read_text()
        if "watch-onscreen-keyboard" not in content:
            backup_path(autostart_path, manifest)
            if not content.endswith("\n"):
                content += "\n"
            autostart_path.write_text(content + line + "\n")
    else:
        install_file(PAYLOAD / "hypr/autostart.lua", autostart_path, manifest)

    subprocess.Popen(
        [str(local_bin / "watch-onscreen-keyboard")],
        stdin=subprocess.DEVNULL,
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
        start_new_session=True,
    )
    log("✓ Installed custom wvkbd-mobintl, keyboard modes, and Polkit auto-show watcher")


def install_toggles(manifest: dict) -> None:
    log("\n[Module] Custom Bar Toggles (Keyboard, Dock, Gestures & Touch Panels)")
    plugins_dst = HOME / ".config/omarchy/plugins"
    for name in TOUCH_PLUGINS:
        install_dir(PAYLOAD / "plugins" / name, plugins_dst / name, manifest)
    merge_shell_json(manifest)
    log("✓ Installed 14 custom touch bar toggles & panels")


def install_autorotate(manifest: dict) -> None:
    log("\n[Module] Auto-Rotation & Touch Alignment")
    install_file(PAYLOAD / "bin/omarchy-auto-rotate", HOME / ".local/bin/omarchy-auto-rotate", manifest, executable=True)
    install_file(
        PAYLOAD / "systemd/omarchy-auto-rotate.service",
        HOME / ".config/systemd/user/omarchy-auto-rotate.service",
        manifest,
    )
    run(["systemctl", "--user", "daemon-reload"])
    run(["systemctl", "--user", "enable", "--now", "omarchy-auto-rotate.service"])
    log("✓ Enabled omarchy-auto-rotate.service")


def install_greeter(manifest: dict) -> None:
    log("\n[Module] Touch Login Greeter (greetd On-Screen Keyboard)")
    user_greeter = HOME / ".local/share/omarchy-touch-greeter"
    install_dir(PAYLOAD / "greeter", user_greeter, manifest)
    install_file(PAYLOAD / "bin/install-touch-greeter", HOME / ".local/bin/install-touch-greeter", manifest, executable=True)

    if not GREETD_CONFIG.exists():
        log("⚠ /etc/greetd/config.toml not found — staged greeter files in ~/.local/share/omarchy-touch-greeter")
        return

    helper = f"""
set -euo pipefail
source_dir="{user_greeter}"
target="{GREETD_TARGET}"
config="{GREETD_CONFIG}"
backup="{GREETD_BACKUP}"
tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT
install -d -m 755 "$target/ui"
install -m 644 -t "$target/ui" "$source_dir"/ui/*.qml
install -m 644 "$source_dir/greeter.lua" "$target/greeter.lua"
install -m 755 "$source_dir/greeter" "$target/greeter"
if grep -Fq "/usr/share/omarchy/default/splash/greeter " "$config"; then
  if [ ! -e "$backup" ]; then cp -p "$config" "$backup"; fi
  sed "s|/usr/share/omarchy/default/splash/greeter |$target/greeter |" "$config" > "$tmp"
  install -m 644 "$tmp" "$config.touch-new"
  mv -f "$config.touch-new" "$config"
fi
"""
    cmd = ["bash", "-c", helper]
    if shutil.which("omarchy-shell"):
        run([
            "omarchy-shell", "-q", "omarchy.polkit", "expect",
            " ".join(cmd),
            "Install Omarchy Touch Login Greeter for greetd",
        ])
    res = run(["pkexec", *cmd])
    if res.returncode == 0:
        manifest["greetd_installed"] = True
        log("✓ Installed Touch Login Greeter to /usr/local/share/omarchy-touch-greeter and updated /etc/greetd/config.toml")
    else:
        log(f"⚠ Touch Greeter system step was skipped or denied: {res.stderr.strip()}")
        log("  You can run ~/.local/bin/install-touch-greeter later from a terminal.")


def install_passwordless(manifest: dict) -> None:
    log("\n[Module] Passwordless Login (Optional)")
    install_file(
        PAYLOAD / "bin/setup-touch-passwordless-boot",
        HOME / ".local/bin/setup-touch-passwordless-boot",
        manifest,
        executable=True,
    )
    if shutil.which("omarchy"):
        log("Launching Omarchy passwordless login setup (may ask for authorization)...")
        res = run(["omarchy", "setup", "security", "passwordless", "login", "always"])
        if res.returncode == 0:
            manifest["passwordless_configured"] = True
            log("✓ Enabled passwordless login / autologin")
        else:
            log("⚠ Passwordless login requires an interactive terminal prompt.")
            log("  Run: ~/.local/bin/setup-touch-passwordless-boot")
    else:
        log("⚠ 'omarchy' CLI not found; run ~/.local/bin/setup-touch-passwordless-boot manually.")


def install_launchers(manifest: dict) -> None:
    local_bin = HOME / ".local/bin"
    local_bin.mkdir(parents=True, exist_ok=True)
    for name, script in [
        ("omarchy-touch-installer", REPO_ROOT / "gui/installer.py"),
        ("omarchy-touch-guide", REPO_ROOT / "gui/congratulations.py"),
    ]:
        dst = local_bin / name
        if not dst.exists() and str(dst) not in manifest["created_files"]:
            manifest["created_files"].append(str(dst))
        dst.write_text(f"#!/usr/bin/env bash\nexec python3 \"{script}\" \"$@\"\n")
        dst.chmod(0o755)


def reload_desktop() -> None:
    log("\nReloading Hyprland & Omarchy Shell...")
    if shutil.which("hyprctl"):
        run(["hyprctl", "reload"])
    if shutil.which("omarchy"):
        run(["omarchy", "restart", "shell"])
    log("✓ Desktop reloaded")


def do_install(modules: list[str]) -> int:
    manifest = load_manifest()
    log("=== Installing Omarchy Touch Optimizations ===")
    log(f"Selected modules: {', '.join(modules)}")

    dispatch = {
        "gestures": install_gestures,
        "keyboard": install_keyboard,
        "toggles": install_toggles,
        "autorotate": install_autorotate,
        "greeter": install_greeter,
        "passwordless": install_passwordless,
    }
    for mod in modules:
        if mod in dispatch:
            dispatch[mod](manifest)
            if mod not in manifest["modules"]:
                manifest["modules"].append(mod)

    install_launchers(manifest)
    manifest["installed_at"] = time.strftime("%Y-%m-%d %H:%M:%S")
    save_manifest(manifest)
    reload_desktop()
    log("\n✓ Installation complete!")
    return 0


def do_uninstall() -> int:
    log("=== Uninstalling Omarchy Touch Optimizations ===")
    manifest = load_manifest()

    # Stop background processes & services
    log("Stopping touch services...")
    run(["systemctl", "--user", "disable", "--now", "omarchy-auto-rotate.service"])
    run(["systemctl", "--user", "disable", "--now", "omarchy-touch-terminal-paste.service"])
    run(["pkill", "-f", "watch-onscreen-keyboard"])
    run(["pkill", "-x", "wvkbd-mobintl"])

    # Remove created files
    for fpath in manifest.get("created_files", []):
        p = Path(fpath)
        if p.exists() or p.is_symlink():
            p.unlink()
            log(f"  Removed {p}")

    # Remove created directories
    for dpath in manifest.get("created_dirs", []):
        p = Path(dpath)
        if p.exists():
            shutil.rmtree(p)
            log(f"  Removed {p}")

    # Restore backed-up files
    for orig_str, bak_str in manifest.get("backed_up_files", {}).items():
        orig = Path(orig_str)
        bak = Path(bak_str)
        if not bak.exists() and not bak.is_symlink():
            continue
        orig.parent.mkdir(parents=True, exist_ok=True)
        if orig.exists() or orig.is_symlink():
            if orig.is_dir() and not orig.is_symlink():
                shutil.rmtree(orig)
            else:
                orig.unlink()
        if bak.is_dir() and not bak.is_symlink():
            shutil.copytree(bak, orig, symlinks=True)
        else:
            shutil.copy2(bak, orig, follow_symlinks=False)
        log(f"  Restored {orig}")

    # Restore greetd if modified
    if manifest.get("greetd_installed") or GREETD_BACKUP.exists():
        log("Restoring original /etc/greetd/config.toml...")
        restore_cmd = f"""
set -euo pipefail
if [ -e "{GREETD_BACKUP}" ]; then
  mv -f "{GREETD_BACKUP}" "{GREETD_CONFIG}"
fi
rm -rf "{GREETD_TARGET}"
"""
        cmd = ["bash", "-c", restore_cmd]
        if shutil.which("omarchy-shell"):
            run([
                "omarchy-shell", "-q", "omarchy.polkit", "expect",
                " ".join(cmd),
                "Restore original greetd login greeter configuration",
            ])
        res = run(["pkexec", *cmd])
        if res.returncode == 0:
            log("✓ Restored original greetd configuration")
        else:
            log(f"⚠ Could not restore greetd automatically: {res.stderr.strip()}")

    # Clean up state
    if STATE_DIR.exists():
        shutil.rmtree(STATE_DIR)

    run(["systemctl", "--user", "daemon-reload"])
    reload_desktop()
    log("\n✓ Uninstalled cleanly and restored your initial Omarchy configuration!")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description="Omarchy Touch Optimizations Engine")
    sub = parser.add_subparsers(dest="action", required=True)

    inst = sub.add_parser("install")
    inst.add_argument(
        "--modules",
        nargs="+",
        default=["gestures", "keyboard", "toggles", "autorotate", "greeter"],
        choices=["gestures", "keyboard", "toggles", "autorotate", "greeter", "passwordless"],
    )
    sub.add_parser("uninstall")
    sub.add_parser("status")

    args = parser.parse_args()
    if args.action == "install":
        return do_install(args.modules)
    if args.action == "uninstall":
        return do_uninstall()
    if args.action == "status":
        print(json.dumps(load_manifest(), indent=2))
        return 0
    return 1


if __name__ == "__main__":
    sys.exit(main())
