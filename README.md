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

## Touch Gestures Reference

Every gesture can be toggled live from the **Touch Gestures (`󰟸`)** widget in the top-left bar:

| Gesture | Action |
| :--- | :--- |
| **Bottom Corners Swipe Up** | Toggle On-Screen Keyboard |
| **Bottom Center Swipe Up** | Reveal Favorites Dock |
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
