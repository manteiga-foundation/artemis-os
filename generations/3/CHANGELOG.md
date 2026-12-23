# Artemis OS · Generation 3

Compared with Generation 2 at `38f86e7f2edf512fc7739cc3ea7c80de5ca0d5fb`.

[Release notes](release.md) · [Design](design.md) · [Verification](verification.md) · [Migration and rollback](recovery.md) · [Handoff](handoff.md)

## Beauty and visual evolution

### The desktop

**Before:** Two wings of small figures, a curved bezel and a honeycomb surrounded the core. An application was one of eight icons in a corner, and the open windows were nowhere to be seen.

**After:** The windows you have open stand around the core, the last one used in front and lit by a white edge. Below them one sentence says what deserves attention and one row opens applications. The figures moved behind Machine, one press away.

**Why it looks better:** The core has air around it again and the eye has one place to rest. What surrounds it is your own work rather than a second set of gauges.

[Visual comparison](design.md) · Evidence [1](design.md)

### Window frames

**Before:** A 36-pixel blue bar with coloured marks sat on every window, inside a two-pixel gradient edge and a blue glow. GTK applications showed a second header under it.

**After:** One 30-pixel bar in the window&#x27;s own colour, three quiet grey marks, a one-pixel edge and a neutral shadow that falls straight down. Applications with a header of their own keep it and get no second one.

**Why it looks better:** The bar now belongs to the window. Depth comes from shadow alone, so no coloured light spills over the text beside it.

[Visual comparison](design.md) · Evidence [1](design.md)

### The top bar

**Before:** A 30-pixel bar floated under the screen&#x27;s edge with up to eight readouts in small type.

**After:** A 44-pixel bar meets the edge of the screen and holds four things: Start, which still reads ARTEMIS and CYBER DEFENSE, the condition, three controls and the clock. On a layout 2,560 pixels wide or more it grows by a quarter.

**Why it looks better:** Fewer things, each large enough to read at a glance and to press without aiming. The corner of the screen itself opens Start.

[Visual comparison](design.md) · Evidence [1](design.md)

### The pointer

**Before:** The stock black Adwaita arrow at 24 pixels.

**After:** A folded arrow drawn for this desktop, one face white and the other mist, at 32 pixels and at 40 on a large screen. The same arrow lights up over something to press; the text, resize and busy marks follow its angles.

**Why it looks better:** It shares the chamfered geometry of the frames and reads clearly on night and on white.

[Visual comparison](design.md) · Evidence [1](design.md)

### From power to desktop

**Before:** Boot messages scrolled by, then a text prompt asked for a name.

**After:** The mark appears on night, then the core with one question, &quot;Who takes the watch?&quot;, then the desktop. The core stands in the same place at the greeter, on an empty desktop and on the lock screen. With windows open it rises a little to make room for them.

**Why it looks better:** Little moves between one stage and the next, so starting the machine feels like a single picture coming into focus.

[Visual comparison](design.md) · Evidence [1](verification.md)

### The lock screen

**Before:** Hyprlock&#x27;s bare default field on a blank screen.

**After:** A large clock with UTC and local time, the core turning slowly in a dimmer light, and one field that shows whose session it is.

**Why it looks better:** It tells you the hour from across the room and gives away nothing about the work behind it.

[Visual comparison](design.md) · Evidence [1](verification.md)

### Start

**Before:** Twenty-one defense tools filled the menu, ten of them plans that opened nothing.

**After:** Start lists programs that are on this machine, in short sections beside the core. One that is missing says NOT INSTALLED instead of pretending.

**Why it looks better:** The menu is shorter and every line in it is true, so the eye stops where the hand can act.

[Visual comparison](design.md) · Evidence [1](verification.md)

### Applications

**Before:** Files, Text Editor, Calculator and Wireshark opened as white panels in a night desktop.

**After:** They open on night blue with the console&#x27;s accents, square marks and Titillium Web. The editor has a colour scheme of its own.

**Why it looks better:** A window no longer flashes white when it opens, and the applications look like parts of one instrument.

[Visual comparison](design.md) · Evidence [1](verification.md)

## Breaking changes and migration

- A copy of the desktop in ~/.config hides the one in the system. After upgrading, move ~/.config/hypr, ~/.config/kitty, ~/.config/foot and ~/.config/quickshell/artemis aside to follow the system; keep any one of them to override that program alone. (`os` · evidence [1](verification.md), [2](candidate.json))
- nixos/desktop.nix now configures greetd, Plymouth, dconf defaults, Qt&#x27;s platform theme, Wireshark and the lock. Remove your own settings for these before importing it, or override them on purpose. (`os` · evidence [1](verification.md), [2](candidate.json))

## Added

