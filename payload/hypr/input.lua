-- Keep only your personal input overrides here. Uncommented settings below
-- replace Omarchy's defaults.

-- Keyboard layout and options.
-- See https://wiki.hypr.land/Configuring/Basics/Variables/#input
-- hl.config({
--   input = {
--     -- Use multiple keyboard layouts and switch between them with Left Alt + Right Alt.
--     kb_layout = "us,dk,eu",
--     kb_options = "omarchy:shift_caps_compose,grp:alts_toggle",
--
--     -- Use a specific keyboard variant if needed (e.g. intl for international keyboards).
--     kb_variant = "intl",
--
--     -- Change speed of keyboard repeat.
--     repeat_rate = 40,
--     repeat_delay = 250,
--
--     -- Start with numlock on by default.
--     numlock_by_default = true,
--
--     -- Increase sensitivity for mouse/trackpad (default: 0).
--     sensitivity = 0.35,
--
--     -- Turn off mouse acceleration (default: adaptive).
--     accel_profile = "flat",
--
--     touchpad = {
--       -- Use natural (inverse) scrolling.
--       natural_scroll = true,
--
--       -- Use two-finger clicks for right-click instead of lower-right corner.
--       clickfinger_behavior = true,
--
--       -- Control the speed of your scrolling.
--       scroll_factor = 0.4,
--
--       -- Enable the touchpad while typing.
--       disable_while_typing = false,
--
--       -- Left-click-and-drag with three fingers. Turn off Omarchy's
--       -- three-finger gestures with omarchy_default_gestures = false first.
--       drag_3fg = 1,
--
--       -- Make taps only click: a tap followed by a touch-and-move no longer
--       -- starts a drag or a text selection.
--       tap_and_drag = false,
--     },
--   },
-- })

-- Ignore the touchpad's three-finger tap. It is a middle click, which pastes
-- the last selected text in most apps. Limited to the touchpad, so a mouse's
-- middle button keeps working. Find your touchpad's name with: hyprctl devices
-- hl.bind("mouse:274", function() end, {
--   device = { inclusive = true, list = { "your-touchpad-name" } },
-- })

-- App-specific touchpad scroll speeds.
-- o.window("(Alacritty|kitty)", { scroll_touchpad = 1.5 })
-- o.window("foot", { scroll_touchpad = 2.0 })
-- o.window("com.mitchellh.ghostty", { scroll_touchpad = 0.2 })

-- Touchscreen gestures. Hyprland's native edge swipe changes workspaces;
-- Hyprgrass adds multi-finger and bottom-corner actions for the touchscreen.
hl.config({
  gestures = {
    workspace_swipe_touch = true,
    workspace_swipe_cancel_ratio = 0.15,
  },
  general = {
    resize_on_border = true,
    extend_border_grab_area = 24,
    snap = {
      enabled = true,
      monitor_gap = 18,
      window_gap = 18,
    },
  },
  plugin = {
    hyprgrass = {
      sensitivity = 2.5,
      edge_margin = 24,
      hold_touches = true,
      hold_touches_delay = 40,
      resize_on_border_long_press = true,
    },
  },
})

