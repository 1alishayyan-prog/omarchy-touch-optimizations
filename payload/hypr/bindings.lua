-- Keep only your personal keybinding overrides here. Add new bindings with
-- o.bind or replace defaults with o.rebind.

-- See current bindings and descriptions:
--   omarchy menu keybindings --print

-- To disable every Omarchy default binding, set this in
-- ~/.config/hypr/hyprland.lua before require("default.hypr.omarchy"), then add
-- only the bindings you want below:
--   omarchy_default_bindings = false

-- To disable only the preinstalled app/webapp bindings, set this in the same
-- place in ~/.config/hypr/hyprland.lua:
--   omarchy_preinstalled_bindings = false

-- Add a new binding. xdg-terminal-exec opens the default terminal.
-- o.bind("SUPER + SHIFT + R", "SSH", "xdg-terminal-exec -e ssh your-server")

-- Change an existing binding. o.rebind takes the same arguments as o.bind.
-- This example replaces the default file manager with Flea.
-- o.rebind("SUPER + SHIFT + F", "File manager", { launch = "flea" })

-- Disable a default binding without replacing it.
-- hl.unbind("SUPER + SHIFT + B")

-- Logitech MX Keys examples:
-- o.bind("SUPER + H", nil, "voxtype record toggle")
-- o.bind("SUPER + PERIOD", nil, { panel = "omarchy.emojis" })

-- Keep the normal layout controls between scrolling and floating only.
-- SUPER + L previously cycled all three Omarchy layouts; SUPER + ALT + L cycled backward.
o.rebind("SUPER + L", "Toggle scrolling/floating layout", (os.getenv("HOME") or "") .. "/.local/bin/toggle-workspace-layout")
o.rebind("SUPER + ALT + L", "Toggle scrolling/floating layout", (os.getenv("HOME") or "") .. "/.local/bin/toggle-workspace-layout")
o.rebind("XF86Display", "Toggle scrolling/floating layout", (os.getenv("HOME") or "") .. "/.local/bin/toggle-workspace-layout")

-- Keep keyboard minimization in the same restore order as titlebar and touch.
o.rebind("SUPER + M", "Minimize window to the top bar", (os.getenv("HOME") or "") .. "/.local/bin/touch-window-shelf minimize")

o.bind("SUPER + ALT + V", "Paste from recent clipboard", "omarchy-shell shell summon thedrdeveloper.quick-paste")

-- Sleep cleanly on power button press (replaces Power Menu and debounces wake presses).
o.rebind("XF86PowerOff", "Suspend tablet", (os.getenv("HOME") or "") .. "/.local/bin/omarchy-tablet-power-button", { locked = true })
