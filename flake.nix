{
  description = "eXpress Messenger Native for NixOS (Full Native)";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs = { self, nixpkgs, flake-utils }:
    flake-utils.lib.eachDefaultSystem (system:
      let
        pkgs = import nixpkgs {
          inherit system;
          config.allowUnfree = true;
        };

        version = "3.60.30";
        debFile = "eXpress_3.60.30_amd64.deb";
        srcUrl = "https://updates.express.ms/desktop/${debFile}";
        srcHash = "sha256-emIy5aCRsKUDjZqg3l9M2jSqeyITp5q9jh/TBtlAjxA=";

        libs = with pkgs; [
          # GLib
          glib

          # NSS (Mozilla Network Security Services)
          nspr
          nss

          # D-Bus
          dbus

          # ATK - Accessibility Toolkit
          at-spi2-core

          # CUPS - printing
          cups

          # Cairo graphics
          cairo

          # GTK3
          gtk3

          # Pango
          pango

          # X11
          libX11
          libXcomposite
          libXdamage
          libXext
          libXfixes
          libXrandr

          # Graphics
          libdrm
          mesa

          # XCB
          libxcb

          # Keyboard
          libxkbcommon

          # System
          systemdLibs  # libudev
          expat

          # Audio
          alsa-lib

          # Password management
          libsecret
        ];

        desktopItem = pkgs.makeDesktopItem {
          name = "eXpress";
          exec = "express %U";
          icon = "express";
          desktopName = "eXpress";
          comment = "eXpress client";
          categories = [ "Network" "InstantMessaging" "Chat" ];
          startupNotify = true;
          terminal = false;
          mimeTypes = [ "x-scheme-handler/expressapp" "x-scheme-handler/exms" ];
          startupWMClass = "eXpress";
        };

      in
      {
        packages.default = pkgs.stdenv.mkDerivation {
          pname = "express-messenger";
          inherit version;

          src = pkgs.fetchurl {
            url = srcUrl;
            hash = srcHash;
          };

          dontWrapQtApps = true;

          nativeBuildInputs = with pkgs; [
            dpkg
            autoPatchelfHook
            makeWrapper
            copyDesktopItems
          ];

          buildInputs = libs;
          desktopItems = [ desktopItem ];

          unpackPhase = ''
            dpkg -x $src .
          '';

          installPhase = ''
            runHook preInstall

            mkdir -p $out/share $out/bin

            # Копируем приложение из /opt/eXpress
            cp -r opt/eXpress $out/share/eXpress

            # Копируем иконки
            if [ -d "usr/share/icons" ]; then
              cp -r usr/share/icons $out/share/
            fi

            # Копируем desktop файл
            if [ -d "usr/share/applications" ]; then
              mkdir -p $out/share/pixmaps
              # Копируем иконку в pixmaps для совместимости
              cp usr/share/icons/hicolor/256x256/apps/express.png $out/share/pixmaps/express.png 2>/dev/null || true
            fi

            # Удаляем bundled библиотеки для использования системных
            echo "Removing conflicting system libraries..."
            rm -f $out/share/eXpress/libEGL.so
            rm -f $out/share/eXpress/libGLESv2.so
            rm -f $out/share/eXpress/libvulkan.so.1

            runHook postInstall
          '';

          autoPatchelfSearchPath = [
            "$out/share/eXpress"
          ];

          postFixup = ''
            # Wrapper для eXpress (Electron приложение)
            wrapProgram $out/share/eXpress/express \
              --set QT_QPA_PLATFORM "wayland;xcb" \
              --prefix LD_LIBRARY_PATH : "$out/share/eXpress" \
              --prefix XDG_DATA_DIRS : "$out/share"

            ln -sf $out/share/eXpress/express $out/bin/express
          '';

          meta = with pkgs.lib; {
            description = "eXpress Messenger (Native NixOS build)";
            homepage = "https://express.ms";
            platforms = [ "x86_64-linux" ];
            maintainers = [ "spiage" ];
            license = licenses.unfree;
          };
        };
      }
    );
}
