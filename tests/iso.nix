# Evaluate on the ARM64 builder with the same nixpkgs input as the ISO.
let
  host = import <nixpkgs/nixos> { configuration = ../nixos/live.nix; };
  c = host.config;
  user = c.users.users.live;
in
assert c.isoImage.makeEfiBootable && !c.isoImage.makeBiosBootable;
assert c.fileSystems."/".fsType == "tmpfs" && c.swapDevices == [];
assert c.fileSystems."/iso".fsType == "iso9660";
assert !c.services.openssh.enable && !(builtins.elem "wheel" user.extraGroups);
assert c.services.greetd.settings.initial_session.user == "live";
assert c.services.greetd.enable && c.programs.hyprland.enable;
assert c.services.gnome.evolution-data-server.enable;
assert c.system.stateVersion == "26.11";
assert c.image.fileName == "artemis-os-g2-live-aarch64.iso";
{ image = c.system.build.isoImage.outPath; system = c.system.build.toplevel.outPath; }
