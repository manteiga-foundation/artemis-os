# Isolated, noninteractive direct-boot check. Not imported by the desktop.
# From the clean export: nix-build -I nixpkgs="$PIN" generations/2/boot.nix -o smoke
{ nixpkgs ? <nixpkgs> }:
let
  system = import (nixpkgs + "/nixos") {
    configuration = { lib, pkgs, ... }: {
      imports = [ ../../nixos/configuration.nix ];
      virtualisation.vmVariant = {
        virtualisation = {
          graphics = false;
          memorySize = 2048;
          cores = 2;
          diskImage = null;
          useNixStoreImage = true;
          # The private EROFS image stays immutable. Nix registration creates
          # .links, so it needs its own transient upper layer.
          writableStore = true;
          writableStoreUseTmpfs = true;
          sharedDirectories = lib.mkForce {};
          qemu.networkingOptions = lib.mkForce [ "-nic none" ];
        };
        # Include the exact shell and home trees without installing a login or
        # touching the builder's home. Verify from inside the transient VM.
        environment.etc."artemis/shell".source = ../../shell;
        environment.etc."artemis/home".source = ../../home;
        systemd.services.artemis-check = {
          wantedBy = [ "graphical.target" ];
          after = [ "greetd.service" "multi-user.target" ];
          serviceConfig = {
            Type = "oneshot";
            StandardOutput = "journal+console";
            StandardError = "journal+console";
          };
          script = ''
            echo "ARTEMIS-CHECK kernel $(${pkgs.coreutils}/bin/uname -smr)"
            trap '${pkgs.systemd}/bin/systemctl --no-block poweroff' EXIT
            ${pkgs.systemd}/bin/systemctl is-active register-nix-paths.service
            ${pkgs.nix}/bin/nix-store -q --hash /run/current-system
            test -z "$(${pkgs.systemd}/bin/systemctl --failed --no-legend --plain)"
            test -s /etc/artemis/shell/AppLauncher.qml
            test -s /etc/artemis/home/hypr/hyprland.lua
            for cmd in quickshell Hyprland firefox libreoffice gnome-text-editor nautilus jupyter-lab playerctl brightnessctl; do
              test -x "/run/current-system/sw/bin/$cmd"
            done
            ${pkgs.systemd}/bin/systemctl is-active greetd.service
            echo 'ARTEMIS-CHECK PASS'

          '';
        };
      };
    };
  };
  vm = system.config.virtualisation.vmVariant;
in
assert vm.virtualisation.useNixStoreImage && !vm.virtualisation.mountHostNixStore;
assert vm.virtualisation.writableStore && vm.virtualisation.writableStoreUseTmpfs;
assert vm.virtualisation.sharedDirectories == {};
assert vm.virtualisation.qemu.networkingOptions == [ "-nic none" ];
assert vm.systemd.services ? artemis-check;
system.config.system.build.vm
