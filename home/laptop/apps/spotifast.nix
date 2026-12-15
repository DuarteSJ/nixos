# Spotifast: native Spotify client (Rust/egui), replacing the CEF-based
# official client.  Needs Premium and a one-time Client ID paste in-app.
{
  config,
  pkgs,
  ...
}: let
  c = config.colorScheme.palette;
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
        panel = "#${c.base01}";
        surface = "#${c.base01}";
        surface_hover = "#${c.base02}";
        surface_active = "#${c.base02}";
        outline = "#${c.base03}";
        text = "#${c.base05}";
        secondary = "#${c.base04}";
        dim = "#${c.base03}";
        accent = "#${c.base0C}";
        accent_hover = "#${c.base0D}";
        on_accent = "#${c.base00}";
        danger = "#${c.base08}";
        warning = "#${c.base0A}";
        overlay = "#${c.base01}";
        shadow = "#${c.base00}80";
      };
    })} "${config.xdg.configHome}/spotifast/themes/nix.json"
  '';
}
