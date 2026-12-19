#!/usr/bin/env python3
"""
Omarchy Touch Optimizations — GTK4 / Libadwaita GUI Installer
Allows selecting recommended touch modules (all ON by default except optional
Passwordless Login), installs packages & configs via scripts/engine.py,
and launches the Congratulations & Touch Controls Briefing GUI on completion.
"""

import json
import os
import subprocess
import sys
import threading
from pathlib import Path

import gi

gi.require_version("Gtk", "4.0")
gi.require_version("Adw", "1")
from gi.repository import Adw, GLib, Gtk  # noqa: E402

REPO_ROOT = Path(__file__).resolve().parent.parent
ENGINE = REPO_ROOT / "scripts/engine.py"
CONGRATS = REPO_ROOT / "gui/congratulations.py"
STATE_MANIFEST = (
    Path(os.environ.get("XDG_STATE_HOME", Path.home() / ".local/state"))
    / "omarchy-touch/manifest.json"
)

RECOMMENDED_MODULES = [
    (
        "gestures",
        "Touch Gestures, Hyprgrass & Floating Windows",
        "12 toggleable multi-finger gestures (2F snap/minimize, 3F scroll/layout/close/pinch, "
        "4F desktop/screenshot, 1F long-press select & paste, bottom-edge keyboard & dock), "
        "touch-sized floating titlebars, and scrolling/floating toggle.",
    ),
    (
        "keyboard",
        "On-Screen Keyboard (wvkbd) & Auto-Show",
        "Custom wvkbd-mobintl with 4 layouts (Full, Float Left, Float Right, Above), "
        "automatic window dodging, and auto-show on Polkit password prompts.",
    ),
    (
        "toggles",
        "Custom Bar Toggles (Keyboard, Dock, Gestures & Panels)",
        "Adds your live bar toggles for Gestures, Keyboard, Favorites Dock, Minimized Apps, "
        "Screenshot, Quick Paste, and touch-sized panels. Merges safely into shell.json.",
    ),
    (
        "autorotate",
        "Auto-Rotation & Touch Alignment",
        "Accelerometer daemon (omarchy-auto-rotate) plus automatic touchscreen coordinate "
        "alignment whenever display rotation changes.",
    ),
    (
        "greeter",
        "Touch Login Greeter (greetd On-Screen Keyboard)",
        "Adds an on-screen keyboard to the greetd login screen so you can sign in "
        "without a physical keyboard while keeping password security.",
    ),
]


