# Contributing to Omarchy Touch Optimizations

Thank you for helping improve touchscreen, 2-in-1, and Chromebook support on Omarchy!

## How to Contribute
1. **Fork** this repository on GitHub.
2. Create a feature branch from `main` (e.g., `git checkout -b fix/touch-rotation`).
3. Make focused, atomic changes and test them on your Omarchy machine.
4. Open a **Pull Request** against `main` using the PR template.

All pull requests are reviewed by `@1alishayyan-prog` before merging.

## Guidelines
* **Never modify `/usr/share/omarchy/`:** All customizations must live in user-safe paths (`~/.config/`, `~/.local/bin/`, `~/.local/share/`, `~/.local/lib/`) or `/usr/local/share/` for `greetd`.
* **Keep paths portable:** Always use `$HOME`, `os.getenv("HOME")`, or `Quickshell.env("HOME")` — never hardcode usernames or `/home/<user>/` paths.
* **Non-destructive config updates:** Never overwrite a user's personal `shell.json` settings (cities, pinned apps, idle timers, themes); merge changes cleanly instead.
* **Preserve rollback safety:** Any new files or configs installed by `scripts/engine.py` must be tracked in the manifest so `uninstall` restores the system to its initial state.
* **No personal data or binaries with debug paths:** Do not commit tokens, credentials, personal screensavers, or unstripped binaries containing local build paths.
* **Include screenshots:** For any bar widget, dock, keyboard, or GUI change, attach before/after screenshots to your PR.
