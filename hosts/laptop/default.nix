{pkgs, ...}: {
  imports = [
    ./hardware-configuration.nix
    ./boot.nix
    ./hardware.nix
    ./network.nix
    ./hibernate.nix
    ../../system/nix.nix
    ../../system/users.nix
    ../../system/locale.nix
  ];

  networking.hostName = "laptop";
  system.stateVersion = "26.05";

  programs = {
    hyprland.enable = true;
    steam.enable = true;
    # Only active while a `gamemoderun`-wrapped process runs (set per game in
    # Steam launch options).
    gamemode.enable = true;
  };

  # Group created by gamemode above.
  users.users.duartesj.extraGroups = ["gamemode"];

  services.printing.enable = true;

  # PAM service for the quickshell lock screen (home/laptop/desktop/quickshell,
  # LockScreen.qml checks the password with PamContext { config: "qs-lock" }).
  security.pam.services.qs-lock = {};

  # (OpenVPN comes via the NetworkManager plugin in network.nix.)
  environment.systemPackages = [pkgs.android-tools];
  environment.sessionVariables.NIXOS_OZONE_WL = "1";

  # username/homeDirectory come from users.users via the NixOS module.
  home-manager.users.duartesj = {
    imports = [../../home/laptop];
    home.stateVersion = "26.05";
  };
}
