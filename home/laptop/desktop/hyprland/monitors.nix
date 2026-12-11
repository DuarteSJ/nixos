# Monitors.  The laptop panel is off while an external display is connected.
#
# Exports `rules` (static geometry for settings.monitor) and `topLevel` (Lua
# for extraConfig: applies the above at load and on every hotplug).
{
  lib,
  args,
}: let
  toLua = lib.generators.toLua {multiline = false;};

  panel = {
    output = "eDP-1";
    mode = "1920x1200@59.95";
    position = "0x0";
    scale = 1;
  };
in {
  rules = map args [
    panel
    {
      output = "desc:HP Inc. HP 25x CNK9050RDP";
      mode = "1920x1080@119.98";
      position = "1920x0";
      scale = 1;
    }
    # Anything else lights up on its own.
    {
      output = "";
      mode = "preferred";
      position = "auto";
      scale = 1;
    }
  ];

  # Needs the prelude's keep() (default.nix).  Workspaces need no handling:
  # Hyprland moves a disabled or unplugged output's workspaces to whatever
  # output is left.
  topLevel = ''
    -- ====================================================================
    -- Monitors
    -- ====================================================================
    local PANEL    = ${toLua panel.output}
    local PANEL_ON = ${toLua (panel // {disabled = false;})}

    -- Panel off while an external is up, on otherwise.  FALLBACK is the
    -- headless output Hyprland creates while nothing else is.
    local function applyMonitors()
      local external, panelOn = false, false
      for _, m in ipairs(hl.get_monitors()) do
        if m.name == PANEL then panelOn = true
        elseif m.name ~= "FALLBACK" then external = true end
      end
      if external and panelOn then
        hl.monitor({ output = PANEL, disabled = true })
      elseif not external and not panelOn then
        -- `disabled = false` is required: a rule without it is merged onto
        -- the earlier `disabled = true`, which then survives.
        hl.monitor(PANEL_ON)
      end
    end

    -- Deferred a moment, so get_monitors() already reflects the change.
    -- Panel events are our own doing; FALLBACK comes and goes with the
    -- real outputs.
    local function onHotplug(m)
      if m and (m.name == PANEL or m.name == "FALLBACK") then return end
      keep(hl.timer(applyMonitors, { timeout = 200, type = "oneshot" }))
    end
    keep(hl.on("monitor.added", onHotplug))
    keep(hl.on("monitor.removed", onHotplug))

    -- Outputs are not up yet while the config is first parsed.
    keep(hl.timer(applyMonitors, { timeout = 500, type = "oneshot" }))
  '';
}