- Boot splash with progress and a field for a disk passphrase. Escape shows the boot messages. (`arrival` · evidence [1](verification.md))
- Graphical greeter. It remembers the last name used and nothing else. If it has not drawn within 25 seconds (artemis.greeterPatience), the text greeter takes over. (`arrival` · evidence [1](verification.md))
- Super+L locks. Ten idle minutes lock as well, and so does sleep. Set artemis.lockWhenIdle to false to stop the idle lock; sleep still locks. (`arrival` · evidence [1](verification.md))
- The greeter, the desktop and the lock use the keyboard set in services.xserver.xkb. The desktop used to be US only. (`arrival` · evidence [1](verification.md))
- On the desktop, Super+Left and Super+Right or the wheel turn the ring of open windows. Super+Return or a press enters the one in front, on whatever workspace it is. Minimised windows are included. Seven stand at once; the count under the front one says how many there are. (`open-work` · evidence [1](verification.md), [2](design.md))
- A row of eight applications, All apps and Machine at the foot of the desktop. (`open-work` · evidence [1](verification.md), [2](design.md))
- Super+W, or a press on the condition, opens the watch: each reason with its source, its UTC time and a next step. A door you recognise can be marked as expected. (`defense` · evidence [1](verification.md))
- Copy handover puts the condition, the reasons, how many sources answered and the names of those that did not on the clipboard as plain text. (`defense` · evidence [1](verification.md))
- Reasons drawn from the machine: open doors, refused sign-ins, failed services, a full volume, short memory, the firewall being off and a remote session. (`defense` · evidence [1](verification.md))
- Defense: Signals (journal), Detections (Sigma 4.0.1 and Chainsaw 2.18.0), Network (Sniffnet 1.5.1), Endpoints (osquery 5.24.1), Hunt (YARA-X 1.23.0), Packets (Wireshark 4.6.10), Disk (Sleuth Kit 4.15.0), Reverse (Rizin 0.9.1), Weaknesses (vulnix 1.12.5) and Baselines (Lynis 3.1.7). (`defense-tools` · evidence [1](verification.md))
- Offense, for systems you are authorised to test: Hosts (Nmap 7.991), Names (Amass 5.1.3), Web checks (Nuclei 3.11.1), Content (ffuf 2.3.0), Protocols (Impacket 0.13.1), Sweep (NetExec 1.5.1) and Password audit (John the Ripper). (`defense-tools` · evidence [1](verification.md))
- Fifteen command-line tools open on a card in the terminal: what the tool is, what it reads or whom it may be used against, and examples to start from. Nothing scans, downloads or asks for administrator rights before you press Enter. (`defense-tools` · evidence [1](verification.md))
- artemis.operators names the accounts that may capture traffic, with Wireshark or Sniffnet. It is empty by default. (`defense-tools` · evidence [1](verification.md))
- Notices appear under the bar at the right, with their actions. Super+B or the bell opens the list, with Quiet and Clear. A critical notice stays until you answer it, even in quiet mode. The list holds forty. (`notices` · evidence [1](verification.md))
- A level appears when volume or brightness changes. (`notices` · evidence [1](verification.md))
- A request for administrator rights opens a panel that names the action and the account before it asks for the password. Escape refuses. (`authority` · evidence [1](verification.md))
- Where a machine has several administrators, the one at the keyboard is asked first. Tab or Other account changes to another. (`authority` · evidence [1](verification.md))
- Options: artemis.lockWhenIdle, artemis.reducedMotion, artemis.greeterPatience, artemis.display and artemis.operators. (`os` · evidence [1](verification.md), [2](candidate.json))
- A Generation 3 live image for ARM64 UEFI machines. It reached the desktop within 22 seconds of power on in a Parallels guest. (`live-iso` · evidence [1](verification.md))

## Improved

- Long names end in an ellipsis in title bars, on the rail, in the ring and in notices. Checked with English, German, Japanese and Arabic. (`windows` · evidence [1](verification.md))
- Rolling the system back brings the earlier desktop with it, and rolling forward returns the new one. A saved home restores by hash with its pins and its own colour sheet. (`recovery` · evidence [1](recovery.md))

## Changed

- The detailed view (processor, memory, network, storage, doors, sessions and the process tree) opens from Machine. AI Simulation is there as well. (`open-work` · evidence [1](verification.md), [2](design.md))
- A window with its own header (Files, Text Editor, Calculator and other GTK applications) carries the minimise, maximise and close marks there. (`windows` · evidence [1](verification.md))
- The word beside Start is now this machine&#x27;s condition: CALM, WATCH or ALERT. The sample estate no longer runs by default; Rehearse a shift, in the watch panel, starts it. (`defense` · evidence [1](verification.md))
- GTK 3, GTK 4, libadwaita and Qt 6 applications start dark, with Papirus icons. Your own files under ~/.config take precedence. (`night-apps` · evidence [1](verification.md))
- NixOS 26.11.2553 becomes 26.11.3221. The kernel moves from Linux 6.18.67 to 6.18.70 and Firefox from 162.0 to 162.0.1. system.stateVersion is unchanged. (`os` · evidence [1](verification.md), [2](candidate.json))
- The desktop ships in the system under /etc/xdg, so a NixOS upgrade or rollback carries the matching shell, compositor and terminal settings. (`os` · evidence [1](verification.md), [2](candidate.json))
- 44 configured packages added to 197, none removed. The list is below. It was read on the test machine, whose second test account repeats bash-interactive and shadow once each. (`updates` · evidence [1](base.json), [2](candidate.json), [3](verification.md))
- Shortcuts added: Super+W watch, Super+B notices, Super+L lock, Super+Return into the window in front. Super+A, E, G, N, F, Q and V keep their meaning. (`ux` · evidence [1](verification.md), [2](design.md))
- The scripted dialogue left the first view of the desktop. It is under Machine, still marked as a simulation. (`intelligence` · evidence [1](verification.md))
- The live image starts the same session as an installed machine. It neither locks nor signs out, because its account has no password to return with. (`live-iso` · evidence [1](verification.md))

