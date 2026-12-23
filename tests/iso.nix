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
assert builtins.elem "systemd-journal" user.extraGroups;
assert c.services.greetd.settings.initial_session.user == "live";
assert c.services.greetd.enable && c.programs.hyprland.enable;
assert c.services.gnome.evolution-data-server.enable;
assert c.system.stateVersion == "26.11";
assert c.image.fileName == "artemis-os-g3-live-aarch64.iso";
# No password, so nothing may lock: neither the idle timer nor a key.
assert !c.artemis.lockWhenIdle;
assert builtins.match ".*artemis-session" c.services.greetd.settings.initial_session.command != null;
# The desktop comes from the system, as on an installed machine, with the live changes applied.
assert c.environment.etc."xdg/hypr".source != ../home/hypr && c.environment.etc."xdg/quickshell/artemis".source != ../shell;
{ image = c.system.build.isoImage.outPath; system = c.system.build.toplevel.outPath; }
