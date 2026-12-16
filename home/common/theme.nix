{
  config,
  lib,
  ...
}: let
  inherit (lib) mkOption types;

  schemeType = types.submodule ({config, ...}: {
    options = {
      palette = mkOption {type = types.attrsOf types.str;};
      accent = mkOption {
        description = "UI accent (hex, no #): Quickshell, Spotifast, cava. Separate from the palette so a scheme can pick its accent without changing what base0C/base0D mean to terminals.";
        type = types.str;
        default = config.palette.base0C;
      };
      deltaTheme = mkOption {
        description = "delta (git pager) syntax-theme name for this scheme. delta uses bat's built-in themes, e.g. \"Nord\", \"ansi\"; `delta --list-syntax-themes` lists them.";
        type = types.str;
        default = "ansi";
      };
      nvf = mkOption {
        description = "nvf vim.theme settings for this scheme (merged into programs.nvf.settings.vim.theme); at minimum the theme name.";
        type = types.attrsOf types.anything;
        default = {};
        example = {
          name = "gruvbox";
          style = "dark";
        };
      };
    };
  });

  builtinSchemes = rec {
    nord = {
      deltaTheme = "Nord";
      nvf = {name = "nord";};
      palette = {
        base00 = "2E3440";
        base01 = "3B4252";
        base02 = "434C5E";
        base03 = "4C566A";
        base04 = "D8DEE9";
        base05 = "E5E9F0";
        base06 = "ECEFF4";
        base07 = "8FBCBB";
        base08 = "BF616A";
        base09 = "D08770";
        base0A = "EBCB8B";
        base0B = "A3BE8C";
        base0C = "88C0D0";
        base0D = "81A1C1";
        base0E = "B48EAD";
        base0F = "5E81AC";
      };
    };

    # Nord after Spotifast's own Nord palette: same Polar Night base, but
    # greyer, flatter raised layers, one step dimmer text, and frost blue
    # (nord9) as the UI accent.  Accent colours (base08..0F) are unchanged.
    nord-dark = {
      inherit (nord) deltaTheme nvf;
      accent = nord.palette.base0D;
      palette =
        nord.palette
        // {
          base01 = "333945"; # panels, status lines
          base02 = "3C424E"; # cards, selection
          base03 = "505662"; # borders, comments
          base04 = "A5ABB6"; # secondary text
          base05 = "D8DEE9"; # text
          base06 = "E5E9F0"; # bright text
        };
    };
  };
in {
  options.themes = mkOption {
    description = "All known color schemes, keyed by name. Active one is selected via vars.theme.";
    type = types.attrsOf schemeType;
    default = builtinSchemes;
  };

  options.colorScheme = mkOption {
    description = "Resolved active color scheme (read-only): the `themes` entry selected by vars.theme.";
    # Already type-checked as a themes entry; no need to merge it again.
    type = types.raw;
    readOnly = true;
  };

  # A missing key must fail here, not in an assertion: consumers force
  # colorScheme while the config is evaluated, before assertions are checked.
  config.colorScheme =
    config.themes.${
      config.vars.theme
    }
    or (throw "vars.theme = \"${config.vars.theme}\" is not in themes (known: ${
      lib.concatStringsSep ", " (lib.attrNames config.themes)
    }).");
}
