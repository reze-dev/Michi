{ ... }:
{
  # ─── Compositor (System-level half) ──────────────────────────────────────
  # Registers the niri session with the display manager and sets up
  # xdg-desktop-portal (including the gnome/gtk FileChooser and the keyring
  # Secret portal).
  flake.nixosModules.niri = {
    programs.niri = {
      enable = true;
      useNautilus = true;
    };
  };

  # ─── Compositor (User-level half) ────────────────────────────────────────
  # Based on niri's own default config (`enableDefaultConfig`), so the whole
  # layout/input/binds/animation surface comes from upstream and stays current
  # across `nix flake update`.
  flake.homeModules.niri = { pkgs, lib, ... }: {
    wayland.windowManager.niri = {
      enable = true;

      # NixOS `programs.niri` already sets up xdg-desktop-portal system-wide,
      # so don't install a second, user-level portal config on top of it.
      portalPackage = null;

      # Prepend `include "<niri>/resources/default-config.kdl"` to the generated
      # file. Merges, so the settings below are layered on top of upstream's.
      enableDefaultConfig = true;

      settings = {
        # ─── GPU wiring ──────────────────────────────────────────────────────
        # Render on the NVIDIA dGPU (card0), display through the AMD iGPU
        # (card1). WLR_DRM_DEVICES is ordered: the FIRST device is wlroots'
        # primary GPU and does all the rendering; the remaining devices are
        # secondary output sinks. card1 has to stay in the list or the eDP-1
        # panel (wired to the iGPU) disappears — the dGPU only has a DP port.
        #
        # Each GPU gets its own atomic commit, so this avoids the mixed
        # card0/card1 commit that used to hard-freeze the machine; the frame
        # handoff is a PRIME dma-buf import. Hardware cursor planes are still
        # unreliable across the pair, so keep the cursor in the framebuffer.
        environment = {
          WLR_DRM_DEVICES = "/dev/dri/card0:/dev/dri/card1";
          __GLX_VENDOR_LIBRARY_NAME = "nvidia";
          LIBVA_DRIVER_NAME = "nvidia";
        };

        debug.disable-cursor-plane = { };

        # Pointer. The theme name has to match the fontconfig rule in gtk.nix and
        # the package in desktop.nix.
        cursor = {
          xcursor-theme = "Bibata-Modern-Ice";
          xcursor-size = 24;
        };

        # ─── Chrome ───────────────────────────────────────────────────────────
        layout.focus-ring = {
          width = 2;
          active-color = "#f9e2af";
          inactive-color = "#7c6f64";
        };

        # ─── Blur ────────────────────────────────────────────────────────────
        blur = {
          passes = 3;
          offset = 4;
          noise = 0.015;
          saturation = 1.7;
        };

        # ─── Transparency & Rules ─────────────────────────────────────────────
        _children = [
          {
            window-rule = {
              geometry-corner-radius = 10;
              clip-to-geometry = true;
            };
          }

          {
            window-rule = {
              match._props.is-focused = true;
              opacity = 0.8;
              background-effect.blur = true;
              draw-border-with-background = false;
            };
          }
          {
            window-rule = {
              match._props.is-focused = false;
              opacity = 0.9;
              background-effect.blur = false;
              draw-border-with-background = false;
            };
          }

          # ─── Panel ──────────────────────────────────────────────────────────
          {
            output = {
              _args = [ "eDP-1" ];
              mode = "1920x1080@144";
              scale = 1.2;
            };
          }

          # ─── Autostart ──────────────────────────────────────────────────────
          {
            spawn-at-startup = [
              "gnome-keyring-daemon"
              "--start"
              "--components=secrets,pkcs11"
            ];
          }
          {
            spawn-at-startup = [
              "bash"
              "-c"
              "wl-paste --type text --watch cliphist store"
            ];
          }
          {
            spawn-at-startup = [
              "bash"
              "-c"
              "wl-paste --type image --watch cliphist store"
            ];
          }
          {
            spawn-at-startup = [
              "systemctl"
              "--user"
              "enable"
              "--now"
              "easyeffects"
            ];
          }
          {
            spawn-at-startup = [
              "awww-daemon"
            ];
          }
          # ─── Keybind overrides ──────────────────────────────────────────────
          {
            binds = {
              # Terminal (your kitty — kept)
              "Mod+T" = {
                spawn = [ (lib.getExe pkgs.kitty) ];
              };

              # File manager (kept — direct access)
              "Mod+E" = {
                spawn = [ (lib.getExe pkgs.nautilus) ];
              };

              # Lockscreen (replaces default-config.kdl's swaylock on Super+Alt+L).
              "Super+Alt+L" = {
                _props.hotkey-overlay-title = "Lock the Screen: qylock";
                spawn = [ "qylock-lock" ];
              };
            };
          }
        ];
      };
    };
  };
}
