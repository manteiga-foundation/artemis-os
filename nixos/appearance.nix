# Applications in the console's night palette. Everything here is a default: a choice made in
# Settings (dconf), a file under ~/.config or an application's own theme still wins.
{ lib, pkgs, ... }:

{
  programs.dconf = {
    enable = true;
    profiles.user.databases = [{
      settings = {
        "org/gnome/desktop/interface" = {
          color-scheme = "prefer-dark";
          gtk-theme = "adw-gtk3-dark";
          icon-theme = "Papirus-Dark";
          cursor-theme = "Artemis";
          cursor-size = lib.gvariant.mkInt32 32;
          font-name = "Titillium Web 11";
          document-font-name = "Titillium Web 11";
          monospace-font-name = "Fira Code 11";
        };
        "org/gnome/TextEditor".style-scheme = "artemis";
        # An application with a header of its own carries the marks there; the compositor's title bar
        # stays off it (home/hypr/artemis.lua, own-header).
        "org/gnome/desktop/wm/preferences".button-layout = ":minimize,maximize,close";
      };
    }];
  };

  # The colour sheets. GTK reads its own from ~/.config only, so nixos/arrival.nix links these there
  # at sign-in when a home has none.
  environment.etc."artemis/gtk-3.0".source = ../home/gtk-3.0;
  environment.etc."artemis/gtk-4.0".source = ../home/gtk-4.0;
  environment.etc."artemis/marks".source = ../home/marks;
  environment.etc."artemis/qt6ct".source = ../home/qt6ct;

  # qt5ct names both toolkits' plugin; Qt 6 programs read ~/.config/qt6ct.
  qt = {
    enable = lib.mkDefault true;
    platformTheme = lib.mkDefault "qt5ct";
  };

  environment.systemPackages = with pkgs; [
    adw-gtk3
    (callPackage ./cursor.nix { })
    papirus-icon-theme
    (runCommand "artemis-editor-colours" { } ''
      install -Dm644 ${../home/gtksourceview-5/artemis.xml} $out/share/gtksourceview-5/styles/artemis.xml
    '')
  ];
  environment.pathsToLink = [ "/share/gtksourceview-5" ];
}
