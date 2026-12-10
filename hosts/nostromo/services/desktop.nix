{ config, lib, pkgs, globalUserInfo, ... }:
let
  # The firmware lights the monitor at 3440x1440@180, its preferred timing.
  # Starting cosmic in that same mode lets nvidia take over the boot display
  # without the monitor resyncing. Read-only, so changes made in Settings
  # last until the next login.
  outputs = pkgs.writeText "cosmic-comp-outputs.ron" ''
    (
        config: {
            [
                (
                    connector: "DP-3",
                    make: "PNP(AOC)",
                    model: "CU34G2XP",
                ),
            ]: [
                (
                    mode: ((3440, 1440), Some(180000)),
                    vrr: r#false,
                    scale: 1.0,
                    transform: Normal,
                    position: (0, 0),
                    enabled: r#true,
                    xwayland_primary: true,
                ),
            ],
        },
    )
  '';
in
{
  services.desktopManager.gnome.enable = false;

  services.desktopManager.cosmic.enable = true;

  # cosmic-comp leaves the boot splash on screen until the greeter (or the
  # session's wallpaper) has drawn, instead of showing an empty desktop first.
  nixpkgs.overlays = [
    (final: prev: {
      cosmic-comp = prev.cosmic-comp.overrideAttrs (old: {
        patches = (old.patches or [ ]) ++ [ ./cosmic-comp-hold-boot-splash.patch ];
      });
    })
  ];
  services.displayManager.cosmic-greeter.enable = true;

  systemd.tmpfiles.rules = [
    "d /var/lib/cosmic-greeter/.local/state/cosmic-comp 0755 cosmic-greeter cosmic-greeter -"
    "L+ /var/lib/cosmic-greeter/.local/state/cosmic-comp/outputs.ron - - - - ${outputs}"
  ];
  home-manager.users.${globalUserInfo.userName}.xdg.stateFile."cosmic-comp/outputs.ron" = {
    source = outputs;
    force = true;
  };

  # greetd is Type=idle, which holds it back until the job queue drains or 5s
  # pass. NetworkManager-wait-online keeps the queue busy, so the greeter
  # appeared 5s after the splash went away.
  systemd.services.greetd.serviceConfig.Type = lib.mkForce "simple";

  # cosmic enables gnome-keyring, which defaults gcr-ssh-agent on. That agent
  # holds no keys but claims SSH_AUTH_SOCK, so 1Password never gets used.
  # gnome-keyring itself stays enabled for cosmic's secret store.
  services.gnome.gcr-ssh-agent.enable = false;

  environment.systemPackages = with pkgs; [
    rex-linux

    cosmic-store
    cosmic-ext-applet-caffeine
    cosmic-ext-applet-external-monitor-brightness
    cosmic-ext-tweaks

    wayland
    egl-wayland
    expat
    fontconfig
    freetype
    freetype.dev
    libxkbcommon
    libGL
    pkg-config

    libx11
    libxcursor
    libxi
    libxrandr

    ddcutil
  ];
}
