# Laptop home config: ../common plus desktop, apps, GUI packages.
{...}: {
  imports = [
    ../common

    ./packages.nix
    ./desktop
    ./terminal
    ./nvim
    ./apps
    ./scripts
  ];
}
