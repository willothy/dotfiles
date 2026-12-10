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
        # The first modeset keeps the display on the head the firmware lit, so
        # the boot screen hands off to the greeter without the DP link being
        # retrained. The log patch records the firmware's state next to it.
        open = stable.open.overrideAttrs (old: {
          patches = (old.patches or [ ]) ++ [
            ./nvkms-handoff-log.patch
            ./nvkms-keep-firmware-head.patch
          ];
        });
      };
  };
}
