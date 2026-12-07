# Graphical session: Hyprland (compositor, monitors), the quickshell desktop
# shell (wallpaper, dashboard, launcher, notifications, lock screen), the
# hypr* helper daemons, and the cursor theme.
{...}: {
  imports = [
    ./hyprland
    ./quickshell
    ./cursor.nix
    ./hypridle.nix
    ./hyprshot.nix
    ./hyprsunset.nix
  ];
}
