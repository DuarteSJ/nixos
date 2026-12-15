# Inline Lua bind actions + top-level program.
# Native hl.config / hl.get_config — no /tmp state, no hyprctl eval.
#
# Bind actions are rendered into `settings`, i.e. BEFORE the extraConfig
# prelude in default.nix, so they reach its helpers (notify, shq) as globals
# at call time, not as upvalues.
{
  lib,
  inline,
  baseline,
}: let
  toLua = lib.generators.toLua {multiline = false;};

  # general.gaps_out comes back as CCssGapData (a {top,right,bottom,left}
  # table), not a number — pull a single edge before doing arithmetic.
  gapsOutNum = ''
    (function()
      local g = hl.get_config("general.gaps_out")
      if type(g) == "table" then return g.top or g.left or 0 end
      return g or 0
    end)()'';
in {
  # Animation toggle (Super+/): animations off and back on, nothing else.
  # State lives in the closure upvalue; a config reload starts it again from
  # the baseline (on).
  animToggle = inline ''
    (function()
      local on = ${toLua baseline.animations.enabled}
      return function()
        on = not on
        hl.config({ animations = { enabled = on } })
        notify({ r = "animations", t = 1500, u = "low" }, "Animations", on and "On" or "Off")
      end
    end)()'';

  # Gap +/- : read live value, step, clamp at 0, write back.  The inner gap
  # follows at half the outer one.  (The look starts flush, at 0.)
  inherit
    (let
      mk = delta:
        inline ''
          function()
            local out = math.max(0, ${gapsOutNum} + ${toString delta})
            hl.config({ general = { gaps_out = out, gaps_in = math.floor(out / 2 + 0.5) } })
          end'';
    in {
      incGaps = mk 2;
      decGaps = mk (-2);
    })
    incGaps
    decGaps
    ;

  # Cursor magnifier (native cursor:zoom_factor): step by `offset`, clamp 1..3.
  cursorZoom = let
    minZoom = "1";
    maxZoom = "3";
    mk = offset:
      inline ''
        function()
          local current = (hl.get_config("cursor.zoom_factor") or ${minZoom}) + ${offset}
          current = math.max(${minZoom}, math.min(${maxZoom}, current))
          hl.config({ cursor = { zoom_factor = current } })
        end'';
  in {
    zoomIn = mk "0.5";
    zoomOut = mk "-0.5";
  };

  # Cycle the active workspace's tiled layout: scrolling -> dwindle -> master
  # -> monocle -> (wrap). Per-workspace via workspace_rule.
  cycleLayout = inline ''
    function()
      local layouts     = { "scrolling", "dwindle", "master", "monocle" }
      local workspace   = hl.get_active_workspace()
      local next_layout = "dwindle"
      if not workspace then
        return
      end
      for i = 1, #layouts do
        if layouts[i] == workspace.tiled_layout then
          local next_layout_idx = (i % #layouts) + 1
          next_layout = layouts[next_layout_idx]
          break
        end
      end
      hl.workspace_rule({ workspace = workspace.name, layout = next_layout })
      -- -r reuses one notification slot so rapid toggles update in place.
      notify({ r = "layout", t = 1500 }, "Layout", next_layout)
    end'';

  # Cycle the active window: tiled -> floating -> fullscreen -> tiled.
  # win.fullscreen is the internal eFullscreenMode bitmask (0 none,
  # 1 maximized, 2 fullscreen); unset must name the mode actually active or
  # it no-ops.  A fullscreened float stays floating underneath, so leaving
  # fullscreen also unfloats to land back on tiled.  Each step announces the
  # new mode (one notification slot, so fast presses update it in place).
  cycleWindowMode = inline ''
    function()
      local win = hl.get_active_window()
      if not win then
        return
      end
      if win.fullscreen ~= 0 then
        local mode = win.fullscreen == 1 and "maximized" or "fullscreen"
        hl.dispatch(hl.dsp.window.fullscreen({ mode = mode, action = "unset" }))
        if win.floating then
          hl.dispatch(hl.dsp.window.float({ action = "unset" }))
        end
        notify({ r = "window", t = 1500 }, "Window", "Tiled")
      elseif win.floating then
        hl.dispatch(hl.dsp.window.fullscreen({ action = "set" }))
        notify({ r = "window", t = 1500 }, "Window", "Fullscreen")
      else
        hl.dispatch(hl.dsp.window.float({ action = "set" }))
        notify({ r = "window", t = 1500 }, "Window", "Floating")
      end
    end'';

  # Top-level program, for `extraConfig` (after the shared prelude in
  # default.nix, which defines keep() and notify()).  Runs on every config
  # load, so it comes back after the `hyprctl reload` that nixos-rebuild
  # switch performs (a hyprland.start handler would not).
  topLevel = ''
    -- Event handler — notify when a window marks itself urgent.
    keep(hl.on("window.urgent", function(win)
      -- win.class is app-controlled; notify() shell-quotes it, so it is shown
      -- verbatim and cannot inject shell.
      local who = (win and win.class) or "A window"
      notify({ u = "low" }, "Attention", who .. " needs attention")
    end))

    -- Launch Spotifast when special:music is created empty (replaces the
    -- deprecated on_created_empty workspace rule).
    keep(hl.on("workspace.created", function(ws)
      if ws and ws.name == "special:music" and ws.is_empty then
        hl.exec_cmd("spotifast")
      end
    end))

    -- Workspace peek (Shell.qml): Super down/up as custom events.  From the
    -- raw key event rather than Super_L/Super_R release binds: since the
    -- 0.57 keybind rewrite those miss the release after a Super+key bind
    -- fires, leaving the strip stuck.  Key events arrive for every key,
    -- bound or not.  133/134 are the xkb keycodes of Super_L/Super_R.
    local SUPER = { [133] = true, [134] = true }
    keep(hl.on("input.keyboard.key", function(code, _, state)
      if SUPER[code] then
        hl.dispatch(hl.dsp.event(state == 1 and "peek:down" or "peek:up"))
      end
    end))
  '';
}