## Fixed

- The shell crashed when a window closed while the desktop was taking its picture: 25 of 25 attempts before the fix, none of 30 after. (`open-work` · evidence [1](verification.md), [2](design.md))
- If the shell ever does fall, it is started again within a second and its last log is kept. After three falls in a row, each within a minute of starting, it stays down. (`open-work` · evidence [1](verification.md), [2](design.md))
- A window that asks for more room than it was given opens inside the screen. Wireshark used to start 17 pixels beyond the left edge. (`windows` · evidence [1](verification.md))
- Going to a window from the rail now brings it over the windows that cover it, and so does restoring one. It used to receive the keyboard and stay underneath. (`windows` · evidence [1](verification.md))
- The rail and the desktop keep an up-to-date list of windows while the screen is recorded or shared, or while a title changes without rest. New windows used to be missing until things went quiet. (`windows` · evidence [1](verification.md))
- A machine with no open port said &quot;Doors did not answer&quot;. An empty answer now counts as an answer. (`defense` · evidence [1](verification.md))
- A service manager that did not answer read as &quot;nothing failed&quot;. It now reads as a gap. (`defense` · evidence [1](verification.md))
- Read-only optical volumes no longer count as full disks. (`defense` · evidence [1](verification.md))
- Refused passwords at the lock are counted with the other refused sign-ins. (`defense` · evidence [1](verification.md))
- A machine that keeps its firewall in nftables is no longer told that its firewall is off. (`defense` · evidence [1](verification.md))
- A notice that its sender updates, such as a progress report, shows its latest words. (`notices` · evidence [1](verification.md))
- Two people signed in to one machine each get their own shell. (`os` · evidence [1](verification.md), [2](candidate.json))
- An application added to a new home appears in Start at once, and leaves when it is removed. (`new-apps` · evidence [1](verification.md))
- The desktop checks put every window that was open before a run back where it was. (`desktop-gate` · evidence [1](verification.md))

## Deprecated

None recorded.

## Removed

- Start no longer lists sample tools on a real machine. They remain in the rehearsal. Volatility is not included: its licence is not a free one. (`defense-tools` · evidence [1](verification.md))

## Security and privacy

- The lock screen never draws open windows, titles or notices. If its process dies the session stays locked and Hyprlock takes over. If it cannot draw within five seconds, Hyprlock starts in its place. (`arrival` · evidence [1](verification.md))
- The compositor writes its messages to a file of the session instead of the console behind the splash. (`arrival` · evidence [1](verification.md))
- Sleep waits up to five seconds for the session to be locked, so the desktop is not left open when the lid closes. (`arrival` · evidence [1](verification.md))
- The journal is counted, not copied: no message, name or address from it reaches the shell. (`defense` · evidence [1](verification.md))
- A program can no longer blind the machine view by putting line breaks in its own name. (`defense` · evidence [1](verification.md))
- Sniffnet captures only for the accounts named in artemis.operators. NixOS alone lets every account do so. (`defense-tools` · evidence [1](verification.md))
- Notices live in memory for the session only. Markup and pictures from senders are not rendered. (`notices` · evidence [1](verification.md))
- The password goes to polkit and is not logged, reported or kept. pkexec stays without setuid, as NixOS 26.11 ships it; run0 and services ask through polkit. (`authority` · evidence [1](verification.md))
- Kept on disk: up to four pins, the doors marked as expected, the last name used at the greeter, and the shell&#x27;s own log with the one before it. Not kept: notices, searches, pictures of windows, passwords. (`privacy` · evidence [1](verification.md), [2](recovery.md))
- Window titles are drawn as plain text everywhere. In Generation 2 a web page could name itself with an image tag, and the rail then fetched that address from outside the browser, your own network included. If you run the Generation 2 preview, upgrade. (`delivery` · evidence [1](verification.md), [2](release.md))

## Performance

- On the desktop the shell uses 9 percent of one core, from 13 to 16. Covered by windows it uses less than 1, from 8 to 11. Same guest, same windows, 2560 x 1600. (`performance` · evidence [1](verification.md))
- Resident memory is 279 to 283 MB, from 274 to 277. (`performance` · evidence [1](verification.md))

