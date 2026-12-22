# A card for a command-line tool, then a shell to use it in. Read by nixos/defense.nix.
#   artemis-bench <id>      `artemis-bench list` prints every id.
# Nothing here scans, downloads or asks for administrator rights before the operator says so.
id=${1:-list}
ids="signals detections endpoints hunt memory disk reverse weaknesses baselines hosts names webchecks content protocols sweep passwords"
if [ "$id" = list ]; then
  printf '%s\n' "$ids" | tr ' ' '\n'
  exit 0
fi

blue=$'\e[38;2;123;152;240m' white=$'\e[1;38;2;238;243;255m' mist=$'\e[38;2;169;189;247m'
steel=$'\e[38;2;165;175;195m' mint=$'\e[38;2;143;207;179m' red=$'\e[38;2;224;86;95m' off=$'\e[0m'

name='' engine='' about='' reads='' run='' offense=''
tries=()
case $id in
  signals) name=SIGNALS engine=journalctl about="What this machine records, as it happens" reads="The local journal" run="journalctl -f -n 200 -o short-iso"
    tries=("journalctl -p warning --since today" "journalctl -u sshd --since '1 hour ago'") ;;
  detections) name=DETECTIONS engine="Sigma, Chainsaw" about="Rules that turn events into detections" reads="Rule files and Windows event logs you supply"
    tries=("sigma check rules/" "chainsaw hunt logs/ -s rules/ --mapping mapping.yml") ;;
  endpoints) name=ENDPOINTS engine=osquery about="Ask this machine a question in SQL" reads="Local system tables; nothing is sent" run="osqueryi --logger_min_status 2"
    tries=("osqueryi 'select name, port, address from listening_ports join processes using (pid)'") ;;
  hunt) name=HUNT engine=YARA-X about="Look for a pattern in files" reads="A rule and a folder you choose"
    tries=("yr scan rule.yar ~/Downloads" "yr check rule.yar") ;;
  memory) name=MEMORY engine="Volatility 3" about="Read the memory image of a machine" reads="An image you supply. Symbol tables may be downloaded"
    tries=("vol -f image.raw windows.pslist" "vol --offline -f image.raw banners") ;;
  disk) name=DISK engine="The Sleuth Kit" about="Read the image of a disk" reads="An image you supply; it is not changed"
    tries=("mmls disk.img" "fls -r -o 2048 disk.img") ;;
  reverse) name=REVERSE engine=Rizin about="Take a program apart" reads="A file you supply; it is not run"
    tries=("rz-bin -I program" "rizin -A program") ;;
  weaknesses) name=WEAKNESSES engine=vulnix about="Compare installed packages with published vulnerabilities" reads="The running system. Downloads the NVD list on first use" run="vulnix --system"
    tries=("vulnix --system --json > weaknesses.json") ;;
  baselines) name=BASELINES engine=Lynis about="Review this machine's hardening" reads="Local configuration; it changes nothing" run="lynis audit system --quick --no-log"
    tries=("sudo lynis audit system") ;;
  hosts) name=HOSTS engine=Nmap about="What answers on a network, and with what" offense=1
    tries=("nmap -sn 192.0.2.0/24" "nmap -sV -p 22,80,443 host.example") ;;
  names) name=NAMES engine=Amass about="The names and addresses that belong to a domain" offense=1
    tries=("amass enum -passive -d example.com") ;;
  webchecks) name="WEB CHECKS" engine=Nuclei about="Known weaknesses in web services. Templates are downloaded" offense=1
    tries=("nuclei -u https://host.example -severity high,critical") ;;
  content) name=CONTENT engine=ffuf about="Pages and files a site does not link to" offense=1
    tries=("ffuf -u https://host.example/FUZZ -w words.txt -rate 20") ;;
  protocols) name=PROTOCOLS engine=Impacket about="Speak a directory's own protocols" offense=1
    tries=("GetADUsers.py -all domain/user@dc.example" "smbclient.py domain/user@host.example") ;;
  sweep) name=SWEEP engine=NetExec about="One credential against many machines" offense=1
    tries=("nxc smb 192.0.2.0/24" "nxc smb targets.txt -u user -p") ;;
  passwords) name="PASSWORD AUDIT" engine="John the Ripper" about="How long passwords would hold" reads="Hashes you are authorised to test" offense=1
    tries=("john --wordlist=words.txt hashes.txt" "john --show hashes.txt") ;;
  *) printf 'Unknown tool: %s\n' "$id" >&2; exit 2 ;;
esac

printf '\n  %s%s%s  %s%s%s\n' "$white" "$name" "$off" "$blue" "$engine" "$off"
printf '  %s%s%s\n' "$mist" "$about" "$off"
[ -z "$reads" ] || printf '  %sReads   %s%s\n' "$steel" "$reads" "$off"
[ -z "$offense" ] || printf '  %sOnly against systems you are authorised to test. Write down the scope first.%s\n' "$red" "$off"
printf '\n'
for line in "${tries[@]}"; do printf '  %s$ %s%s\n' "$mint" "$line" "$off"; done
printf '\n'

if [ -n "$run" ]; then
  printf '  %sEnter%s runs %s%s%s   %sq%s opens a shell instead ' "$white" "$off" "$mint" "$run" "$off" "$white" "$off"
  read -r answer || answer=q
  if [ "$answer" != q ]; then
    trap : INT
    # shellcheck disable=SC2086 # `run` is one of the fixed lines above.
    $run || true
    trap - INT
  fi
fi
for rc in "$HOME/.config/kitty/artemis.bash" /etc/xdg/kitty/artemis.bash; do
  [ -r "$rc" ] && exec env ARTEMIS_WELCOME=off bash --rcfile "$rc"
done
exec bash
