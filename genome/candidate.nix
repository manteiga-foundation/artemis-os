# Build-only NixOS lab target. Never switch profiles or copy into a user home.
{ nixpkgs ? <nixpkgs> }:
let
  evaluated = import (nixpkgs + "/nixos") { configuration = ../nixos/configuration.nix; };
  inherit (evaluated) config pkgs;
  inherit (pkgs) lib;
  system = config.system.build.toplevel;
  manifest = {
    platform = pkgs.stdenv.hostPlatform.system;
    nixos = config.system.nixos.version;
    revision = lib.trivial.revisionWithDefault null;
    inherit (config.system) stateVersion;
    toplevel = builtins.toString system;
    packages = map (p: {
      name = lib.getName p;
      version = lib.getVersion p;
      path = builtins.toString p;
    }) config.environment.systemPackages;
  };
in {
  inherit system manifest;
  # Build from a clean export of reviewed tracked files only. This development
  # target includes machine-specific configuration and is not a public ISO.
  bundle = pkgs.runCommand "artemis-lab-candidate" {} ''
    mkdir -p "$out"
    ln -s ${system} "$out/system"
    ln -s ${../shell} "$out/shell"
    ln -s ${../home} "$out/home"
    ln -s ${pkgs.writeText "artemis-manifest.json" (builtins.toJSON manifest)} "$out/manifest.json"
  '';
}
