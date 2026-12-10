{ config, lib, pkgs, inputs, ... }:
{
  imports = [
    ./refind-theme.nix
  ];

  boot.loader.systemd-boot.enable = lib.mkForce false;

  boot.lanzaboote = {
    enable = true;
    # openboot replaced rEFInd; set this back to "refind" to return to it (and
    # disable boot.loader.openboot). The refind block below is unused until then.
    # bootloader = "refind";
    pkiBundle = "/var/lib/sbctl";
    # Each generation is ~130MB on the 1.1G ESP.
    configurationLimit = 5;

    refind = {
      package = pkgs.refind;

      extraConfig = ''
        # Pin the GOP mode to the panel's native resolution. The kernel
        # inherits this framebuffer, so simpledrm comes up correctly
        # proportioned instead of at whatever fallback the firmware picked.
        resolution 3440 1440

        hideui singleuser,hints,arrows,badges,safemode,hwtest

        use_graphics_for osx,linux,elilo,grub,windows

        icons_dir themes/refind/assets/mocha/icons

        banner themes/refind/assets/mocha/background.png

        banner_scale fillscreen

        selection_big   themes/refind/assets/mocha/selection_big.png
        selection_small themes/refind/assets/mocha/selection_small.png

        scanfor internal,external,manual
        dont_scan_dirs EFI/linux, EFI/nixos, EFI/ubuntu, EFI/systemd, EFI/BOOT
      '';

      extraFiles = inputs.lanzaboote.lib.fetchRefindTheme {
        inherit lib pkgs;

        owner = "catppuccin";
        repo = "refind";
        rev = "main";
        sha256 = "sha256-34+MkvWEp3xq6Di1uWKR4ieaG4t2rufnRRN1/V0WRfw=";
      };
    };
  };

  # openboot goes first in BootOrder. lanzaboote still installs systemd-boot,
  # which stays next in BootOrder and as the removable fallback, as a backup;
  # openboot hides it from its menu.
  boot.loader.openboot = {
    enable = true;
    settings = {
      log = true;
      display.resolution = "3440x1440";
    };
    # Plymouth carries on from openboot's loading screen, so the boot is one
    # screen with one progress bar, from the menu to the greeter.
    plymouth.enable = true;
  };

  boot.loader.efi.canTouchEfiVariables = true;

  boot.loader.systemd-boot = {
    consoleMode = "max";
    windows = {
      win11 = {
        sortKey = "0"; # alway first
        title = "Windows 11";
        efiDeviceHandle = "HD3b";
      };
    };
  };

  boot.loader.grub = {
    enable = false;
  };

  boot.loader.refind-custom = {
    enable = false;
    themes = {
      catppuccin = pkgs.fetchFromGitHub {
        owner = "catppuccin";
        repo = "refind";
        rev = "main";
        sha256 = "sha256-34+MkvWEp3xq6Di1uWKR4ieaG4t2rufnRRN1/V0WRfw=";
      };
    };
    overrideEntry = {
      catppuccin = "custom.conf";
    };
    theme = "catppuccin";
    extraConfig = ''
      resolution 0

      hideui singleuser,hints,arrows,badges,safemode,hwtest

      use_graphics_for osx,linux,elilo,grub,windows

      icons_dir themes/catppuccin/assets/mocha/icons

      banner themes/catppuccin/assets/mocha/background.png

      banner_scale fillscreen

      selection_big   themes/catppuccin/assets/mocha/selection_big.png
      selection_small themes/catppuccin/assets/mocha/selection_small.png

      dont_scan_dirs EFI/nixos, EFI/ubuntu, EFI/systemd, EFI/BOOT
    '';
  };
}
