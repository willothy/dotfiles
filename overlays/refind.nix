final: prev: {
  # nixpkgs dropped refind, so this provides it from rEFInd's official binary
  # release, built by the project rather than by nixpkgs.
  #
  # nixpkgs built refind against gnu-efi 4, and that binary loads correctly
  # on nostromo - LoadImage succeeds - then hangs before its first console
  # write, before it even reads refind.conf. nixpkgs' older gnu-efi 3 build of
  # the same version works, and so does this one. All three were compared by
  # chainloading them from the working bootloader, which is also why this is a
  # binary release rather than a source build: it is the artifact that was
  # actually verified to boot on that machine.
  refind =
    let
      version = "0.14.2";
      zip = final.fetchurl {
        url = "https://downloads.sourceforge.net/project/refind/${version}/refind-bin-${version}.zip";
        hash = "sha256-QQx4KMT+wvIXm9lWBzUiQVgx0nwAQWOBuPcRU8GQoxE=";
      };
    in
    final.runCommand "refind-bin-${version}" { nativeBuildInputs = [ final.unzip ]; } ''
      unzip -j ${zip} 'refind-bin-${version}/refind/refind_x64.efi' -d .
      install -Dm444 refind_x64.efi $out/share/refind/refind_x64.efi
    '';

  # Create a reusable refind installer builder
  refindInstaller =
    { nixPath
    , efiBootMgrPath ? final.efibootmgr
    , refindPath ? final.refind
    , efiMountPoint
    , fileSystems
    , luksDevices
    , canTouchEfiVariables
    , efiRemovable
    , maxGenerations
    , hostArchitecture
    , timeout
    , extraConfig
    , additionalFiles
    ,
    }:
    let
      installConfig = final.writeText "refind-install.json" (
        builtins.toJSON {
          inherit
            nixPath
            efiBootMgrPath
            refindPath
            efiMountPoint
            fileSystems
            luksDevices
            canTouchEfiVariables
            efiRemovable
            maxGenerations
            hostArchitecture
            timeout
            extraConfig
            additionalFiles
            ;
        }
      );
    in
    final.replaceVarsWith {
      src = ../modules/nixos/refind/refind-install.py;
      isExecutable = true;
      replacements = {
        python3 = final.python3.withPackages (python-packages: [ python-packages.psutil ]);
        configPath = installConfig;
      };
    };
}
