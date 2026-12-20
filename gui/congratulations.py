#!/usr/bin/env python3
"""
Omarchy Touch Optimizations — Congratulations & Interactive Touch Briefing GUI
Shown automatically after installation. Briefs the user on all touch gestures,
on-screen keyboard modes, custom bar toggles, login/rotation setup, and offers
one-click access to re-run the installer or uninstall back to initial state.
"""

import subprocess
import sys
from pathlib import Path

import gi

gi.require_version("Gtk", "4.0")
gi.require_version("Adw", "1")
from gi.repository import Adw, Gtk  # noqa: E402

REPO_ROOT = Path(__file__).resolve().parent.parent
INSTALLER = REPO_ROOT / "gui/installer.py"

GESTURE_SECTIONS = [
    (
        "Edge Swipes",
        [
            ("⤒ Bottom Edge Up", "Show / Hide On-Screen Keyboard", "Swipe up from anywhere along the bottom edge of the active screen."),
            ("⤒ Bottom Center Up", "Reveal Favorites Dock", "Swipe up from the middle of the bottom edge (when keyboard swipe is off)."),
        ],
    ),
    (
        "1-Finger Long Press",
        [
            ("1F Double-Tap (Terminal)", "Instant Terminal Paste", "Double-tap anywhere inside a terminal (foot, alacritty, kitty, ghostty) to paste the latest clipboard item."),
            ("1F Hold + Drag", "Select Text & Auto-Copy", "Press and hold inside a window, then drag to select text; releases and copies automatically."),
            ("1F Hold Still", "Open Quick Paste Menu", "Press and hold inside a terminal or text field to open your recent clipboard items."),
            ("1F Top Edge + Drag Down", "Float & Move Tiled Window", "Press and hold a tiled window's top edge and drag downward to float and move it."),
        ],
    ),
    (
        "2-Finger Gestures",
        [
            ("2F Swipe ← / →", "Snap Window Half", "Snaps the active window cleanly to the left or right half of the screen."),
            ("2F Swipe ↑", "Minimize to Top Bar", "Minimizes the window into the touch-friendly Minimized Apps bar shelf."),
            ("2F Swipe ↓ (Desktop)", "Restore Minimized Window", "Swipe down with 2 fingers on empty desktop space to restore the last minimized window."),
            ("2F Tap", "Quick Paste", "Pastes the latest clipboard item (text or image). Toggleable in the Gestures bar widget."),
        ],
    ),
    (
        "3-Finger Gestures",
        [
            ("3F Swipe ← / →", "Scroll Windows / Switch Desktop", "Scrolls through windows in scrolling layout or switches desktops."),
            ("3F Swipe ↑", "Toggle Scrolling ↔ Floating Layout", "Switches between scrolling and floating mode (automatically un-fullscreens & floats open windows)."),
            ("3F Swipe ↓", "Close Touched Window", "Closes the specific window you touched."),
            ("3F Pinch Out / In", "Scratchpad Park / Retrieve", "Pinch out to park a window into scratchpad; pinch in to retrieve it."),
            ("3F Tap", "Recover Off-Screen Window", "Pulls a floating window back inside the visible monitor area."),
        ],
    ),
    (
        "4-Finger Gestures",
        [
            ("4F Swipe ← / →", "Switch Workspaces", "Moves to the next or previous workspace."),
            ("4F Swipe ↑", "Fullscreen Screenshot", "Captures the full screen, saves it, and copies it to clipboard."),
            ("4F Swipe ↓", "Region Screenshot", "Lets you drag-select a region to screenshot, save, and copy."),
        ],
    ),
]

BAR_TOGGLES = [
    ("󰟸 Touch Gestures (Top Left)", "Tap to open the live gesture card — toggle any of the 12 gestures on/off instantly, reset defaults, or edit input.lua."),
    ("󰌌 On-Screen Keyboard (Top Right)", "Tap to Show/Hide the keyboard, switch between 4 layouts (Full, Float Left, Float Right, Above), or open Quick Clipboard."),
    ("★ Favorites / Dock Toggle (Top Right)", "One-tap toggle to reveal or hide your touch-optimized Favorites Dock & App Grid."),
    ("▭ Minimized Apps Shelf (Top Left)", "Shows tap-friendly buttons for every minimized window so you can restore any app with one tap."),
    ("󰹑 Screenshot Picker (Top Right)", "Touch-friendly screenshot capture menu (fullscreen, region, window)."),
    ("󰅌 Quick Paste Overlay", "Also bound to Super + Alt + V and 1-finger long-press hold — tap any recent clipboard entry to paste."),
]


