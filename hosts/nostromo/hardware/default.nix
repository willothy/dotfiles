{ config, lib, pkgs, ... }:
{
  hardware.cpu.amd.updateMicrocode = true;
  hardware.i2c.enable = true;

  hardware.graphics = {
    enable = true;
    extraPackages = with pkgs; [

    ];
  };

  # Plymouth needs a DRM device in the initrd; simpledrm was tried and doesn't
  # work here. Costs ~95MB of GSP firmware in the initrd and ~1.7s of
  # nvidia-drm init, which is the blank screen before the splash.
  boot.initrd.kernelModules = [
    "nvidia"
    "nvidia_modeset"
    "nvidia_drm"
  ];

  hardware.nvidia = {
    modesetting.enable = true;

    # nvidia-drm's fbdev console evicts simpledrm and modesets to take over the
    # screen, blanking the boot splash. Without it Plymouth stays on the
    # firmware's framebuffer until the greeter.
    moduleParams.nvidia-drm.fbdev = lib.mkForce 0;

    # Steps of nvidia's first modeset to leave out when it takes over the
    # firmware's display with the same timings (nvkms-boot-handoff.patch):
    # 1 assign SOR, 2 timings, 4 tiles, 8 VSC SDP, 16 dither, 32 OR control,
    # 64 attach connector, 128 viewports, 256 DVC/FRL, 512 LUT.
    moduleParams.nvidia-modeset.handoff_skip = 1023;

    powerManagement.enable = false;
    open = true;

    nvidiaSettings = true;

    # gsp_tu10x.bin is Turing firmware; this card uses the ga10x lineage. It is
    # 28MB of the ~111MB initrd, read by the firmware on every boot.
    package =
      let
        stable = config.boot.kernelPackages.nvidiaPackages.stable.overrideAttrs (old: {
          # generic.nix defaults postInstall to null, not "".
          postInstall = (if old.postInstall == null then "" else old.postInstall) + ''
            rm -f "$firmware"/lib/firmware/nvidia/*/gsp_tu10x.bin
          '';
        });
      in
      stable
      // {
        # The first modeset takes over the firmware's display: same head, same
        # bpc, so the boot screen hands off to the greeter without the monitor
        # resyncing. It also logs what it changes in the firmware's state.
        open = stable.open.overrideAttrs (old: {
          patches = (old.patches or [ ]) ++ [ ./nvkms-boot-handoff.patch ];
        });
      };
  };
}
