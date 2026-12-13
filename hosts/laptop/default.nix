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

  programs.hyprland.enable = true;

  services.printing.enable = true;

  # PAM service for the quickshell lock screen (home/laptop/desktop/quickshell,
  # LockScreen.qml checks the password with PamContext { config: "qs-lock" }).
  security.pam.services.qs-lock = {};

  # Secret Service (org.freedesktop.secrets) for apps that store logins,
  # e.g. discord-phoenix. pam_oo7 unlocks the keyring at TTY login.
  services.oo7.enable = true;
  security.pam.services.login.oo7.enable = true;

  # (OpenVPN comes via the NetworkManager plugin in network.nix.)
  environment.systemPackages = [pkgs.android-tools];
  environment.sessionVariables.NIXOS_OZONE_WL = "1";

  # username/homeDirectory come from users.users via the NixOS module.
  home-manager.users.duartesj = {
    imports = [../../home/laptop];
    home.stateVersion = "26.05";
  };
}