## Design and accessibility

- artemis.reducedMotion, or ARTEMIS_REDUCED_MOTION=1, now also stops the turning core, the clock&#x27;s blink, the greeter&#x27;s core and all window animation. Readings continue. (`access` · evidence [1](verification.md))
- The watch, notices, Start, Local Apps and the ring of windows work from the keyboard. The condition is given by a word and by marks as well as by colour. (`access` · evidence [1](verification.md))

## Known limitations

- The watch covers this machine only. The dialogue under AI Simulation is scripted and calls no model. (`defense` · evidence [1](verification.md))
- Intelligence feeds, case management, timelines, sandboxing, memory images and cloud posture have no program yet. (`defense-tools` · evidence [1](verification.md))
- Nmap comes under the Nmap Public Source License. Nixpkgs counts it as free; Fedora does not. It is a separate program and can be left out. (`defense-tools` · evidence [1](verification.md))
- KeePassXC keeps its own neutral dark theme. (`night-apps` · evidence [1](verification.md))
- The colour sheets are night only. A light style chosen in Settings changes part of an application until you put a sheet of your own, or an empty file, in ~/.config/gtk-3.0/gtk.css and ~/.config/gtk-4.0/gtk.css. (`night-apps` · evidence [1](verification.md))
- Screen readers have not been tested. The interface is in English only. (`access` · evidence [1](verification.md))
- The image is ARM64 only, runs from memory and does not install to a disk. (`live-iso` · evidence [1](verification.md))
- Suspend and resume, encrypted disks at the splash, several displays and x86-64 have not been tested. (`recovery` · evidence [1](recovery.md))

## System and packages

Evaluated system packages, not the full dependency closure.

- platform: <code>aarch64-linux</code> → <code>aarch64-linux</code>
- nixos: <code>26.11.2553.58ac2f0e900f</code> → <code>26.11.3221.1fbe61b5b277</code>
- revision: <code>58ac2f0e900fb9d4929b18f4e4c5864aeabeb978</code> → <code>1fbe61b5b2777efca71359c92e61e1a638760997</code>
- stateVersion: <code>26.11</code> → <code>26.11</code>

### Added

- <code>adw-gtk3</code>
  - After: <code>6.5</code> · <code>/nix/store/98xbnihpgxvhm8i31wkb5ifh1pdpbhyl-adw-gtk3-6.5</code>
- <code>amass</code>
  - After: <code>5.1.3</code> · <code>/nix/store/6wc80djb84hnya6ax2cczcqcc70047is-amass-5.1.3</code>
- <code>artemis-baselines.desktop</code>
  - After: <code>unversioned</code> · <code>/nix/store/hj5qxknnp55pdr3a3r5kkv8xajnlnrk6-artemis-baselines.desktop</code>
- <code>artemis-bench</code>
  - After: <code>unversioned</code> · <code>/nix/store/6ffll1znc51knxfqkyq1zpmlfj2010my-artemis-bench</code>
- <code>artemis-content.desktop</code>
  - After: <code>unversioned</code> · <code>/nix/store/6s7ljbvp3av9591jpq2wq0llh9g5z19g-artemis-content.desktop</code>
- <code>artemis-cursors</code>
  - After: <code>unversioned</code> · <code>/nix/store/p1haj897gkisx13w2rvrbx206brg9kmy-artemis-cursors</code>
- <code>artemis-detections.desktop</code>
  - After: <code>unversioned</code> · <code>/nix/store/1gyy6acyk7mwyhwjjnwz058f9jbfy1p9-artemis-detections.desktop</code>
- <code>artemis-disk.desktop</code>
  - After: <code>unversioned</code> · <code>/nix/store/4jhqaxdqw3wg9gkzqh34yqv84i5sfx95-artemis-disk.desktop</code>
- <code>artemis-editor-colours</code>
  - After: <code>unversioned</code> · <code>/nix/store/zm09j2gnam4krp801cxvl5ijdyh4wpa6-artemis-editor-colours</code>
- <code>artemis-endpoints.desktop</code>
  - After: <code>unversioned</code> · <code>/nix/store/63zbbpj878pkkyac1886lvn4rldwzm02-artemis-endpoints.desktop</code>
- <code>artemis-hosts.desktop</code>
  - After: <code>unversioned</code> · <code>/nix/store/ky162d402qnia0fzh7khjl2pbmraycpi-artemis-hosts.desktop</code>
- <code>artemis-hunt.desktop</code>
  - After: <code>unversioned</code> · <code>/nix/store/hmsl7dd59xrilzr6k5xv1r6g9151f8k8-artemis-hunt.desktop</code>
- <code>artemis-lock</code>
  - After: <code>unversioned</code> · <code>/nix/store/gxmgh5wgzs1v89wazb51d6dkmcphvz4c-artemis-lock</code>
