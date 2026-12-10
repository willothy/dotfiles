# A diagnostic boot, picked from openboot's NixOS submenu: it finds which step
# of bringing up the nvidia driver blanks the screen openboot leaves up.
# Plymouth is off so nothing redraws, and the driver's modules load one at a
# time, 6s apart, each step marked in the journal as "blanktest: ...".
{ lib, pkgs, ... }:
let
  mark = msg: "${pkgs.runtimeShell} -c 'echo \"blanktest: ${msg}\" > /dev/kmsg'";
  modprobe = "${pkgs.kmod}/bin/modprobe";
  sleep = "${pkgs.coreutils}/bin/sleep 6";
in
{
  specialisation.blanktest.configuration = {
    boot.plymouth.enable = lib.mkForce false;
    boot.initrd.kernelModules = lib.mkForce [ "btrfs" "dm_mod" ];
    boot.initrd.availableKernelModules = [ "nvidia" "nvidia_modeset" "nvidia_drm" ];
    boot.blacklistedKernelModules = [ "nvidia" "nvidia_modeset" "nvidia_drm" ];

    boot.initrd.systemd.services.blanktest = {
      wantedBy = [ "initrd.target" ];
      before = [ "initrd-switch-root.target" ];
      unitConfig.DefaultDependencies = false;
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        ExecStart = [
          (mark "1 loading nvidia")
          "${modprobe} nvidia"
          (mark "1 nvidia loaded")
          sleep
          (mark "2 loading nvidia_modeset")
          "${modprobe} nvidia_modeset"
          (mark "2 nvidia_modeset loaded")
          sleep
          (mark "3 loading nvidia_drm without fbdev")
          "${modprobe} nvidia_drm modeset=1 fbdev=0"
          (mark "3 nvidia_drm loaded")
          sleep
          (mark "4 done")
        ];
      };
    };
    boot.initrd.systemd.storePaths = [ pkgs.runtimeShell pkgs.kmod pkgs.coreutils ];
  };
}