class InstallerWindow(Adw.ApplicationWindow):
    def __init__(self, app: Adw.Application, mode: str = "install") -> None:
        super().__init__(application=app)
        self.set_title("Omarchy Touch Optimizations")
        self.set_default_size(680, 780)
        self.switches: dict[str, Adw.SwitchRow] = {}
        self.busy = False

        # Main vertical layout
        toolbar_view = Adw.ToolbarView()
        self.set_content(toolbar_view)

        header = Adw.HeaderBar()
        title_widget = Adw.WindowTitle(
            title="Omarchy Touch Optimizations",
            subtitle="Touchscreen & Tablet Setup for Omarchy — by thedrdeveloper",
        )
        header.set_title_widget(title_widget)

        if STATE_MANIFEST.exists():
            self.guide_btn = Gtk.Button(label="Touch Guide")
            self.guide_btn.connect("clicked", self.on_open_guide)
            header.pack_start(self.guide_btn)

        toolbar_view.add_top_bar(header)

        # Scrollable content
        scroll = Gtk.ScrolledWindow()
        scroll.set_policy(Gtk.PolicyType.NEVER, Gtk.PolicyType.AUTOMATIC)
        toolbar_view.set_content(scroll)

        clamp = Adw.Clamp()
        clamp.set_maximum_size(640)
        clamp.set_margin_top(16)
        clamp.set_margin_bottom(20)
        clamp.set_margin_start(16)
        clamp.set_margin_end(16)
        scroll.set_child(clamp)

        self.main_box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=18)
        clamp.set_child(self.main_box)

        # Intro banner
        intro_box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=6)
        intro_title = Gtk.Label(label="Customize Your Omarchy Touch Experience")
        intro_title.add_css_class("title-2")
        intro_title.set_xalign(0)
        intro_sub = Gtk.Label(
            label="Select the touch optimizations to install. Existing configs are backed up "
            "automatically so you can revert to your initial state at any time."
        )
        intro_sub.set_wrap(True)
        intro_sub.set_xalign(0)
        intro_sub.add_css_class("dim-label")
        intro_box.append(intro_title)
        intro_box.append(intro_sub)
        self.main_box.append(intro_box)

        # Recommended modules group
        rec_group = Adw.PreferencesGroup(
            title="Recommended Touch Optimizations",
            description="Selected by default for the complete Chromebook / 2-in-1 / tablet experience.",
        )
        for key, title, subtitle in RECOMMENDED_MODULES:
            row = Adw.SwitchRow(title=title, subtitle=subtitle)
            row.set_active(True)
            rec_group.add(row)
            self.switches[key] = row
        self.main_box.append(rec_group)

        # Optional Passwordless Login group
        opt_group = Adw.PreferencesGroup(
            title="Optional — Keyboardless Boot",
            description="Off by default. Enable only if you want automatic sign-in without a password prompt.",
        )
        pw_row = Adw.SwitchRow(
            title="Passwordless Login (Autologin)",
            subtitle="Runs omarchy setup security passwordless login always",
        )
        pw_row.set_active(False)
        opt_group.add(pw_row)
        self.switches["passwordless"] = pw_row

        # Explicit explanation banner for why it's optional
        note_frame = Gtk.Frame()
        note_frame.add_css_class("card")
        note_label = Gtk.Label()
        note_label.set_markup(
            "<b>Why is this optional?</b>\n"
            "• Disabling your login password reduces device security, so it is <b>OFF by default</b>.\n"
            "• It is mainly needed if you use <b>disk encryption autologin</b> or want to boot straight "
            "to the desktop without attaching a physical keyboard.\n"
            "• <b>Prefer password protection without a keyboard?</b> Leave this OFF and keep "
            "<b>Touch Login Greeter (greetd)</b> enabled above — it gives you an on-screen keyboard "
            "right on the login screen instead."
        )
        note_label.set_wrap(True)
        note_label.set_xalign(0)
        note_label.set_margin_top(12)
        note_label.set_margin_bottom(12)
        note_label.set_margin_start(14)
        note_label.set_margin_end(14)
        note_frame.set_child(note_label)
        opt_group.add(note_frame)
        self.main_box.append(opt_group)

        # Progress / Log area (hidden until an action starts)
        self.log_group = Adw.PreferencesGroup(title="Progress Log")
        self.log_group.set_visible(False)

        log_box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=8)
        status_row = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=10)
        self.spinner = Gtk.Spinner()
        self.status_label = Gtk.Label(label="Ready")
        self.status_label.set_xalign(0)
        status_row.append(self.spinner)
        status_row.append(self.status_label)
        log_box.append(status_row)

        log_scroll = Gtk.ScrolledWindow()
        log_scroll.set_min_content_height(150)
        log_scroll.set_max_content_height(220)
        self.log_view = Gtk.TextView()
        self.log_view.set_editable(False)
        self.log_view.set_monospace(True)
        self.log_view.set_wrap_mode(Gtk.WrapMode.WORD_CHAR)
        self.log_view.set_top_margin(8)
        self.log_view.set_bottom_margin(8)
        self.log_view.set_left_margin(8)
        self.log_view.set_right_margin(8)
        self.log_buffer = self.log_view.get_buffer()
        log_scroll.set_child(self.log_view)
        log_box.append(log_scroll)

        self.log_group.add(log_box)
        self.main_box.append(self.log_group)

        # Bottom action bar
        action_bar = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=12)
        action_bar.set_margin_top(10)
        action_bar.set_margin_bottom(12)
        action_bar.set_margin_start(16)
        action_bar.set_margin_end(16)

        self.uninstall_btn = Gtk.Button(label="Uninstall & Restore Initial State")
        self.uninstall_btn.add_css_class("destructive-action")
        self.uninstall_btn.connect("clicked", self.on_uninstall_clicked)
        self.uninstall_btn.set_visible(STATE_MANIFEST.exists() or mode == "uninstall")

        spacer = Gtk.Box()
        spacer.set_hexpand(True)

        self.install_btn = Gtk.Button(label="Install Selected")
        self.install_btn.add_css_class("suggested-action")
        self.install_btn.add_css_class("pill")
        self.install_btn.connect("clicked", self.on_install_clicked)

        action_bar.append(self.uninstall_btn)
        action_bar.append(spacer)
        action_bar.append(self.install_btn)
        toolbar_view.add_bottom_bar(action_bar)

        if mode == "uninstall" and STATE_MANIFEST.exists():
            GLib.idle_add(self.on_uninstall_clicked, None)

    def append_log(self, text: str) -> None:
        end = self.log_buffer.get_end_iter()
        self.log_buffer.insert(end, text)
        mark = self.log_buffer.create_mark(None, self.log_buffer.get_end_iter(), False)
        self.log_view.scroll_to_mark(mark, 0.0, False, 0.0, 1.0)

    def set_busy(self, busy: bool, status: str) -> None:
        self.busy = busy
        self.install_btn.set_sensitive(not busy)
        self.uninstall_btn.set_sensitive(not busy)
        for sw in self.switches.values():
            sw.set_sensitive(not busy)
        self.log_group.set_visible(True)
        self.status_label.set_text(status)
        if busy:
            self.spinner.start()
        else:
            self.spinner.stop()

    def run_engine(self, args: list[str], status_text: str, on_done) -> None:
        self.log_buffer.set_text("")
        self.set_busy(True, status_text)

        def worker() -> None:
            proc = subprocess.Popen(
                [sys.executable, str(ENGINE), *args],
                stdout=subprocess.PIPE,
                stderr=subprocess.STDOUT,
                text=True,
                bufsize=1,
            )
            assert proc.stdout is not None
            for line in proc.stdout:
                GLib.idle_add(self.append_log, line)
            rc = proc.wait()
            GLib.idle_add(on_done, rc)

        threading.Thread(target=worker, daemon=True).start()

    def on_install_clicked(self, _btn) -> None:
        if self.busy:
            return
        selected = [k for k, sw in self.switches.items() if sw.get_active()]
        if not selected:
            dialog = Adw.MessageDialog(
                transient_for=self,
                heading="No Modules Selected",
                body="Please enable at least one touch optimization module before installing.",
            )
            dialog.add_response("ok", "OK")
            dialog.present()
            return

        def finish(rc: int) -> None:
            self.set_busy(False, "Installation complete!" if rc == 0 else "Installation finished with warnings.")
            self.uninstall_btn.set_visible(STATE_MANIFEST.exists())
            if rc == 0:
                subprocess.Popen(
                    [sys.executable, str(CONGRATS)],
                    start_new_session=True,
                )
                self.close()

        self.run_engine(["install", "--modules", *selected], "Installing selected touch optimizations...", finish)

    def on_uninstall_clicked(self, _btn) -> None:
        if self.busy:
            return
        dialog = Adw.MessageDialog(
            transient_for=self,
            heading="Uninstall & Restore Initial State?",
            body="This will remove all Omarchy Touch Optimizations scripts, plugins, and services, "
            "and restore your original backed-up Hyprland, Omarchy Shell, and greetd configs.",
        )
        dialog.add_response("cancel", "Cancel")
        dialog.add_response("uninstall", "Uninstall & Restore")
        dialog.set_response_appearance("uninstall", Adw.ResponseAppearance.DESTRUCTIVE)
        dialog.set_default_response("cancel")
        dialog.set_close_response("cancel")

        def on_response(_dlg, response: str) -> None:
            if response != "uninstall":
                return

            def finish(rc: int) -> None:
                self.set_busy(
                    False,
                    "Restored initial Omarchy configuration!" if rc == 0 else "Uninstall finished with warnings.",
                )
                self.uninstall_btn.set_visible(STATE_MANIFEST.exists())

            self.run_engine(["uninstall"], "Uninstalling and restoring backups...", finish)

        dialog.connect("response", on_response)
        dialog.present()

    def on_open_guide(self, _btn) -> None:
        subprocess.Popen([sys.executable, str(CONGRATS)], start_new_session=True)


class InstallerApp(Adw.Application):
    def __init__(self, mode: str = "install") -> None:
        super().__init__(application_id="io.github.omarchy.touch.installer")
        self.mode = mode

    def do_activate(self) -> None:
        win = self.props.active_window
        if not win:
            win = InstallerWindow(self, mode=self.mode)
        win.present()


if __name__ == "__main__":
    mode = "uninstall" if "--uninstall" in sys.argv else "install"
    app = InstallerApp(mode=mode)
    sys.exit(app.run([]))
