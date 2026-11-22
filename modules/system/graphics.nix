{ ... }:
{
  flake.nixosModules.graphics =
    { config, lib, ... }:

    # Hybrid graphics on this machine:
    #   card0 = NVIDIA RTX 1650 Ti (dGPU), PCI 01:00.0, DP-1 (nothing attached)
    #   card1 = AMD Renoir iGPU,          PCI 05:00.0, eDP-1 (the internal panel)
    #
    # niri renders on the dGPU and hands the finished frames to the iGPU, which
    # still scans out eDP-1. wlroots does this with a primary/secondary DRM
    # setup: each GPU gets its own atomic commit (a mixed commit across the two
    # used to hard-freeze this machine), and the cross-GPU handoff is a plain
    # PRIME dma-buf import rather than a shared atomic commit.
    {
      hardware.graphics = {
        enable = true;
        enable32Bit = true;
      };

      # On this nixpkgs `hardware.nvidia.enabled` is read-only and derived from
      # services.xserver.videoDrivers. Xserver itself stays off (Wayland only),
      # but without this entry every `hardware.nvidia.*` option below is ignored
      # and card0 stays on nouveau with no NVIDIA GL/GBM/EGL userspace installed.
      services.xserver.videoDrivers = [ "nvidia" ];

      # Both DRM devices must be up. The iGPU owns the panel; the dGPU is the
      # renderer. Xserver is off so the NVIDIA module does not add these itself.
      boot.kernelModules = [ "nvidia" "nvidia_modeset" "nvidia_drm" ];
      boot.initrd.kernelModules = lib.mkAfter [ "amdgpu" ];

      hardware.nvidia = {
        modesetting.enable = true;
        powerManagement.enable = true;
        powerManagement.finegrained = false;
        # The RTX 1650 Ti is Turing. NVIDIA stopped shipping the proprietary kernel
        # module flavor for Turing-and-newer at driver 590, so open is the only
        # flavor this card can actually use on `latest`.
        open = true;
        nvidiaSettings = true;
        # `latest` is whichever is newer of `production` and `new_feature` — 615.78.08
        # (New Feature Branch) as of this nixpkgs rev, vs 595.104.02 for `stable`.
        # `nvidiaPackages.latest` rather than a pinned branch so `nix flake update`
        # carries it forward instead of leaving it stuck on an old driver.
        package = config.boot.kernelPackages.nvidiaPackages.latest;
        # VA-API decode on the dGPU; pulls in nvidia-vaapi-driver.
        videoAcceleration = true;
      };

      # Session-wide defaults. Niri also writes these into its own generated
      # config (see desktop/niri.nix); these cover everything else launched
      # from the session.
      environment.sessionVariables = {
        # First device = primary (does the rendering), rest = secondary output
        # sinks. card1 stays in the list because it owns the eDP-1 panel.
        WLR_DRM_DEVICES = "/dev/dri/card0:/dev/dri/card1";
        __GLX_VENDOR_LIBRARY_NAME = "nvidia";
        LIBVA_DRIVER_NAME = "nvidia";
      };
    };
}