- <code>artemis-names.desktop</code>
  - After: <code>unversioned</code> · <code>/nix/store/jp4sfvc9lyanmga8ilcss25ynk2sqi1n-artemis-names.desktop</code>
- <code>artemis-passwords.desktop</code>
  - After: <code>unversioned</code> · <code>/nix/store/x0mk7qrw8pfsv068hm6l3lzlmmvwgg1y-artemis-passwords.desktop</code>
- <code>artemis-protocols.desktop</code>
  - After: <code>unversioned</code> · <code>/nix/store/h1wj5s6cc1c8sxri2f4jywc12fyh7nsj-artemis-protocols.desktop</code>
- <code>artemis-reverse.desktop</code>
  - After: <code>unversioned</code> · <code>/nix/store/vnhzb5mnlsjzpvkndc18kix2wdqyvy1h-artemis-reverse.desktop</code>
- <code>artemis-session</code>
  - After: <code>unversioned</code> · <code>/nix/store/bijd8fzqss1wsf9y3xhnzss69ffa0dgm-artemis-session</code>
- <code>artemis-signals.desktop</code>
  - After: <code>unversioned</code> · <code>/nix/store/qm37hzl4961fnqf4mcy2249a73i3jrzr-artemis-signals.desktop</code>
- <code>artemis-sweep.desktop</code>
  - After: <code>unversioned</code> · <code>/nix/store/6s52qgy0pm674fvmxlm5w5pf2zmanc8r-artemis-sweep.desktop</code>
- <code>artemis-weaknesses.desktop</code>
  - After: <code>unversioned</code> · <code>/nix/store/gkk2py5diw942k7nrghzky4pc1i1k6fj-artemis-weaknesses.desktop</code>
- <code>artemis-webchecks.desktop</code>
  - After: <code>unversioned</code> · <code>/nix/store/fn8dql1hpiwvbb56scwkm4dv4w99imgz-artemis-webchecks.desktop</code>
- <code>chainsaw</code>
  - After: <code>2.18.0</code> · <code>/nix/store/zf89rv8wdn83psrwj9yq1q6h2ll2m3z5-chainsaw-2.18.0</code>
- <code>ffuf</code>
  - After: <code>2.3.0</code> · <code>/nix/store/xrik03mvx4mhypwavf2i3d1cwn105syy-ffuf-2.3.0</code>
- <code>impacket</code>
  - After: <code>0.13.1</code> · <code>/nix/store/808lh3f583901yvv2y259zbzb3h4v3cq-python3.14-impacket-0.13.1</code>
- <code>john</code>
  - After: <code>1.9.0-Jumbo-1-unstable-2026-11-04</code> · <code>/nix/store/8miazwqkazi55lkqh47l5zg8rxxw9dpx-john-1.9.0-Jumbo-1-unstable-2026-11-04</code>
- <code>libnotify</code>
  - After: <code>0.8.9</code> · <code>/nix/store/wcnlklamp9x168sga4jb6vcpiyxhfv0q-libnotify-0.8.9</code>
- <code>lynis</code>
  - After: <code>3.1.7</code> · <code>/nix/store/82lz5nnr1mpig0sxxm38qgvb3cy0aa4h-lynis-3.1.7</code>
- <code>netexec</code>
  - After: <code>1.5.1</code> · <code>/nix/store/1xg091x66d6hihz4siqj9ggkz5likgaj-netexec-1.5.1</code>
- <code>nmap</code>
  - After: <code>7.991</code> · <code>/nix/store/1391kpp3nb5ap00dpsxlj1ps9w0l33nn-nmap-7.991</code>
- <code>nuclei</code>
  - After: <code>3.11.1</code> · <code>/nix/store/p5ipqp87nqhf0lkl37mk324dc6d52sa3-nuclei-3.11.1</code>
- <code>osquery</code>
  - After: <code>5.24.1</code> · <code>/nix/store/b1kxcbdir121fdxca3ynq986y53j3vqk-osquery-5.24.1</code>
- <code>papirus-icon-theme</code>
  - After: <code>20260801</code> · <code>/nix/store/dv009fnrxhyjg0w4sz3az9gdxgny5ddv-papirus-icon-theme-20260801</code>
- <code>plymouth</code>
  - After: <code>26.134.222</code> · <code>/nix/store/hhpkvbmli18gzlg24n2ah0fy8avaq0dc-plymouth-26.134.222</code>
- <code>qt5ct</code>
  - After: <code>1.9</code> · <code>/nix/store/yiz288280z6kgxhqks1qhm456grc4xcq-qt5ct-1.9</code>
- <code>qt6ct</code>
  - After: <code>0.11</code> · <code>/nix/store/6hvihjk1sc6rddlhs3lj55hva8cyf2mc-qt6ct-0.11</code>
- <code>rizin</code>
  - After: <code>0.9.1</code> · <code>/nix/store/4lp3gv9sskd66hx5kvaafb6x9wdl4wgb-rizin-0.9.1</code>
