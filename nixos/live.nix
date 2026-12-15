# Generation 2 preview. Boot from ARM64 UEFI optical media; never switch to this profile.
{ lib, modulesPath, pkgs, ... }:
let
  # The live session has no password. Do not offer a lock that cannot be unlocked.
  desktop = pkgs.runCommand "artemis-live-desktop" {} ''
    mkdir -p $out/quickshell
    cp -r ${../shell} $out/quickshell/artemis
    cp -r ${../home}/{hypr,foot,kitty} $out/
    chmod -R u+w $out
    substituteInPlace $out/quickshell/artemis/Start.qml \
      --replace-fail '["lock", "LOCK"], ["signout", "SIGN OUT"], ' ""
    # Use the display's preferred mode, not the lab's Retina scaling policy.
    substituteInPlace $out/hypr/hyprland.lua \
      --replace-fail 'output   = "Virtual-1"' 'output   = ""' \
      --replace-fail 'mode     = window_mode()' 'mode     = "preferred"' \
      --replace-fail 'scale    = 1.6' 'scale    = 1' \
      --replace-fail '    hl.exec_cmd("sh " .. os.getenv("HOME") .. "/.config/hypr/follow-window.sh")' '-- Live display'
  '';
  session = pkgs.writeShellScript "artemis-live" ''
    set -eu
    mkdir -p "$HOME/.config"
    for component in hypr foot kitty quickshell; do
      if [ ! -e "$HOME/.config/$component" ]; then
        cp -r ${desktop}/"$component" "$HOME/.config/"
        chmod -R u+w "$HOME/.config/$component"
      fi
    done
    # Support virtio-gpu with Mesa software rendering as well as accelerated guests.
    export HYPRLAND_NO_RT=1
    exec /run/current-system/sw/bin/Hyprland
  '';
in {
  imports = [ (modulesPath + "/installer/cd-dvd/iso-image.nix") ./desktop.nix ];
  assertions = [{
    assertion = pkgs.stdenv.hostPlatform.system == "aarch64-linux";
    message = "Build the live preview on aarch64-linux.";
  }];
  image.baseName = lib.mkForce "artemis-os-g2-live-aarch64";
  isoImage = {
    makeEfiBootable = true;
    makeBiosBootable = false;
    volumeID = "ARTEMIS_G2";
    prependToMenuLabel = "Artemis OS - Generation 2 Live / ";
    squashfsCompression = "zstd -Xcompression-level 6";
    contents = [
      { source = ../LICENSE; target = "/ARTEMIS-LICENSE.txt"; }
      { source = ./live-notices.txt; target = "/ARTEMIS.txt"; }
    ];
  };
  boot.loader.timeout = lib.mkForce 4;
  boot.initrd.availableKernelModules = [
    "virtio_pci" "virtio_blk" "virtio_scsi" "sr_mod" "ahci" "usb_storage"
    "xhci_pci" "usbhid" "virtio_gpu" "virtio_input" "nvme"
  ];
  boot.kernelParams = [ "console=ttyAMA0,115200" "console=tty0" ];
  networking.hostName = "artemis-live";
  networking.networkmanager.enable = true;
  services.openssh.enable = false;
  users.users.live = {
    isNormalUser = true;
    description = "Artemis Live";
    extraGroups = [ "networkmanager" ];
  };
  services.greetd.settings.initial_session = { user = "live"; command = "${session}"; };
  environment.etc."artemis/NOTICE".source = ./live-notices.txt;
  environment.systemPackages = with pkgs; [ git vim curl wget htop ];
  system.stateVersion = "26.11";
}
