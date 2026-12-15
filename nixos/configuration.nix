# Build-only reference profile for evaluating the shell on a Linux builder.
# For a real installation import desktop.nix into the target's own configuration.
{ pkgs, ... }:
{
  imports = [ ./desktop.nix ];
  networking.hostName = "artemis-lab";
  networking.networkmanager.enable = true;
  time.timeZone = "Etc/UTC";
  i18n.defaultLocale = "en_US.UTF-8";
  boot.loader.systemd-boot.enable = true;
  fileSystems."/" = { device = "/dev/disk/by-label/ARTEMIS_ROOT"; fsType = "ext4"; };
  fileSystems."/boot" = { device = "/dev/disk/by-label/ARTEMIS_EFI"; fsType = "vfat"; };
  environment.systemPackages = with pkgs; [ git vim curl wget htop ];
  system.stateVersion = "26.11";
}
