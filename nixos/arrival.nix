# From power to desktop: the splash, the greeter, the session and the lock.
{ config, lib, pkgs, ... }:

let
  splash = pkgs.runCommand "artemis-splash" { } ''
    dir=$out/share/plymouth/themes/artemis
    mkdir -p $dir
    cp ${./splash}/* $dir/
    substituteInPlace $dir/artemis.plymouth --replace-fail @dir@ $dir
  '';

  # What the greeter starts. A home without its own application colours gets links to the system's:
  # they follow an upgrade and a rollback, and a file put in their place is left alone.
  session = pkgs.writeShellScriptBin "artemis-session" ''
    config="''${XDG_CONFIG_HOME:-$HOME/.config}"
    link() {
      [ -e "$config/$2" ] || [ -L "$config/$2" ] && return
      mkdir -p "$(dirname "$config/$2")" && ln -s "/etc/artemis/$1" "$config/$2"
    }
    link gtk-3.0/gtk.css gtk-3.0/gtk.css
    link gtk-4.0/gtk.css gtk-4.0/gtk.css
    link qt6ct/qt6ct.conf qt6ct/qt6ct.conf
    [ "''${1:-}" = prepare ] && exit 0
    # The compositor's messages go to a file of this session, not over the splash's last picture.
    exec start-hyprland > "''${XDG_RUNTIME_DIR:-/tmp}/artemis-session.log" 2>&1
  '';

  # The lock: shell/lock.qml, and Hyprlock when that does not lock within five seconds or ends in any
  # way but by the right password. The compositor keeps the session locked in between.
  lock = pkgs.writeShellScriptBin "artemis-lock" ''
    exec 9> "$XDG_RUNTIME_DIR/artemis-lock.lock"
    ${pkgs.util-linux}/bin/flock -n 9 || exit 0
    export ARTEMIS_LOCK_READY="$XDG_RUNTIME_DIR/artemis-lock.ready"
    export QML_IMPORT_PATH=/run/current-system/sw/lib/qt-6/qml
    unset QT_QPA_PLATFORMTHEME QT_STYLE_OVERRIDE
    rm -f "$ARTEMIS_LOCK_READY"
    ${lib.getExe pkgs.quickshell} -p /etc/xdg/quickshell/artemis/lock.qml > "$XDG_RUNTIME_DIR/artemis-lock.log" 2>&1 9>&- & # nothing it leaves behind may hold the claim
    screen=$!
    for _ in $(seq 25); do
      [ -e "$ARTEMIS_LOCK_READY" ] && break
      kill -0 $screen 2>/dev/null || break
      sleep 0.2
    done
    [ -e "$ARTEMIS_LOCK_READY" ] || kill -9 $screen 2>/dev/null
    wait $screen
    [ $? -eq 7 ] && exit 0
    exec ${lib.getExe config.programs.hyprlock.package}
  '';

  # The graphical greeter, and the text one when it has not drawn within the time allowed. A machine
  # must never be left without a way to sign in because a shader or a driver failed.
  greeter = pkgs.writeShellScript "artemis-greeter" ''
    text() { exec ${lib.getExe pkgs.tuigreet} --time --remember --asterisks --cmd artemis-session; }
    [ -e /etc/artemis/text-greeter ] && text
    export HOME=$(mktemp -d "''${XDG_RUNTIME_DIR:-/tmp}/greeter.XXXXXX")
    export XDG_CONFIG_HOME=$HOME XDG_CACHE_HOME=$HOME XDG_DATA_HOME=$HOME XDG_STATE_HOME=$HOME
    export ARTEMIS_GREETER_READY=$HOME/ready
    export ARTEMIS_REDUCED_MOTION=${if config.artemis.reducedMotion then "1" else "0"}
    export QML_IMPORT_PATH=/run/current-system/sw/lib/qt-6/qml
    export PATH=${lib.makeBinPath [ config.programs.hyprland.package pkgs.quickshell pkgs.coreutils ]}:$PATH
    start-hyprland -- -c /etc/xdg/hypr/greeter.lua > "$HOME/hyprland.log" 2>&1 &
    screen=$!
    for _ in $(seq ${toString (config.artemis.greeterPatience * 5)}); do
      [ -e "$ARTEMIS_GREETER_READY" ] && break
      kill -0 $screen 2>/dev/null || break
      sleep 0.2
    done
    if [ -e "$ARTEMIS_GREETER_READY" ]; then
      wait $screen
      # Ended without starting a session: something went wrong after it drew.
      [ -e "$HOME/started" ] && exit 0
    else
      kill $screen 2>/dev/null
      wait $screen
    fi
    echo "artemis-greeter: no graphical greeter, using text" >&2
    text
  '';
in
{
  options.artemis = {
    lockWhenIdle = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Lock the session after ten idle minutes. Sleep always locks.";
    };
    reducedMotion = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Hold the desktop still: no turning core, no unfolding panels, no window animation.";
    };
    display = lib.mkOption {
      type = lib.types.nullOr (lib.types.strMatching "[0-9]+x[0-9]+");
      default = null;
      example = "2560x1600";
      description = "A fixed size for a virtual machine's display, in pixels that divide by 8. Null follows its window.";
    };
    greeterPatience = lib.mkOption {
      type = lib.types.ints.between 5 120;
      default = 25;
      description = "Seconds the graphical greeter has to draw before the text greeter takes over.";
    };
  };

  config = {
    boot = {
      plymouth = {
        enable = true;
        theme = "artemis";
        themePackages = [ splash ];
      };
      # Quiet, not mute: errors still print, and Escape shows the messages behind the splash.
      kernelParams = [ "quiet" "udev.log_level=3" ];
      consoleLogLevel = 3;
    };

    services.greetd = {
      enable = true;
      settings.default_session = {
        command = "${greeter}";
        user = "greeter";
      };
    };
    # The last name used, and nothing else.
    systemd.tmpfiles.rules = [ "d /var/cache/artemis-greeter 0700 greeter greeter - -" ];

    environment.sessionVariables = lib.mkIf config.artemis.reducedMotion { ARTEMIS_REDUCED_MOTION = "1"; };
    environment.systemPackages = [ session lock ];
    security.pam.services.artemis-lock = { };
    environment.etc."artemis/display" = lib.mkIf (config.artemis.display != null) { text = config.artemis.display + "\n"; };
    # Read by home/hypr/artemis.lua. JSON strings are Lua strings for anything a layout is called.
    environment.etc."artemis/keyboard.lua".text = with config.services.xserver.xkb; ''
      return { layout = ${builtins.toJSON layout}, variant = ${builtins.toJSON variant}, model = ${builtins.toJSON model}, options = ${builtins.toJSON options} }
    '';
    environment.etc."artemis/lock-when-idle".text = if config.artemis.lockWhenIdle then "on\n" else "off\n";
  };
}