- <code>sigma-cli</code>
  - After: <code>4.0.1</code> · <code>/nix/store/bdvv0ly0ky769v8bwzr90gzqmjpz2h13-sigma-cli-4.0.1</code>
- <code>sleuthkit</code>
  - After: <code>4.15.0</code> · <code>/nix/store/rlayadc4mdlipxqqq23ynwc8a8q9asbb-sleuthkit-4.15.0</code>
- <code>sniffnet</code>
  - After: <code>1.5.1</code> · <code>/nix/store/02w1yfyaxmsfq6qxl379i2zc13sg6q84-sniffnet-1.5.1</code>
- <code>vulnix</code>
  - After: <code>1.12.5</code> · <code>/nix/store/ydy6h2mn2br0br0ha9ahf509rpr850q3-vulnix-1.12.5</code>
- <code>wireshark-qt</code>
  - After: <code>4.6.10</code> · <code>/nix/store/bjsg133qknjzgcggdgnpfq13ffd7qgd0-wireshark-qt-4.6.10</code>
- <code>yara-x</code>
  - After: <code>1.23.0</code> · <code>/nix/store/04scaj7v2ic7n72sxzaqb4i5n1cj7l1l-yara-x-1.23.0</code>

### Updated or rebuilt

- <code>artemis-meetings.desktop</code>
  - Before: <code>unversioned</code> · <code>/nix/store/f0zsbxbi936zg8d6yi67di3ir4zhgfjm-artemis-meetings.desktop</code>
  - After: <code>unversioned</code> · <code>/nix/store/hd5ppc3530mm7l8z8d5aq7pxgbnb8whk-artemis-meetings.desktop</code>
- <code>bash-interactive</code>
  - After: <code>5.3p20</code> · <code>/nix/store/wxr1n8i5v5sk40jmmqryf9p7vn4aw3r3-bash-interactive-5.3p20</code> × 2
- <code>command-not-found</code>
  - Before: <code>unversioned</code> · <code>/nix/store/jj37zgw8b7y4wjhww7x843m6f2gh1slm-command-not-found</code>
  - After: <code>unversioned</code> · <code>/nix/store/aq67h127fnffka8xhnh1mgrz91srryw7-command-not-found</code>
- <code>firefox</code>
  - Before: <code>162.0</code> · <code>/nix/store/a1rgkcd2wgb2iqvzbq87mkg61ddlfccl-firefox-162.0</code>
  - After: <code>162.0.1</code> · <code>/nix/store/mzmha124ywq3xvfs7sjm5j766qh1b27b-firefox-162.0.1</code>
- <code>htop</code>
  - After: <code>3.5.3</code> · <code>/nix/store/ws1wp9smjhvzws1s7clkqpwnkn3dwi16-htop-3.5.3</code>
- <code>hyprbars</code>
  - Before: <code>0.57.0</code> · <code>/nix/store/gg8hipa9wp8wz7qjddrjcqjrdgm5zhzc-hyprbars-0.57.0</code>
  - After: <code>0.57.0</code> · <code>/nix/store/cd1kbr8nrmag0hsxskq5sx9mwi1ipw56-hyprbars-0.57.0</code>
- <code>hyprland</code>
  - Before: <code>0.57.2</code> · <code>/nix/store/vxbidgzvh9rfqyks90bm6k5a8452y78z-hyprland-0.57.2</code> × 2
  - After: <code>0.57.2</code> · <code>/nix/store/sy67immmc5mfz7dhapmnk2l77llxlv49-hyprland-0.57.2</code> × 2
- <code>nautilus</code>
  - Before: <code>51.1</code> · <code>/nix/store/jp7n0638lnpl7fxfq4rk0z5arx70d4sr-nautilus-51.1</code>
  - After: <code>51.1</code> · <code>/nix/store/pc5pdpsjs5fqsn7dk5p1ds7j2zs945fc-nautilus-51.1</code>
- <code>nixos-configuration-reference-manpage</code>
  - Before: <code>unversioned</code> · <code>/nix/store/agw279hjf5mlck708f3gdm1anw8sgj34-nixos-configuration-reference-manpage</code>
  - After: <code>unversioned</code> · <code>/nix/store/dpgwl9n9a6xlxhhdl7mib2dzp8aqiwy1-nixos-configuration-reference-manpage</code>
- <code>nixos-help</code>
  - Before: <code>unversioned</code> · <code>/nix/store/51f57zdn306dsy2byal5s6pbnlyg0cdz-nixos-help</code>
  - After: <code>unversioned</code> · <code>/nix/store/63ksds9sfwgd62i2b3dh57qg1waqrxgl-nixos-help</code>
- <code>nixos-manual-html</code>
  - Before: <code>unversioned</code> · <code>/nix/store/n3sywjc40gdhp353gb3cmyqblj4ma41a-nixos-manual-html</code>
  - After: <code>unversioned</code> · <code>/nix/store/hkzfzijnyancwv7q65095hxgg5f1i5n9-nixos-manual-html</code>
