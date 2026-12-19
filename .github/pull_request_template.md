## Summary
<!-- Briefly describe what this PR adds or fixes. -->

## Type of Change
- [ ] Bug fix
- [ ] New touch gesture / bar widget / optimization
- [ ] Installer or rollback improvement
- [ ] Documentation update

## Device & Environment Tested
- **Device:** <!-- e.g. Chromebook, Surface, ThinkPad Yoga -->
- **Omarchy Version:** <!-- output of `omarchy version` -->

## Checklist
- [ ] No hardcoded `/home/<user>/` paths (uses `$HOME` / `os.getenv("HOME")` / `Quickshell.env("HOME")`)
- [ ] Does not modify `/usr/share/omarchy/`
- [ ] Preserves existing user settings in `~/.config/omarchy/shell.json`
- [ ] Verified clean install and `omarchy-touch-installer --uninstall` rollback
- [ ] Attached screenshots or a short recording (if UI/bar/keyboard changed)
