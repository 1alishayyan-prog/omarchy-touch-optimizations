# Omarchy Touch Optimizations

> Made for the Omarchy touchscreen, 2-in-1, and Chromebook community by **thedrdeveloper**.

A complete touchscreen, 2-in-1, and Chromebook optimization suite for [Omarchy Linux](https://omarchy.org/) — featuring a native **GTK4 / Libadwaita GUI installer**, **12 toggleable multi-finger gestures**, a **4-mode on-screen keyboard**, **custom bar toggles** (Keyboard, Dock, Gestures, Minimized Apps, Screenshot, Quick Paste), **auto-rotation**, a **`greetd` touch login keyboard**, and **one-click full rollback**.

---

## Quick Install

Paste this single command into your Omarchy terminal:

```bash
curl -fsSL https://raw.githubusercontent.com/1alishayyan-prog/omarchy-touch-optimizations/main/install.sh | bash
```

This downloads the repository to `~/.local/share/omarchy-touch-optimizations` and launches the **GUI Installer**, where you can choose which optimizations to install.

---

## What's Included

All recommended modules are enabled by default in the GUI installer; **Passwordless Login** is **OFF by default** and clearly explained inline.

| Module | Default | Description |
| :--- | :---: | :--- |
| **Touch Gestures, Hyprgrass & Floating Windows** | Recommended (ON) | 12 customizable multi-finger gestures (`hyprgrass-touch-corners.so`), `ydotool` drag-to-select & auto-copy, touch-sized floating window titlebars (`workspace-modes.lua`), and `toggle-workspace-layout` (automatically un-fullscreens & floats open windows). |
| **On-Screen Keyboard (`wvkbd`) & Auto-Show** | Recommended (ON) | Custom `wvkbd-mobintl` with 4 modes (**Full**, **Float Left**, **Float Right**, **Above**), automatic window dodging, and auto-show on Polkit authentication dialogs. |
| **Custom Bar Toggles & Touch Panels** | Recommended (ON) | Live top-bar toggles for **Gestures**, **Keyboard**, **Favorites Dock**, **Minimized Apps shelf**, **Screenshot picker**, **Quick Paste**, plus touch-tuned bar/system panels. Merges safely into `~/.config/omarchy/shell.json` without overwriting your personal clock cities, pinned apps, or idle settings. |
| **Auto-Rotation & Touch Alignment** | Recommended (ON) | `omarchy-auto-rotate` accelerometer daemon + automatic touchscreen coordinate alignment on Hyprland reload. |
| **Touch Login Greeter (`greetd`)** | Recommended (ON) | Adds an on-screen keyboard to the `greetd` login screen so you can sign in without a physical keyboard while keeping password security. |
| **Passwordless Login (Autologin)** | Optional (OFF) | Runs `omarchy setup security passwordless login always`. **Why optional?** Disabling login passwords reduces security; it is only necessary for fully keyboardless boot with disk-encryption autologin. If you want password security without a hardware keyboard, leave this OFF and use the **Touch Login Greeter (`greetd`)** instead. |

> **Note:** Personal screensavers are intentionally excluded so this package stays strictly focused on touchscreen & tablet optimizations.

---

## Detailed Feature Breakdown

### 1. Touch Gestures & Floating Window Management
* **12 Live-Toggleable Hyprgrass Gestures:** Powered by a custom `hyprgrass-touch-corners.so` plugin and stored in `~/.config/omarchy/touch-gestures.json` — turn any gesture on or off instantly from the top bar without editing config files.
* **Smart Scrolling ↔ Floating Layout Toggle (`toggle-workspace-layout`):** Triggered via **3-finger swipe up**, `Super + L`, or the Workspaces widget. Switching to floating mode automatically un-fullscreens and floats all mapped windows on the active workspace so they are immediately touch-draggable.
* **Touch-Sized Floating Titlebars (`workspace-modes.lua`):** Larger, finger-friendly titlebar controls for left-half snap, right-half snap, minimize to bar, and close.
* **1-Finger Long-Press Text Selection & Quick Paste:** Long-press and drag inside any app or terminal to perform a virtual mouse drag (`ydotool`) that selects text and auto-copies on release; long-press and hold still to summon **Quick Paste**.
* **Instant Terminal Touch Paste (`omarchy-touch-terminal-paste.service`):** Passive, non-grabbing touchscreen listener that detects **1-finger double-tap** or **2-finger tap** inside any terminal (`foot`, `alacritty`, `kitty`, `ghostty`) to paste the latest clipboard item with zero conflict with Hyprgrass swipes or pinches.
* **Window Shelf & Scratchpad:** Minimize windows to the top bar (`touch-window-shelf`), restore them with a 2-finger swipe down on empty desktop space, park/retrieve windows with a 3-finger pinch, and recover off-screen floating windows with a 3-finger tap (`restore-window-position`).

### 2. On-Screen Keyboard (`wvkbd-mobintl`) & Smart Auto-Show
* **4 Instant Keyboard Layouts:** Switch live between **Full** (bottom-docked), **Float Left** (62% compact rounded), **Float Right**, and **Above** (top-floating) from the bar toggle.
* **Automatic Window Dodging (`watch-onscreen-keyboard` & `onscreen-keyboard-window-transition`):** Watches Hyprland layer events so active windows shift smoothly out of the way when the keyboard opens and restore when it closes.
* **Polkit Password Prompt Auto-Show:** Automatically reveals the on-screen keyboard whenever an `omarchy-polkit` authorization dialog pops up and hides it once dismissed.
* **Bottom-Corner Edge Trigger:** Swipe up from the bottom-left or bottom-right corner at any time to toggle the keyboard.

### 3. Custom Bar Toggles & Touch-Tuned Panels (`thedrdeveloper.*`)
* **Touch Gestures Toggle (`thedrdeveloper.gestures`):** Interactive popup card listing all 12 gestures with live switches, active count badge, Reset Defaults, and quick `input.lua` editor access.
* **Keyboard Toggle (`thedrdeveloper.keyboard-toggle`):** Show/Hide button, 2×2 layout switcher (Full / Float Left / Float Right / Above), and Quick Clipboard shortcut.
* **Favorites Dock & App Grid (`thedrdeveloper.dock` & `thedrdeveloper.favorites-toggle`):** Touch-scrollable dock, Favorites reveal toggle, desktop launchers (`omarchy-desktop-pin`), and bottom-center edge swipe reveal.
* **Minimized Apps Shelf (`thedrdeveloper.minimized-apps`):** Displays tap-friendly pills in the top bar for every minimized window so you can restore any app in one tap.
* **Quick Paste Overlay (`thedrdeveloper.quick-paste`):** Touch-friendly recent clipboard history overlay (summoned via 1-finger hold, Keyboard menu, or `Super + Alt + V`) — includes a collapsible **Touch Copy / Paste Controls** drawer to toggle **1F Double-Tap (Terminal)**, **2F Tap (Terminal)**, **2F Tap (Global)**, **1F Long-Press Hold**, and **1F Long-Press + Drag Copy** on/off live, automatically reloading Hyprland and restarting `omarchy-touch-terminal-paste.service` so changes apply immediately.
* **Screenshot Toggle (`thedrdeveloper.screenshot-toggle`):** Tap to choose fullscreen, region, or window capture.
* **Touch-Tuned System Panels:** Enhanced `thedrdeveloper.bar`, `thedrdeveloper.workspaces`, `thedrdeveloper.monitor` (brightness, color temperature & manual rotation controls), `thedrdeveloper.network` (touch-friendly Wi-Fi list), `thedrdeveloper.power` (battery, power profile & live CPU/GPU/RAM telemetry via `omarchy-tablet-performance`), `thedrdeveloper.themes`, and `thedrdeveloper.settings`.

### 4. Auto-Rotation & Touch Coordinate Alignment
* **Accelerometer Daemon (`omarchy-auto-rotate.service`):** Reads built-in IIO accelerometer axes, filters tilt noise, rotates the internal display (`eDP-`/`LVDS-`/`DSI-`), and keeps `input:touchdevice:transform` synchronized so touch taps always match the screen orientation.
* **Reload Alignment Hook:** Automatically re-aligns touchscreen coordinates on every Hyprland config reload.

### 5. Keyboardless Login Options
* **Touch Login Greeter (`greetd`) — Recommended (ON by default):** Installs a custom QML on-screen keyboard (`omarchy-touch-greeter`) for `greetd` while backing up `/etc/greetd/config.toml` to `/etc/greetd/config.toml.before-touch-keyboard`. Lets you sign in securely without attaching a hardware keyboard.
* **Passwordless Login — Optional (OFF by default):** Available in the GUI installer for users who need automatic login / disk-encryption boot without a keyboard, with an inline explanation comparing it against the Touch Login Greeter.

### 6. Non-Destructive Merging & One-Click Rollback
* **Preserves Your Setup:** Merges touch widgets into your existing `~/.config/omarchy/shell.json` without wiping your clock cities, pinned apps, or idle settings.
* **Complete Snapshot Backup:** Every modified file is backed up once to `~/.local/state/omarchy-touch/backup/` before any changes are written, and can be restored cleanly with one click from the Congratulations GUI or `omarchy-touch-installer --uninstall`.

---

## Touch Gestures Reference

Every gesture can be toggled live from the **Touch Gestures (`󰟸`)** widget in the top-left bar:

| Gesture | Action |
| :--- | :--- |
| **Bottom Corners Swipe Up** | Toggle On-Screen Keyboard |
| **Bottom Center Swipe Up** | Reveal Favorites Dock |
| **1F Double-Tap (Terminal)** | Instant paste latest clipboard into terminal (`omarchy-touch-terminal-paste`) |
| **1F Long-Press + Drag** | Select text & auto-copy on release |
| **1F Long-Press Hold** | Open Quick Paste clipboard menu |
| **1F Top Edge + Drag Down** | Float & move a tiled window |
| **2F Swipe Left / Right** | Snap window to left / right half |
| **2F Swipe Up** | Minimize window to top bar shelf |
| **2F Swipe Down (Desktop)** | Restore last minimized window |
| **2F Tap** | Quick paste latest clipboard item |
| **3F Swipe Left / Right** | Scroll windows / switch desktop |
| **3F Swipe Up** | Toggle Scrolling ↔ Floating layout |
| **3F Swipe Down** | Close the touched window |
| **3F Pinch Out / In** | Park / Retrieve scratchpad window |
| **3F Tap** | Bring off-screen floating window back |
| **4F Swipe Left / Right** | Switch workspaces |
| **4F Swipe Up / Down** | Fullscreen / Region screenshot (save & copy) |

---

## Screenshots

| Top Bar & Minimized Shelf | Keyboard Layout Menu | Favorites Dock |
| :---: | :---: | :---: |
| ![Top bar minimized](screenshots/01-top-bar-minimized.png) | ![Keyboard menu](screenshots/09-keyboard-menu.png) | ![Favorites dock](screenshots/02-favorites-dock.png) |

| Polkit Auto-Show Keyboard | Display Rotation Controls | Screenshot Picker |
| :---: | :---: | :---: |
| ![Password prompt keyboard](screenshots/16-password-prompt-keyboard.png) | ![Display rotation](screenshots/17-display-rotation-controls.png) | ![Screenshot toggle](screenshots/07-screenshot-toggle.png) |

---

## Post-Install Guide & Full Rollback

* After installation finishes, the **Congratulations & Touch Controls Briefing GUI** launches automatically. You can reopen it anytime with:
  ```bash
  omarchy-touch-guide
  ```
* **If anything goes wrong**, click **Uninstall & Revert Changes** directly inside the Congratulations GUI — or run:
  ```bash
  omarchy-touch-installer --uninstall
  ```
  All original Hyprland, Omarchy Shell, and `greetd` configs are backed up to `~/.local/state/omarchy-touch/backup/` before any changes are made and restored automatically on uninstall.