if hl.plugin.hyprgrass then
  local gestures_enabled = {
    edgeKeyboard = true,
    edgeDock = true,
    longPressTools = true,
    longPressPaste = true,
    longPressDragCopy = true,
    twoFingerSnap = true,
    twoFingerMinimize = true,
    twoFingerPaste = false,
    threeFingerClose = true,
    threeFingerLayout = true,
    threeFingerScroll = true,
    threeFingerPinch = true,
    fourFingerDesktop = true,
    fourFingerScreenshot = true,
  }
  do
    local gf = io.open((os.getenv("HOME") or "") .. "/.config/omarchy/touch-gestures.json", "r")
    if gf then
      local content = gf:read("*a") or ""
      gf:close()
      for k, v in content:gmatch('"([%w_]+)"%s*:%s*(%a+)') do
        if gestures_enabled[k] ~= nil and (v == "true" or v == "false") then
          gestures_enabled[k] = (v == "true")
        end
      end
    end
  end

  local ydotool_socket = (os.getenv("XDG_RUNTIME_DIR") or "/run/user/1000") .. "/.ydotool_socket"
  local function ydotool_cmd(args)
    return "YDOTOOL_SOCKET=" .. ydotool_socket .. " ydotool " .. args
  end

  local function send_universal_copy()
    local window = hl.get_active_window()
    local is_terminal = false
    if window then
      for _, tag in ipairs(window.tags or {}) do
        if tag:gsub("%*$", "") == "terminal" then
          is_terminal = true
          break
        end
      end
    end
    local mods = is_terminal and "CTRL SHIFT" or "CTRL"
    hl.dispatch(hl.dsp.send_key_state({ mods = mods, key = "C", state = "down" }))
    hl.timer(function()
      hl.dispatch(hl.dsp.send_key_state({ mods = mods, key = "C", state = "up" }))
    end, { timeout = 50, type = "oneshot" })
  end

  local function touch_to_logical(event)
    local monitor = hl.get_active_monitor()
    if not monitor or not event.monitor or not event.monitor.width or not event.monitor.height then
      return event.pos.x, event.pos.y, 1, 1
    end
    local scale_x = (monitor.width / (monitor.scale or 1)) / event.monitor.width
    local scale_y = (monitor.height / (monitor.scale or 1)) / event.monitor.height
    local x = event.pos.x * scale_x + (monitor.x or 0)
    local y = event.pos.y * scale_y + (monitor.y or 0)
    return x, y, scale_x, scale_y
  end

  -- 1-finger long press:
  --  * On a tiled window's top edge + drag down: floats & moves the window.
  --  * Inside a window + drag (>= 16 px): virtual left-button mouse drag to
  --    select text in any app or terminal, then auto-copies on release.
  --  * Inside a window + hold still (< 16 px): opens Quick Paste in terminals
  --    or any focused editable text field.
  local titlebar_drag = nil
  local drag_select = nil
  hl.plugin.hyprgrass.gesture({
    pattern = { kind = "longpress", fingers = 1 },
    action = {
      start = function(event)
        titlebar_drag = nil
        drag_select = nil
        local lx, ly, scale_x, scale_y = touch_to_logical(event)
        for _, window in ipairs(hl.get_windows()) do
          local monitor = window.monitor
          if monitor and not window.floating and (window.fullscreen or 0) == 0 then
            local w_scale_x = (monitor.width / (monitor.scale or 1)) / event.monitor.width
            local w_scale_y = (monitor.height / (monitor.scale or 1)) / event.monitor.height
            local wx = event.pos.x * w_scale_x + (monitor.x or 0)
            local wy = event.pos.y * w_scale_y + (monitor.y or 0)
            local titlebar_top = window.at.y - 56
            local titlebar_bottom = window.at.y + 12
            if wx >= window.at.x and wx <= window.at.x + window.size.x
              and wy >= titlebar_top and wy <= titlebar_bottom then
              titlebar_drag = { window = window, scale_x = w_scale_x, scale_y = w_scale_y, moved = false }
              break
            end
          end
        end
        if not titlebar_drag and (gestures_enabled.longPressDragCopy or gestures_enabled.longPressPaste) then
          local focused = hl.get_active_window()
          if focused and lx >= focused.at.x and ly >= focused.at.y
              and lx < focused.at.x + focused.size.x
              and ly < focused.at.y + focused.size.y then
            drag_select = {
              start_x = lx,
              start_y = ly,
              cur_x = lx,
              cur_y = ly,
              last_x = lx,
              last_y = ly,
              scale_x = scale_x,
              scale_y = scale_y,
              dist = 0,
              active = false,
            }
          end
        end
      end,
      update = function(event)
        if titlebar_drag then
          local dx = event.delta.x * titlebar_drag.scale_x
          local dy = event.delta.y * titlebar_drag.scale_y
          if not titlebar_drag.moved and dy < 12 then return end
          if not titlebar_drag.moved then
            hl.dispatch(hl.dsp.window.float({ action = "on", window = titlebar_drag.window }))
            titlebar_drag.moved = true
          end
          hl.dispatch(hl.dsp.window.move({ x = dx, y = dy, relative = true, window = titlebar_drag.window }))
          return
        end
        if not drag_select then return end
        local dx = event.delta.x * drag_select.scale_x
        local dy = event.delta.y * drag_select.scale_y
        drag_select.cur_x = drag_select.cur_x + dx
        drag_select.cur_y = drag_select.cur_y + dy
        drag_select.dist = drag_select.dist + math.abs(dx) + math.abs(dy)
        if not drag_select.active then
          if gestures_enabled.longPressDragCopy and drag_select.dist >= 16 then
            drag_select.active = true
            local sx = math.floor(drag_select.start_x + 0.5)
            local sy = math.floor(drag_select.start_y + 0.5)
            local cx = math.floor(drag_select.cur_x + 0.5)
            local cy = math.floor(drag_select.cur_y + 0.5)
            drag_select.last_x = cx
            drag_select.last_y = cy
            hl.exec_cmd(string.format(
              "hyprctl dispatch movecursor %d %d >/dev/null && %s && hyprctl dispatch movecursor %d %d >/dev/null",
              sx, sy, ydotool_cmd("click 0x40"), cx, cy
            ))
          end
        else
          local cx = math.floor(drag_select.cur_x + 0.5)
          local cy = math.floor(drag_select.cur_y + 0.5)
          if math.abs(cx - drag_select.last_x) + math.abs(cy - drag_select.last_y) >= 4 then
            drag_select.last_x = cx
            drag_select.last_y = cy
            hl.exec_cmd(string.format("hyprctl dispatch movecursor %d %d >/dev/null", cx, cy))
          end
        end
      end,
      finish = function(event)
        if drag_select and drag_select.active then
          local cx = math.floor(drag_select.cur_x + 0.5)
          local cy = math.floor(drag_select.cur_y + 0.5)
          hl.exec_cmd(string.format(
            "hyprctl dispatch movecursor %d %d >/dev/null && %s",
            cx, cy, ydotool_cmd("click 0x80")
          ))
          if not event.cancelled then
            hl.timer(function()
              send_universal_copy()
            end, { timeout = 80, type = "oneshot" })
          end
        elseif not event.cancelled and not titlebar_drag and drag_select and drag_select.dist < 16 and gestures_enabled.longPressPaste then
          hl.exec_cmd("timeout 1.5 " .. os.getenv("HOME") .. "/.local/bin/omarchy-touch-paste-if-empty")
        end
        titlebar_drag = nil
        drag_select = nil
      end,
    },
  })

  -- Two-finger tap anywhere pastes the latest clipboard item (text or image)
  -- into apps and terminals without conflicting with single-tap word selection.
  if gestures_enabled.twoFingerPaste then
    hl.plugin.hyprgrass.bind({
      pattern = { kind = "tap", fingers = 2 },
      action = hl.dsp.exec_cmd("hyprctl dispatch 'o.universal_paste'"),
    })
  end

  -- Three-finger tap brings an off-screen floating window back into the
  -- monitor's usable area after an app shifts for the on-screen keyboard.
  hl.plugin.hyprgrass.bind({
    pattern = { kind = "tap", fingers = 3 },
    action = hl.dsp.exec_cmd((os.getenv("HOME") or "") .. "/.local/bin/restore-window-position"),
  })

  local local_bin = os.getenv("HOME") .. "/.local/bin/"
  local function touch_command(kind, fingers, direction, command)
    hl.plugin.hyprgrass.gesture({
      pattern = { kind = kind, fingers = fingers, direction = direction },
      action = function() hl.exec_cmd(command) end,
    })
  end

  if gestures_enabled.edgeKeyboard or gestures_enabled.edgeDock then
    hl.plugin.hyprgrass.gesture({
      pattern = { kind = "edge", origin = "down", direction = "up" },
      action = {
        start = function(event)
          local monitor = hl.get_active_monitor()
          local position = (event.pos.x - (monitor and monitor.x or 0)) / event.monitor.width
          if gestures_enabled.edgeKeyboard and (position < 0.18 or position > 0.82) then
            hl.exec_cmd(local_bin .. "toggle-onscreen-keyboard")
          elseif gestures_enabled.edgeDock and position >= 0.35 and position <= 0.65 then
            hl.exec_cmd("omarchy-shell omarchy.dock revealFavorites")
          end
        end,
      },
    })
  end

  if gestures_enabled.twoFingerSnap then
    touch_command("swipe", 2, "left", local_bin .. "snap-window-half left")
    touch_command("swipe", 2, "right", local_bin .. "snap-window-half right")
  end
  if gestures_enabled.twoFingerMinimize then
    touch_command("swipe", 2, "up", local_bin .. "touch-window-shelf minimize")
  end

  local function window_at_touch(event)
    local monitor = hl.get_active_monitor()
    if not monitor or not event.monitor.width or not event.monitor.height then return nil end
    local scale_x = (monitor.width / (monitor.scale or 1)) / event.monitor.width
    local scale_y = (monitor.height / (monitor.scale or 1)) / event.monitor.height
    local x = event.pos.x * scale_x + (monitor.x or 0)
    local y = event.pos.y * scale_y + (monitor.y or 0)
    for _, window in ipairs(hl.get_windows()) do
      if monitor.active_workspace and window.workspace and window.workspace.id == monitor.active_workspace.id
        and x >= window.at.x and x < window.at.x + window.size.x
        and y >= window.at.y and y < window.at.y + window.size.y then
        return window.address
      end
    end
    return nil
  end

  local function close_window(address)
    if address and address:match("^0x[%da-fA-F]+$") then
      hl.exec_cmd("hyprctl dispatch 'hl.dsp.window.close({ window = \"address:" .. address .. "\" })'")
    end
  end

  -- Two-finger down restores only from empty desktop space. Touching an app
  -- with this gesture does nothing; three-finger down is the close gesture.
  if gestures_enabled.twoFingerMinimize then
    local two_finger_down_target = nil
    hl.plugin.hyprgrass.gesture({
      pattern = { kind = "swipe", fingers = 2, direction = "down" },
      action = {
        start = function(event) two_finger_down_target = window_at_touch(event) end,
        finish = function(event)
          if event.cancelled then
            two_finger_down_target = nil
          elseif not two_finger_down_target then
            hl.exec_cmd(local_bin .. "touch-window-shelf restore")
          end
          two_finger_down_target = nil
        end,
      },
    })
  end

  if gestures_enabled.threeFingerClose then
    local three_finger_down_target = nil
    hl.plugin.hyprgrass.gesture({
      -- Hold the touched app until the three-finger swipe completes or cancels.
      -- This makes a three-finger down close only its target window.
      pattern = { kind = "swipe", fingers = 3, direction = "down" },
      action = {
        start = function(event) three_finger_down_target = window_at_touch(event) end,
        finish = function(event)
          if not event.cancelled then close_window(three_finger_down_target) end
          three_finger_down_target = nil
        end,
      },
    })
  end
  if gestures_enabled.threeFingerLayout then
    hl.plugin.hyprgrass.gesture({
      pattern = { kind = "swipe", fingers = 3, direction = "up" },
      action = function()
        hl.exec_cmd(local_bin .. "toggle-workspace-layout")
      end,
    })
  end
  if gestures_enabled.threeFingerScroll then
    touch_command("swipe", 3, "left", local_bin .. "touch-scroll-windows left")
    touch_command("swipe", 3, "right", local_bin .. "touch-scroll-windows right")
  end
  if gestures_enabled.fourFingerScreenshot then
    touch_command("swipe", 4, "up", "omarchy capture screenshot fullscreen save copy")
    touch_command("swipe", 4, "down", "omarchy capture screenshot region save copy")
  end
  if gestures_enabled.threeFingerPinch then
    touch_command("pinch", 3, "zoomout", local_bin .. "touch-window-shelf park")
    touch_command("pinch", 3, "zoomin", local_bin .. "touch-window-shelf retrieve")
  end

  local function change_desktop(offset)
    local monitor = hl.get_active_monitor()
    local workspace = monitor and monitor.active_workspace
    if not workspace or workspace.id < 1 or workspace.id + offset < 1 then return end
    hl.dispatch(hl.dsp.focus({ workspace = tostring(workspace.id + offset) }))
  end

  if gestures_enabled.fourFingerDesktop then
    hl.plugin.hyprgrass.gesture({
      pattern = { kind = "swipe", fingers = 4, direction = "left" },
      action = function() change_desktop(1) end,
    })
    hl.plugin.hyprgrass.gesture({
      pattern = { kind = "swipe", fingers = 4, direction = "right" },
      action = function() change_desktop(-1) end,
    })
  end
end

-- Change one of Omarchy's touchpad gestures by unsetting it first, since
-- Hyprland rejects a second gesture on the same fingers and direction. This
-- makes a three-finger swipe move focus instead (helpful on scrolling layout).
-- See https://wiki.hypr.land/Configuring/Advanced-and-Cool/Gestures/
-- hl.gesture({ fingers = 3, direction = "left", action = "unset" })
-- hl.gesture({ fingers = 3, direction = "right", action = "unset" })
-- hl.gesture({ fingers = 3, direction = "left", action = function() hl.dispatch(hl.dsp.focus({ direction = "l" })) end })
-- hl.gesture({ fingers = 3, direction = "right", action = function() hl.dispatch(hl.dsp.focus({ direction = "r" })) end })

-- Keep touch coordinates aligned when the saved Display rotation is reloaded.
hl.on("config.reloaded", function()
  hl.exec_cmd(os.getenv("HOME") .. "/.local/bin/omarchy-auto-rotate --align-touch")
end)
