# Applications in the console's night palette. Everything here is a default: a choice made in
# Settings (dconf), a file under ~/.config or an application's own theme still wins.
{ config, pkgs, ... }:

{
  programs.dconf = {
    enable = true;
    profiles.user.databases = [{
      settings = {
        "org/gnome/desktop/interface" = {
          color-scheme = "prefer-dark";
          gtk-theme = "adw-gtk3-dark";
          icon-theme = "Papirus-Dark";
          cursor-theme = "Adwaita";
          font-name = "Titillium Web 11";
          document-font-name = "Titillium Web 11";
          monospace-font-name = "Fira Code 11";
        };
        # The compositor's title bar already carries minimise, maximise and close.
        "org/gnome/desktop/wm/preferences".button-layout = ":";
      };
    }];
  };

  # The colour sheets. GTK reads its own from ~/.config only, so nixos/arrival.nix links these there
  # at sign-in when a home has none.
  environment.etc."artemis/gtk-3.0".source = ../home/gtk-3.0;
  environment.etc."artemis/gtk-4.0".source = ../home/gtk-4.0;
  environment.etc."artemis/qt6ct".source = ../home/qt6ct;

  # qt5ct names both toolkits' plugin; Qt 6 programs read ~/.config/qt6ct.
  qt = {
    enable = true;
    platformTheme = "qt5ct";
  };

  environment.systemPackages = with pkgs; [ adw-gtk3 papirus-icon-theme ];
}
