# Programs behind Start's Defense and Offense groups. Chosen by function, maintenance, an ARM64
# package and measured size; tools that need a server, an account or several gigabytes stay
# plans in the menu, and so does anything without a free licence (Volatility). Installing one starts no service and scans nothing.
{ config, lib, pkgs, ... }:

let
  # Start names a tool by what it does. A command-line tool opens in the terminal on a short card:
  # what it is, what it reads, how to begin. bench.sh holds the cards.
  bench = pkgs.writeShellApplication {
    name = "artemis-bench";
    text = builtins.readFile ./bench.sh;
  };
  tool = id: name: comment: pkgs.makeDesktopItem {
    name = "artemis-${id}";
    desktopName = name;
    inherit comment;
    exec = "artemis-bench ${id}";
    icon = "utilities-terminal";
    terminal = true;
    categories = [ "System" "Security" ];
  };
in
{
  options.artemis.operators = lib.mkOption {
    type = lib.types.listOf lib.types.str;
    default = [ ];
    example = [ "operator" ];
    description = "Accounts that may capture network traffic, with Wireshark or Sniffnet.";
  };

  config = {
    programs.wireshark = {
      enable = true;
      package = lib.mkDefault pkgs.wireshark;
    };
    users.groups.wireshark.members = config.artemis.operators;
    programs.sniffnet.enable = true;
    # NixOS lets every account run it with the right to capture. Here, those named above; the others get
    # the same program without it.
    security.wrappers.sniffnet = {
      group = lib.mkForce "wireshark";
      permissions = "u+rx,g+x";
    };

    environment.systemPackages = with pkgs; [
      bench
      # Defense: this machine and files on it.
      lynis vulnix osquery yara-x sleuthkit rizin sigma-cli chainsaw
      # Offense: against systems you are authorised to test.
      nmap amass nuclei ffuf netexec john
      (tool "signals" "Signals (journal)" "Follow this machine's journal")
      (tool "detections" "Detections (Sigma)" "Check detection rules and run them over event logs")
      (tool "endpoints" "Endpoints (osquery)" "Ask this machine a question in SQL")
      (tool "hunt" "Hunt (YARA-X)" "Look for a pattern in files")
      (tool "disk" "Disk (Sleuth Kit)" "Read a disk image")
      (tool "reverse" "Reverse (Rizin)" "Take a program apart")
      (tool "weaknesses" "Weaknesses (vulnix)" "Compare installed packages with published vulnerabilities")
      (tool "baselines" "Baselines (Lynis)" "Review this machine's hardening")
      (tool "hosts" "Hosts (Nmap)" "See what answers on a network")
      (tool "names" "Names (Amass)" "Find the names that belong to a domain")
      (tool "webchecks" "Web checks (Nuclei)" "Test a web service for known weaknesses")
      (tool "content" "Content (ffuf)" "Find pages a site does not link to")
      (tool "protocols" "Protocols (Impacket)" "Speak a directory's own protocols")
      (tool "sweep" "Sweep (NetExec)" "Check one credential against many machines")
      (tool "passwords" "Password audit (John)" "Measure how long passwords would hold")
      python3Packages.impacket
    ];
  };
}
