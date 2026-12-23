# A disposable graphical guest for this generation's checks: the reference profile as it stands, on its
# own disk, with one throwaway account. Build and install steps: docs/lab.md. The key and the password
# hash are placed on the guest by hand and never enter the source tree or the Nix store.
{ config, lib, ... }:
{
  imports = [ ../nixos/configuration.nix ];
  boot.initrd.availableKernelModules = [
    "ahci" "sd_mod" "sr_mod" "xhci_pci" "usbhid" "nvme" "virtio_pci" "virtio_blk" "virtio_scsi" "virtio_net"
  ];
  boot.initrd.kernelModules = [ "virtio_gpu" ];
  boot.loader.timeout = 2;
  services.openssh = {
    enable = true;
    settings = { PasswordAuthentication = false; KbdInteractiveAuthentication = false; };
    authorizedKeysFiles = [ "/var/lib/artemis-guest/authorized_keys" ];
  };
  users.mutableUsers = false;
  users.users.operator = {
    isNormalUser = true;
    extraGroups = [ "wheel" "networkmanager" ];
    hashedPasswordFile = "/var/lib/artemis-guest/password.hash";
  };
  # A second administrator, listed first: the one at the keyboard must still be the one who is asked.
  users.users.auditor = {
    isNormalUser = true;
    extraGroups = [ "wheel" ];
    hashedPassword = "!";
  };
  artemis.display = "2560x1600"; # a headless guest has no window to follow
  artemis.operators = [ "operator" ];
  security.sudo.wheelNeedsPassword = lib.mkForce false;
  nix.settings.experimental-features = [ "nix-command" "flakes" ];
  nix.settings.trusted-users = [ "root" ];
}
