{
  config,
  pkgs,
  ...
}: {
  _module.args.shellShared = {
    aliases = {
      # No #name: nixos-rebuild picks the configuration named like the hostname.
      rb = "sudo -v && nixos-rebuild switch --flake /etc/nixos --sudo";
      l = "eza --color=always --group-directories-first --icons";
      ll = "l -l";
      la = "l -a";
      lla = "l -la";
      lt = "eza --color=always --tree --group-directories-first --icons";
      ls = "ls --color=auto";
      grep = "grep --color=auto";
      nv = config.vars.editor;
      # (obsidian shortcuts odl/onew/osearch: home/laptop/nvim/extra/notes.nix)
      # fastfetch
      cleanfetch = "fastfetch --config examples/8.jsonc";
      fetchall = "fastfetch --config examples/25.jsonc";
      memfetch = "fastfetch --config examples/9.jsonc";
    };

    history = {
      size = 1000;
      ignore = ["ls" "cd" "exit"];
    };

    functions = ''
      # Tree with depth
      ltl() {
        if [[ -z "$1" ]]; then
          echo -e "\033[1;33mUsage:\033[0m ltl <depth_level> [path...]"
          return 1
        fi
        local depth="$1"
        shift
        eza --color=always --tree --level="$depth" "$@"
      }

      # Copy file content to clipboard
      copyfile() {
        if [[ -z "$1" ]]; then
          echo -e "\033[1;33mUsage:\033[0m copyfile <filename>"
          return 1
        fi
        if [[ ! -f "$1" ]]; then
          echo -e "\033[1;31m✗ Error:\033[0m File '$1' not found."
          return 1
        fi
        # Images go in as PNG: WhatsApp/Discord/Claude Code ignore image/jpeg.
        local ok
        case "$1" in
          *.png|*.PNG) wl-copy --type image/png < "$1" ;;
          *.jpg|*.JPG|*.jpeg|*.JPEG|*.webp|*.WEBP|*.gif|*.GIF|*.bmp|*.BMP)
            ${pkgs.imagemagick}/bin/magick "$1" png:- | wl-copy --type image/png ;;
          *) wl-copy < "$1" ;;
        esac
        ok=$?
        if [[ $ok -eq 0 ]]; then
          echo -e "\033[1;32m✓ Success:\033[0m $1's content copied."
        else
          echo -e "\033[1;31m✗ Error:\033[0m Failed to copy."
          return 1
        fi
      }

      # Copy current working directory to clipboard
      cpwd() {
        local current_path=$(pwd)
        if printf '%s' "$current_path" | wl-copy; then
          echo -e "\033[1;32m✓ Success:\033[0m '$current_path' copied."
        else
          echo -e "\033[1;31m✗ Error:\033[0m Failed to copy."
          return 1
        fi
      }

      # nixfix [--fix] [path]: alejandra, then statix check (or fix).
      nixfix() {
        local lint=check
        [[ $1 == --fix ]] && { lint=fix; shift; }
        local target="''${1:-.}"
        alejandra -q "$target" && statix "$lint" "$target"
      }

      # Make a file that is "owned by nix" writable
      unnix() {
        if [[ -z "$1" ]]; then
          echo -e "\033[1;33mUsage:\033[0m unnix <filename>"
          return 1
        fi
        if [[ ! -L "$1" ]]; then
          echo -e "\033[1;31m✗ Error:\033[0m '$1' is not a symlink."
          return 1
        fi
        local target tmp
        target=$(readlink -f "$1")
        # Copy into a sibling temp file first; only swap in the real copy once
        # cp has succeeded, so a failed copy leaves the original symlink intact.
        tmp="$1.unnix.$$"
        # Plain cp keeps the source mode (minus umask), so executables stay
        # executable; then add the owner write bit the store strips.
        if cp -- "$target" "$tmp" && chmod u+w -- "$tmp"; then
          rm "$1"
          mv "$tmp" "$1"
          echo -e "\033[1;32m✓ Success:\033[0m '$1' is now a regular writable file."
        else
          rm -f "$tmp"
          echo -e "\033[1;31m✗ Error:\033[0m Failed to copy '$target'."
          return 1
        fi
      }
    '';
  };
}
