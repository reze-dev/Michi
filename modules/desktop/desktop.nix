{ inputs, ... }:
{
  flake.nixosModules.desktop =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      qylockLock =
        (inputs.qylock.legacyPackages.${pkgs.stdenv.hostPlatform.system}.mkQuickshell {
          defaultTheme = config.programs.qylock.theme;
          inherit (config.programs.qylock) themeOptions;
        }).overrideAttrs
          (old: {
            postInstall = (old.postInstall or "") + ''
              # Upstream ships broken Arch /usr/lib/qt6/qml symlinks under
              # imports/QtGraphicalEffects; all qylock themes import
              # Qt5Compat.GraphicalEffects directly.
              rm -rf "$out/share/qylock/imports/QtGraphicalEffects"

              # Expose QtMultimedia FFmpeg/GStreamer plugins to Quickshell so
              # video wallpapers render instead of showing a black background.
              wrapProgram "$out/bin/qylock-lock" \
                --prefix QT_PLUGIN_PATH : "${pkgs.qt6.qtmultimedia}/lib/qt-6/plugins" \
                --prefix GST_PLUGIN_SYSTEM_PATH_1_0 : "${
                  lib.makeSearchPathOutput "lib" "lib/gstreamer-1.0" (
                    with pkgs.gst_all_1;
                    [
                      gstreamer
                      gst-plugins-base
                      gst-plugins-good
                      gst-plugins-bad
                      gst-plugins-ugly
                      gst-libav
                    ]
                  )
                }"
            '';
          });
    in
    {
      imports = [
        inputs.qylock.nixosModules.default
      ];

      # ─── Display manager & Lockscreen (qylock) ───────────────────────────────
      # Niri is the only session, so the greeter has nothing to choose between.
      services.displayManager.sddm = {
        enable = true;
        wayland.enable = true;
      };

      # Installs all 44 qylock SDDM themes (`qylock-sddm-themes`) and activates
      # `theme` for both SDDM and `qylock-lock` (switch anytime to e.g. "enfield",
      # or test ad-hoc with `qylock-lock enfield`). Upstream's quickshell wrapper
      # is replaced by `qylockLock` above to drop broken symlinks and wire media plugins.
      programs.qylock = {
        enable = true;
        theme = "winter";
        sddm.enable = true;
        quickshell.enable = false;
      };

      environment.systemPackages = with pkgs; [
        qylockLock
        # kitty and tmux are intentionally absent: kitty is owned by
        # programs.kitty in kitty.nix, and tmux by home.packages in base.nix.
        fuzzel
        wl-clipboard
        brightnessctl
        playerctl
        pulseaudio
        grim
        satty
        # Media player. `playerctl` above is what exposes MPRIS metadata to
        # keybinders and status bars; mpv itself is the player.
        mpv
        # Image viewer (GNOME's Loupe) and document viewer (GNOME Papers).
        loupe
        papers
        # Cursor theme. Deliberately a systemPackage rather than a fonts.packages
        # entry: fonts.packages only feeds fontconfig <dir> entries, but cursor
        # lookup walks XDG_DATA_DIRS/icons. As a systemPackage this lands in
        # sw/share/icons/Bibata-Modern-Ice, where niri and every Xcursor client
        # can actually find it.
        bibata-cursors
        # Wallpaper engine. The client binary is what the island shells out
        # to when a wallpaper is applied; the daemon itself is started as a
        # user service by the island's module, in the `isle` namespace.
        awww
        # Helium is not in nixpkgs yet, so it comes from the tomsch/helium-nix
        # input (see flake.nix) rather than from pkgs.
        inputs.helium.packages.${pkgs.stdenv.hostPlatform.system}.default
      ];
    };
}