- <code>nixos-version</code>
  - Before: <code>unversioned</code> · <code>/nix/store/w6lb0szan7yynqcivlrz55qkfs63n0y2-nixos-version</code>
  - After: <code>unversioned</code> · <code>/nix/store/304g8bmjnfx9z5cspkhxvyxzdfc3gf91-nixos-version</code>
- <code>papers</code>
  - Before: <code>51.1</code> · <code>/nix/store/giakfm1rsi098v10zhzq9srb6pg64gsy-papers-51.1</code>
  - After: <code>51.1</code> · <code>/nix/store/20w4cs71w44y65r7h19mrdadwzbnyd6f-papers-51.1</code>
- <code>wpa_supplicant</code>
  - Before: <code>2.12</code> · <code>/nix/store/i9mrwjvi19fkw73qj564qmb2gfjxc210-wpa_supplicant-2.12</code>
  - After: <code>2.12</code> · <code>/nix/store/8zcvh3fz0d0zkj4a09rnziqkwpjih4h2-wpa_supplicant-2.12</code>
- <code>xdg-desktop-portal-hyprland</code>
  - Before: <code>1.5.0</code> · <code>/nix/store/ksgbrp1qk99s20kz3bnjaw50sq0h362c-xdg-desktop-portal-hyprland-1.5.0</code>
  - After: <code>1.5.0</code> · <code>/nix/store/kjsyqn1lycwrx887b1d3ixrlr9hy8z9w-xdg-desktop-portal-hyprland-1.5.0</code>

### Removed

None.

## File inventory

Net changes, excluding the generation number and generated changelogs.

### Added (64)

- <code>docs/readme/arrival.png</code>
- <code>docs/readme/watch.png</code>
- <code>generations/3/after-desktop.jpg</code>
- <code>generations/3/after-windows.jpg</code>
- <code>generations/3/base.json</code>
- <code>generations/3/baseline.md</code>
- <code>generations/3/before-desktop.jpg</code>
- <code>generations/3/before-windows.jpg</code>
- <code>generations/3/candidate.json</code>
- <code>generations/3/design.md</code>
- <code>generations/3/handoff.md</code>
- <code>generations/3/live-desktop.png</code>
- <code>generations/3/plan.json</code>
- <code>generations/3/recovery.md</code>
- <code>generations/3/release.md</code>
- <code>generations/3/verification.md</code>
- <code>home/cursor/cursor.py</code>
- <code>home/gtk-3.0/gtk.css</code>
- <code>home/gtk-4.0/gtk.css</code>
- <code>home/gtksourceview-5/artemis.xml</code>
- <code>home/hypr/greeter.lua</code>
- <code>home/hypr/hypridle.conf</code>
- <code>home/hypr/hyprlock.conf</code>
- <code>home/marks/close-symbolic.svg</code>
- <code>home/marks/maximize-symbolic.svg</code>
- <code>home/marks/minimize-symbolic.svg</code>
- <code>home/qt6ct/colors/artemis.conf</code>
- <code>home/qt6ct/qt6ct.conf</code>
- <code>nixos/appearance.nix</code>
- <code>nixos/arrival.nix</code>
- <code>nixos/bench.sh</code>
- <code>nixos/cursor.nix</code>
- <code>nixos/defense.nix</code>
- <code>nixos/splash/artemis.plymouth</code>
- <code>nixos/splash/artemis.script</code>
- <code>nixos/splash/ask.png</code>
- <code>nixos/splash/dot.png</code>
- <code>nixos/splash/field.png</code>
- <code>nixos/splash/light.png</code>
- <code>nixos/splash/line.png</code>
- <code>nixos/splash/mark.png</code>
- <code>nixos/splash/track.png</code>
- <code>nixos/splash/word.png</code>
- <code>scripts/splash.py</code>
- <code>shell/AppMark.qml</code>
- <code>shell/Authority.qml</code>
- <code>shell/Heart.qml</code>
- <code>shell/Level.qml</code>
- <code>shell/Notices.qml</code>
- <code>shell/WatchPanel.qml</code>
- <code>shell/WatchStore.qml</code>
- <code>shell/Work.qml</code>
- <code>shell/greeter.qml</code>
- <code>shell/lock.qml</code>
- <code>shell/world/local.mjs</code>
- <code>shell/world/notices.mjs</code>
- <code>shell/world/work.mjs</code>
- <code>tests/closing.sh</code>
- <code>tests/guest.nix</code>
- <code>tests/model/local.test.mjs</code>
- <code>tests/model/notices.test.mjs</code>
- <code>tests/model/work.test.mjs</code>
- <code>tests/test_collect.py</code>
- <code>tests/test_shipped.py</code>

### Modified (46)

