# Generation 3 live image. Boot from ARM64 UEFI optical media; never switch to this profile.
#
# The desktop is the system's own, from /etc/xdg, as on an installed machine. Three things differ: the
# scale follows the display, nothing locks (there is no password to open it again), and the home is
# gone at shutdown.
{ config, lib, modulesPath, pkgs, ... }:
let
  desktop = pkgs.runCommand "artemis-live-desktop" { } ''
    mkdir -p $out
    cp -r ${../home/hypr} $out/hypr
    cp -r ${../shell} $out/shell
    chmod -R u+w $out
    substituteInPlace $out/shell/Start.qml \
      --replace-fail '["lock", "LOCK"], ["signout", "SIGN OUT"], ' ""
    sed -i "/^  { id: 'signout'/d" $out/shell/world/machine.mjs
    ! grep -q "id: 'signout'" $out/shell/world/machine.mjs
    sed -i '/mainMod .. " + M"/d' $out/hypr/hyprland.lua
    ! grep -q '" + M"' $out/hypr/hyprland.lua
    # The lab's scale is for a Retina display. A smaller one is drawn pixel for pixel.
    substituteInPlace $out/hypr/hyprland.lua \
      --replace-fail 'local scale = 1.6' 'local scale = (tonumber(mode:match("^(%d+)x")) or 0) >= 2400 and 1.6 or 1' \
      --replace-fail 'hl.bind(mainMod .. " + L", hl.dsp.exec_cmd("artemis-lock"))' '-- The live session has no lock'
  '';
  # Whatever still asks for the lock (a sleep, a program) gets an answer instead of a closed door.
  noLock = lib.hiPrio (pkgs.writeShellScriptBin "artemis-lock" ''
    exec ${pkgs.libnotify}/bin/notify-send "The live session does not lock" "It has no password. Shut it down when you leave."
  '');
in {
  imports = [ (modulesPath + "/installer/cd-dvd/iso-image.nix") ./desktop.nix ];
  assertions = [{
    assertion = pkgs.stdenv.hostPlatform.system == "aarch64-linux";
    message = "Build the live image on aarch64-linux.";
  }];
  image.baseName = lib.mkForce "artemis-os-g3-live-aarch64";
  isoImage = {
    makeEfiBootable = true;
    makeBiosBootable = false;
    volumeID = "ARTEMIS_G3";
    prependToMenuLabel = "Artemis OS - Generation 3 Live / ";
    squashfsCompression = "zstd -Xcompression-level 6";
    contents = [
      { source = ../LICENSE; target = "/ARTEMIS-LICENSE.txt"; }
      { source = ./live-notices.txt; target = "/ARTEMIS.txt"; }
    ];
  };
  artemis.lockWhenIdle = false;
  artemis.operators = [ "live" ]; # the only account: it may look at its own traffic
  environment.etc."xdg/hypr".source = lib.mkForce "${desktop}/hypr";
  environment.etc."xdg/quickshell/artemis".source = lib.mkForce "${desktop}/shell";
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
    extraGroups = [ "networkmanager" "systemd-journal" ]; # the watch reads the journal
  };
  # Signed in without a question, through the same session an installed machine starts.
  services.greetd.settings.initial_session = {
    user = "live";
    command = "/run/current-system/sw/bin/artemis-session";
  };
  environment.sessionVariables.HYPRLAND_NO_RT = "1"; # software rendering as well as accelerated guests
  environment.etc."artemis/NOTICE".source = ./live-notices.txt;
  environment.systemPackages = (with pkgs; [ git vim curl wget htop ]) ++ [ noLock ];
  system.stateVersion = "26.11";
}
