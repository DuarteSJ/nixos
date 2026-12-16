# Spotifast: native Spotify client (Rust/egui), replacing the CEF-based
# official client.  Needs Premium and a one-time Client ID paste in-app.
{
  config,
  lib,
  pkgs,
  ...
}: let
  c = config.colorScheme.palette;
  inherit (config.colorScheme) accent;

  # Spotifast's built-in palettes (its Nord, its Omarchy template) are
  # background/text mixes; doing the same here keeps every layer in step
  # with the scheme instead of snapping to the nearest base16 slot.
  # mix "2E3440" "D8DEE9" 0.5 == "838995".
  mix = a: b: t: let
    ch = h: i: lib.fromHexString (builtins.substring (i * 2) 2 h);
    hex = n: lib.fixedWidthString 2 "0" (lib.toLower (lib.toHexString n));
    one = i: hex (builtins.floor (ch a i + (ch b i - ch a i) * t + 0.5));
  in
    lib.concatMapStrings one [0 1 2];
  fg = t: "#${mix c.base00 c.base05 t}";
in {
  home.packages = [pkgs.spotifast];

  # Palette from the system scheme.  Spotifast only reads the themes folder
  # (settings.json it rewrites, so it stays unmanaged); pick "nix" once under
  # Settings → Appearance → Theme.  Must be a regular file, not a symlink, or
  # Spotifast skips it, hence the activation copy instead of xdg.configFile.
  home.activation.spotifastTheme = config.lib.dag.entryAfter ["writeBoundary"] ''
    run mkdir -p "${config.xdg.configHome}/spotifast/themes"
    run install -m644 ${pkgs.writeText "spotifast-nix.json" (builtins.toJSON {
      base = "dark";
      colors = {
        window = "#${c.base00}";
        panel = fg 0.03;
        surface = fg 0.08;
        surface_hover = fg 0.12;
        surface_active = fg 0.18;
        outline = fg 0.2;
        text = "#${c.base05}";
        secondary = fg 0.7;
        dim = fg 0.5;
        accent = "#${accent}";
        accent_hover = "#${mix accent c.base05 0.15}";
        on_accent = "#${c.base00}";
        danger = "#${c.base08}";
        warning = "#${c.base0A}";
      };
    })} "${config.xdg.configHome}/spotifast/themes/nix.json"
  '';
}