- <code>.github/workflows/check.yml</code>
- <code>.gitignore</code>
- <code>README.md</code>
- <code>docs/live.md</code>
- <code>docs/readme/artemis.gif</code>
- <code>docs/readme/artemis.mp4</code>
- <code>docs/readme/glass.png</code>
- <code>docs/readme/start.png</code>
- <code>docs/readme/windows.png</code>
- <code>docs/status.md</code>
- <code>home/foot/foot.ini</code>
- <code>home/hypr/artemis.lua</code>
- <code>home/hypr/follow-window.sh</code>
- <code>home/hypr/hyprland.lua</code>
- <code>home/hypr/start-shell.sh</code>
- <code>home/hypr/windows.lua</code>
- <code>home/kitty/artemis.bash</code>
- <code>home/kitty/kitty.conf</code>
- <code>nixos/desktop.nix</code>
- <code>nixos/live-notices.txt</code>
- <code>nixos/live.nix</code>
- <code>scripts/get-live.py</code>
- <code>scripts/icons.py</code>
- <code>scripts/shell.sh</code>
- <code>shell/AppLauncher.qml</code>
- <code>shell/CmdButton.qml</code>
- <code>shell/CommandCard.qml</code>
- <code>shell/Core.qml</code>
- <code>shell/Decipher.qml</code>
- <code>shell/Exchange.qml</code>
- <code>shell/Glass.qml</code>
- <code>shell/Header.qml</code>
- <code>shell/Icons.js</code>
- <code>shell/Rail.qml</code>
- <code>shell/RailPreview.qml</code>
- <code>shell/Start.qml</code>
- <code>shell/collect.sh</code>
- <code>shell/shell.qml</code>
- <code>shell/world/machine.mjs</code>
- <code>shell/world/start.mjs</code>
- <code>shell/world/windows.mjs</code>
- <code>tests/iso.nix</code>
- <code>tests/model/launcher.test.mjs</code>
- <code>tests/qt/watch.py</code>
- <code>tests/test_desktop.py</code>
- <code>tests/test_live_download.py</code>

## Commit history

- `e159628dfea7ee38c2c70f95d98ecd34454b1e99` Checkpoint: this machine on watch, open work on the Glass, notices, authority and arrival
- `a33c8f9f0193d4e22b8fe25bc0254d8c719b818f` Redesign windows, desktop, bar and cursor; keep the shell up when windows close
- `904f011c5be64f52488200b789f329f08899163e` Grow the bar, title bars and pointer on a large screen; centre the open work
- `20e445b34af72b7df2cb9683da71059ed8d0559f` Say the volume when it changes, not when the sound system starts
- `cf1562e30ad50702872b3f3c0abb40d7762d976a` One picture from sign-in to lock; Start offers only what opens; cursors drawn from the system
- `74354f3560f4aa4fe95e1dd48d263ecac7c5c347` Keep large windows on the screen, give opened programs the palette, and record Generation 2
- `3c128eced4ba2531a9a80af2035cfe73ef3acc28` Tell silence from an empty answer, hold still when asked, find applications added to a new home
- `1f8a9cb02149e6ae7e93987413772c2e4e02dae9` Bring a window to the front when it is entered
- `d7efac372911cbcdcfa25cf2b7546d7780d4a0ee` Keep the list of windows current while the screen is recorded or shared
- `3ce933d9fd4729a7920fac4e6ef6bbd729297dd8` Say CYBER DEFENSE beside ARTEMIS on the bar of a real machine
- `697f2457645ce58a61ef97e21f19d36a0c16938d` Give nwg-look a title bar: it draws no header of its own
- `a4a04ac95a507ca608cfbca68ce5e8b2105ff223` Keep the machine&#x27;s figures on a full bar 1600 wide; let CYBER DEFENSE go first below 1280
- `e4e8b21086f121fd800d7d49b23e24f5ec4ea025` Checkpoint: Generation 3 front page, film, pictures, live guide and release records
- `5baa09094aefd93f6ae587399a3e4333c9ec6512` Close what the independent review found: markup in titles, sleep before the lock, changed notices, who may capture
- `926c447c6592ef7dd491512f93fd0632af726796` Checks for what programs and pages say; bring the ledger back to what the code does
- `a285e721770cfa46a4b8507439eb07c8ab052285` Keep the machine&#x27;s figures on a full bar when notices are unread; checks that do not depend on open windows
- `2179a65a1be1ecc93362ede44e735da7ad43aa32` Checks: a generated file is not a missing one, a notice is told apart by its title
- `ede2d57146babe45935a1bd2ef9f525f65dad5af` Show the sign-in screen on the front page
- `380a41b0ccb167fcc6e72c22409fe1b1847a3582` Point the live guide and the downloader at the final image
- `417a2a502a0ba4f66a7298ba269437afd71d731e` Record the final live image with no disk and no network
- `2ffa4a3617577d14ce571cacf1d665089c3878ac` Close the Generation 3 record: final suite, live image, independent review
- `ef62175686e7ffa674e7517741bfba108a6dadb8` Record the package list of the final build
