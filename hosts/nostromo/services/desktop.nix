{ config, lib, pkgs, ... }: {
  services.desktopManager.gnome.enable = false;

  services.desktopManager.cosmic.enable = true;
  services.displayManager.cosmic-greeter.enable = true;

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
