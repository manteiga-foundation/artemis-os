# Desktop for the Artemis-style Linux spike: Hyprland, a plain login, fonts and tools.
# Imported from configuration.nix. Kept separate so the base system stays as installed.
{ config, pkgs, ... }:

{
  # Compositor
  programs.hyprland.enable = true;
  programs.hyprlock.enable = true;
  hardware.graphics.enable = true;

  # Calendar needs the local source registry and calendar factory on D-Bus.
  services.gnome.evolution-data-server.enable = true;

  # System defaults only. Per-user choices take precedence over these.
  xdg.mime.defaultApplications = {
    "text/plain" = "org.gnome.TextEditor.desktop";
    "inode/directory" = "org.gnome.Nautilus.desktop";
    "application/pdf" = "org.gnome.Papers.desktop";
  };

  # Login: greetd with a text greeter that starts Hyprland (a custom greeter comes later)
  services.greetd = {
    enable = true;
    settings.default_session = {
      command = "${pkgs.tuigreet}/bin/tuigreet --time --remember --asterisks --cmd Hyprland";
      user = "greeter";
    };
  };

  # Fonts the Artemis console uses, plus symbols
  fonts.packages = with pkgs; [
    montserrat
    fira-code
    nerd-fonts.symbols-only
    noto-fonts
  ];

  environment.systemPackages = with pkgs; [
    kitty            # Hyprland's default terminal
    foot             # lighter terminal, no GL needed
    gnome-text-editor # local notes and handover documents; no account required
    nautilus         # Files, the local document browser on Super+E
    # Office. The packaged Jitsi Electron runtime is EOL on this input.
    firefox thunderbird gnome-calendar element-desktop
    libreoffice joplin-desktop papers keepassxc gnome-calculator
    (makeDesktopItem {
      name = "artemis-meetings";
      desktopName = "Jitsi Meet (web)";
      exec = "${firefox}/bin/firefox --new-window https://meet.jit.si/";
      icon = "firefox";
      categories = [ "Network" "VideoConference" ];
    })
    # Local workbench. Installing the clients does not enable system daemons.
    vscodium gitg podman pods qemu virt-manager
    (python3.withPackages (ps: [ ps.jupyterlab ps.ipykernel ]))
    nwg-look wdisplays networkmanagerapplet pavucontrol
    brightnessctl playerctl # XF86 keys in home/hypr/hyprland.lua
    seahorse gnome-logs btop adwaita-icon-theme
    quickshell       # the Artemis shell (shell/): the Glass, header, Start, command card
    qt6.qtquick3d    # the Glass's hologram (shell/Core.qml); start-shell.sh adds its QML modules
    hyprlandPlugins.hyprbars  # a title bar on every window (home/hypr/artemis.lua loads and styles it)
    wofi             # temporary launcher until the shell is built
    wlrctl           # a virtual pointer: how the checks in tests/ hover and click
    grim slurp       # screenshots (how Hermes sees the desktop)
    wl-clipboard
    mesa-demos       # eglinfo / glxinfo to measure GPU vs software rendering
    pciutils
  ];

  # Wayland hints for apps
  environment.sessionVariables.NIXOS_OZONE_WL = "1";
}
