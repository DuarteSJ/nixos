# The full `bind` list: static binds + computed bind tables.
{
  lib,
  helpers,
  scripts,
  luaActions,
  vars,
  qsIpc,
}: let
  inherit (helpers) inline modKey modShiftKey bareKey exec focusDir swapDir focusWs moveToWs moveToSpecial toggleSpecial resizeBy kb kbo;
  inherit (scripts) toggleMic;
  # Media keys: Spotify while it runs, else whatever player there is.  Bare
  # `playerctl` takes the first player, often a browser tab (WhatsApp Web).
  media = "playerctl --player=spotify,%any";
  peekOpts = {
    non_consuming = true;
    transparent = true;
    ignore_mods = true;
    locked = true;
  };
  inherit (luaActions) animToggle incGaps decGaps cursorZoom cycleLayout cycleWindowMode monitorStatus;

  # 1..10 → keys 1..9,0; SUPER+N focus, SUPER+SHIFT+N move
  numWsBinds = lib.flatten (lib.genList (i: let
      n = i + 1;
      k =
        if n == 10
        then "0"
        else toString n;
    in [
      (kb (modKey k) (focusWs n))
      (kb (modShiftKey k) (moveToWs n))
    ])
    10);

  # a/s/d/f/g → workspaces 1..5
  letterWsBinds = lib.flatten (lib.imap1 (i: l: [
    (kb (modKey l) (focusWs i))
    (kb (modShiftKey l) (moveToWs i))
  ]) ["a" "s" "d" "f" "g"]);

  # special workspaces: SUPER+key toggles, SUPER+SHIFT+key moves window there.
  specialWs = [
    {
      key = "comma";
      name = "music";
    }
    {
      key = "m";
      name = "scratch";
    }
  ];
  specialBinds =
    lib.concatMap (s: [
      (kb (modKey s.key) (toggleSpecial s.name))
      (kb (modShiftKey s.key) (moveToSpecial s.name))
    ])
    specialWs;

  # media / volume / brightness keys.  All work under the lock screen; the
  # stepping ones also repeat while held.
  locked = {locked = true;};
  held = locked // {repeating = true;};
  mediaBinds = map ({
    key,
    cmd,
    opts ? locked,
  }:
    kbo (bareKey key) (exec cmd) opts) [
    {
      key = "XF86AudioRaiseVolume";
      cmd = "wpctl set-volume -l 1.0 @DEFAULT_SINK@ 1%+";
      opts = held;
    }
    {
      key = "XF86AudioLowerVolume";
      cmd = "wpctl set-volume @DEFAULT_SINK@ 1%-";
      opts = held;
    }
    {
      key = "XF86AudioMicMute";
      cmd = lib.getExe toggleMic;
    }
    {
      key = "XF86AudioMute";
      cmd = "wpctl set-mute @DEFAULT_SINK@ toggle";
    }
    {
      key = "XF86MonBrightnessUp";
      cmd = "brightnessctl -q s 4%+ && ${qsIpc} osd brightness";
      opts = held;
    }
    {
      key = "XF86MonBrightnessDown";
      cmd = "brightnessctl -q s 4%- && ${qsIpc} osd brightness";
      opts = held;
    }
    {
      key = "XF86AudioNext";
      cmd = "${media} next";
    }
    {
      key = "XF86AudioPause";
      cmd = "${media} play-pause";
    }
    {
      key = "XF86AudioPlay";
      cmd = "${media} play-pause";
    }
    {
      key = "XF86AudioPrev";
      cmd = "${media} previous";
    }
  ];
in
  [
    # Apps & window ops
    (kb (modKey "Q") (exec vars.terminal))
    (kb (modKey "C") (inline "hl.dsp.window.close()"))
    (kb (modKey "P") (inline "hl.dsp.window.pin()"))
    (kb (modKey "V") cycleWindowMode) # tiled -> float -> fullscreen
    (kb (modKey "E") (exec "${qsIpc} launcher toggle"))
    (kb (modKey "R") (inline "hl.dsp.window.pseudo()"))
    (kb (modKey "T") (inline ''hl.dsp.layout("togglesplit")''))
    (kb (modKey "Tab") cycleLayout) # cycle workspace tiled layout

    # Focus h/j/k/l
    (kb (modKey "H") (focusDir "left"))
    (kb (modKey "L") (focusDir "right"))
    (kb (modKey "K") (focusDir "up"))
    (kb (modKey "J") (focusDir "down"))
  ]
  ++ numWsBinds
  ++ letterWsBinds
  ++ specialBinds
  ++ mediaBinds
  ++ [
    # Misc execs
    (kb (modKey "N") (exec (lib.getExe toggleMic)))
    (kb (modShiftKey "P") (exec "${qsIpc} session toggle"))
    (kb (modKey "W") (exec "${qsIpc} dashboard toggle")) # dashboard: clock, workspaces, status panels
    (kb (modShiftKey "N") (exec "${qsIpc} wallpaper toggle")) # static / animated wallpaper
    (kb (modKey "X") (exec "hyprshot -z -m region"))
    (kb (modShiftKey "X") (exec "screenrec"))
    (kb (modShiftKey "O") monitorStatus) # which monitor profile is active

    # Cursor magnifier: SUPER+scroll (step 0.5, clamp 1..3)
    (kb (modKey "mouse_down") cursorZoom.zoomIn)
    (kb (modKey "mouse_up") cursorZoom.zoomOut)
    (kb (modKey "slash") animToggle) # animations off / on
  ]
  # Workspace peek: Super down/up as Hyprland custom events (Shell.qml
  # shows the strip after a short hold).  A lost release leaves the strip
  # stuck on screen, hence most of the flags:
  #   non_consuming  apps still see Super
  #   transparent    a Super+key bind firing (Super+2) would otherwise
  #                  "shadow" every bind on a key still held, Super_L
  #                  included, and its release would never fire
  #   ignore_mods    the release fires even with Shift still held
  #   locked         ...and under the lock screen
  ++ lib.concatMap (key: [
    (kbo (bareKey key) (inline ''hl.dsp.event("peek:down")'') peekOpts)
    (kbo (bareKey key) (inline ''hl.dsp.event("peek:up")'') (peekOpts // {release = true;}))
  ]) ["Super_L" "Super_R"]
  ++ [
    # Swap windows
    (kb (modShiftKey "h") (swapDir "left"))
    (kb (modShiftKey "j") (swapDir "down"))
    (kb (modShiftKey "k") (swapDir "up"))
    (kb (modShiftKey "l") (swapDir "right"))

    # Resize
    (kb (modKey "Left") (resizeBy (-65) 0))
    (kb (modKey "Down") (resizeBy 0 65))
    (kb (modKey "Up") (resizeBy 0 (-65)))
    (kb (modKey "Right") (resizeBy 65 0))

    # Gaps
    (kbo (modKey "minus") incGaps held)
    (kbo (modKey "equal") decGaps held)

    # Mouse (bindm)
    (kbo (modKey "mouse:272") (inline "hl.dsp.window.drag()") {mouse = true;})
    (kbo (modKey "mouse:273") (inline "hl.dsp.window.resize()") {mouse = true;})
  ]
