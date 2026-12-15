# Knobs read by more than one module.  Anything with a single consumer lives
# at that consumer instead (gaps in hyprland, cursor in cursor.nix, paths
# next to what uses them).
{lib, ...}: {
  options.vars = {
    rounding = lib.mkOption {
      description = ''
        Surface corner radius: notifications, the launcher.  (Hyprland
        windows are square: see `baseline` in
        home/laptop/desktop/hyprland/default.nix.)

        Anything nested INSIDE a surface (the launcher's inner boxes, the
        dashboard's tiles, the Spotifast panel) is a local aesthetic choice and
        is hardcoded at its single use site instead.
      '';
      type = lib.types.int;
      default = 2;
    };

    font = lib.mkOption {
      description = "Font configuration";
      type = lib.types.submodule {
        options = {
          name = lib.mkOption {
            type = lib.types.str;
            default = "JetBrainsMono Nerd Font";
          };
          size = lib.mkOption {
            type = lib.types.float;
            default = 12.5;
          };
        };
      };
    };

    terminal = lib.mkOption {
      description = "Default terminal command";
      type = lib.types.str;
      default = "alacritty";
    };

    editor = lib.mkOption {
      description = "Default editor command";
      type = lib.types.str;
      default = "nvim";
    };

    theme = lib.mkOption {
      description = "Active color scheme: a key of `themes` (see theme.nix).";
      type = lib.types.str;
      default = "nord";
    };
  };
}