class CongratulationsWindow(Adw.ApplicationWindow):
    def __init__(self, app: Adw.Application) -> None:
        super().__init__(application=app)
        self.set_title("Congratulations — Omarchy Touch Optimizations")
        self.set_default_size(740, 760)

        toolbar_view = Adw.ToolbarView()
        self.set_content(toolbar_view)

        # Header with ViewSwitcher
        header = Adw.HeaderBar()
        self.stack = Adw.ViewStack()

        switcher = Adw.ViewSwitcher()
        switcher.set_stack(self.stack)
        switcher.set_policy(Adw.ViewSwitcherPolicy.WIDE)
        header.set_title_widget(switcher)
        toolbar_view.add_top_bar(header)

        # Build tabs
        self.stack.add_titled_with_icon(
            self._build_gestures_page(), "gestures", "Touch Gestures", "input-touchpad-symbolic"
        )
        self.stack.add_titled_with_icon(
            self._build_toggles_page(), "toggles", "Keyboard & Bar", "input-keyboard-symbolic"
        )
        self.stack.add_titled_with_icon(
            self._build_tips_page(), "tips", "Login & Recovery", "security-high-symbolic"
        )

        toolbar_view.set_content(self.stack)

        # Bottom action bar with Uninstall / Re-run / Done
        bottom = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=10)
        bottom.set_margin_top(10)
        bottom.set_margin_bottom(12)
        bottom.set_margin_start(16)
        bottom.set_margin_end(16)

        uninstall_btn = Gtk.Button(label="Uninstall & Revert Changes")
        uninstall_btn.add_css_class("destructive-action")
        uninstall_btn.connect("clicked", self.on_uninstall)

        rerun_btn = Gtk.Button(label="Re-run Installer")
        rerun_btn.connect("clicked", self.on_rerun)

        spacer = Gtk.Box()
        spacer.set_hexpand(True)

        done_btn = Gtk.Button(label="Done")
        done_btn.add_css_class("suggested-action")
        done_btn.add_css_class("pill")
        done_btn.connect("clicked", lambda *_: self.close())

        bottom.append(uninstall_btn)
        bottom.append(rerun_btn)
        bottom.append(spacer)
        bottom.append(done_btn)
        toolbar_view.add_bottom_bar(bottom)

    def _wrap_page(self, child: Gtk.Widget) -> Gtk.ScrolledWindow:
        scroll = Gtk.ScrolledWindow()
        scroll.set_policy(Gtk.PolicyType.NEVER, Gtk.PolicyType.AUTOMATIC)
        clamp = Adw.Clamp()
        clamp.set_maximum_size(680)
        clamp.set_margin_top(18)
        clamp.set_margin_bottom(22)
        clamp.set_margin_start(16)
        clamp.set_margin_end(16)
        clamp.set_child(child)
        scroll.set_child(clamp)
        return scroll

    def _build_gestures_page(self) -> Gtk.Widget:
        box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=16)

        # Celebratory banner
        hero = Gtk.Frame()
        hero.add_css_class("card")
        hero_inner = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=6)
        hero_inner.set_margin_top(14)
        hero_inner.set_margin_bottom(14)
        hero_inner.set_margin_start(16)
        hero_inner.set_margin_end(16)

        h1 = Gtk.Label(label="🎉 Congratulations! Omarchy Touch Optimizations Are Ready")
        h1.add_css_class("title-2")
        h1.set_wrap(True)
        h1.set_xalign(0)
        h2 = Gtk.Label(
            label="Made for the Omarchy touch & tablet community by thedrdeveloper. Your touchscreen "
            "gestures, custom bar toggles, on-screen keyboard, and floating-window controls are "
            "installed and active. Reopen this guide anytime by running omarchy-touch-guide."
        )
        h2.set_wrap(True)
        h2.set_xalign(0)
        h2.add_css_class("dim-label")
        hero_inner.append(h1)
        hero_inner.append(h2)
        hero.set_child(hero_inner)
        box.append(hero)

        for section_title, items in GESTURE_SECTIONS:
            group = Adw.PreferencesGroup(title=section_title)
            for badge, title, desc in items:
                row = Adw.ActionRow(title=title, subtitle=desc)
                pill = Gtk.Label(label=badge)
                pill.add_css_class("caption-heading")
                pill.set_margin_end(6)
                row.add_prefix(pill)
                group.add(row)
            box.append(group)

        return self._wrap_page(box)

    def _build_toggles_page(self) -> Gtk.Widget:
        box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=16)

        kb_group = Adw.PreferencesGroup(
            title="On-Screen Keyboard Modes",
            description="Tap the Keyboard icon (󰌌) in the top-right bar to switch layouts on the fly.",
        )
        for title, desc in [
            ("Full (Bottom Docked)", "Full-width bottom keyboard; windows automatically shift upward to stay visible."),
            ("Float Left / Float Right", "Compact 62% floating keyboard with rounded corners for one-handed or split-screen typing."),
            ("Above (Top Floating)", "Places the floating keyboard at the top of the screen when editing near the bottom."),
            ("Polkit Auto-Show", "The keyboard opens automatically whenever an authentication dialog appears and hides when done."),
        ]:
            kb_group.add(Adw.ActionRow(title=title, subtitle=desc))
        box.append(kb_group)

        toggles_group = Adw.PreferencesGroup(
            title="Custom Bar Toggles & Panels",
            description="Every custom touch control added to your Omarchy bar:",
        )
        for title, desc in BAR_TOGGLES:
            toggles_group.add(Adw.ActionRow(title=title, subtitle=desc))
        box.append(toggles_group)

        return self._wrap_page(box)

    def _build_tips_page(self) -> Gtk.Widget:
        box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=16)

        login_group = Adw.PreferencesGroup(
            title="Login Greeter & Auto-Rotation",
            description="How keyboardless login and tablet rotation work on your system.",
        )
        for title, desc in [
            (
                "Touch Login Greeter (greetd)",
                "Provides an on-screen keyboard right on the login screen so you stay password-protected without needing a hardware keyboard.",
            ),
            (
                "Passwordless Login (Optional)",
                "If you skipped it during install and later want keyboardless boot for disk encryption autologin, run: setup-touch-passwordless-boot",
            ),
            (
                "Automatic Screen Rotation",
                "omarchy-auto-rotate watches your built-in accelerometer and keeps touchscreen coordinates aligned automatically. "
                "You can also rotate manually from the Display panel in the top-right bar.",
            ),
        ]:
            login_group.add(Adw.ActionRow(title=title, subtitle=desc))
        box.append(login_group)

        recovery_group = Adw.PreferencesGroup(
            title="Something Not Working? Easy Rollback",
            description="All your original files were backed up to ~/.local/state/omarchy-touch/backup/.",
        )
        recovery_group.add(
            Adw.ActionRow(
                title="One-Click Uninstall & Restore",
                subtitle="Click 'Uninstall & Revert Changes' below (or run omarchy-touch-installer --uninstall) "
                "to remove every installed script, plugin, and service and restore your initial Omarchy setup.",
            )
        )
        box.append(recovery_group)

        return self._wrap_page(box)

    def on_rerun(self, _btn) -> None:
        subprocess.Popen([sys.executable, str(INSTALLER)], start_new_session=True)
        self.close()

    def on_uninstall(self, _btn) -> None:
        subprocess.Popen([sys.executable, str(INSTALLER), "--uninstall"], start_new_session=True)
        self.close()


class CongratulationsApp(Adw.Application):
    def __init__(self) -> None:
        super().__init__(application_id="io.github.omarchy.touch.guide")

    def do_activate(self) -> None:
        win = self.props.active_window
        if not win:
            win = CongratulationsWindow(self)
        win.present()


if __name__ == "__main__":
    app = CongratulationsApp()
    sys.exit(app.run([]))
