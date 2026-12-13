# Discord's native Rust client ("Phoenix"), stable channel, x86_64-linux only.
# Trimmed from unmerged nixpkgs PR #600743 (head 11b9cf5). Once that lands in
# unstable, delete this file and use pkgs.discord-phoenix instead.
{
  lib,
  buildFHSEnv,
  runCommand,
  fetchurl,
  brotli,
  makeDesktopItem,
}: let
  pname = "discord-phoenix";
  version = "2.0.101321";

  src = fetchurl {
    url = "https://stable.dl2.discordapp.net/distro/phoenix/stable/linux/x64/${version}/full.distro";
    hash = "sha256:50cbc79631bd1f426f01b775333c0c2d579aa4e565c227d8bbb5fe38c6128577";
  };

  # The .distro is a brotli-compressed tar; the app lives under files/
  payload = runCommand "${pname}-payload-${version}" {nativeBuildInputs = [brotli];} ''
    mkdir -p $out
    brotli -dc ${src} | tar -xf - --strip-components=1 -C $out files
  '';

  desktopItem = makeDesktopItem {
    name = "com.discord.libdiscord";
    desktopName = "Discord Phoenix";
    genericName = "Instant Messenger";
    exec = "${pname} %u";
    icon = "internet-chat"; # x64 builds ship no icon
    mimeTypes = ["x-scheme-handler/discord"];
    startupWMClass = "com.discord.libdiscord";
    categories = ["Network" "InstantMessaging"];
  };
in
  buildFHSEnv {
    inherit pname version;
    runScript = "${payload}/bin/discord-phoenix";
    profile = ''
      export GIO_EXTRA_MODULES=/usr/lib/gio/modules''${GIO_EXTRA_MODULES:+:$GIO_EXTRA_MODULES}
    '';
    targetPkgs = p:
      with p; [
        # linked
        alsa-lib
        at-spi2-core
        cairo
        cups.lib
        dbus.lib
        expat
        glib
        libgbm
        libx11
        libxcb
        libxcomposite
        libxdamage
        libxext
        libxfixes
        libxkbcommon
        libxrandr
        nspr
        nss
        pango
        systemdLibs
        # dlopen'd by the host, media process and CEF helpers
        curl.out
        fontconfig
        gdk-pixbuf
        gst_all_1.gst-plugins-base
        gst_all_1.gstreamer
        gtk3
        krb5.lib
        libglvnd
        libpulseaudio
        libva
        libxcursor
        pciutils
        pipewire
        speechd-minimal
        vulkan-loader
        wayland
        mesa
        # gio + gstreamer plugins
        glib-networking
        gst_all_1.gst-libav
        gst_all_1.gst-plugins-bad
        gst_all_1.gst-plugins-good
        # tools
        xdg-utils
        zenity
      ];
    extraInstallCommands = ''
      mkdir -p $out/share
      ln -s ${desktopItem}/share/applications $out/share/applications
    '';
    meta = {
      description = "Discord's native desktop client";
      homepage = "https://discord.com/";
      license = lib.licenses.unfree;
      sourceProvenance = [lib.sourceTypes.binaryNativeCode];
      platforms = ["x86_64-linux"];
      mainProgram = pname;
    };
  }
