# Generation 2 • ARM64 live preview

Use the [download and boot guide](../../docs/live.md) for `generation-2-live`. The image boots directly into a non-administrative, temporary account. It is not the stable `generation-2` tag, an installer or an upgrade. The Start footer omits Lock and Sign Out on the live medium. Reboot to start over.

The [Nix bundle](verification.md) is for isolated lab use. There is no installer or release stamp. Do not deploy this tree to the operator desktop. The README film and gallery still show Generation 1. See [baseline](baseline.md) for the pinned input and [recovery](recovery.md) before lab testing.

## From the watch to a document

- SIM marks the sample estate, clock and proposals. SYS reads the Glass and reports a gap rather than filling in a sample. The scripted exchange holds a UTC reading and stops when the source goes stale. No provider is contacted.
- Super+A opens Local Apps. Tab changes scope from the catalogue. Select, pin and recall by keyboard or pointer. The shelf contracts as results narrow. The rail gives existing window titles priority. See the [comparison](design.md).
- The reference declared Kitty, Foot and Vim; Super+E and Super+Q both launched Kitty. Keep Q and use E for [Files](https://apps.gnome.org/en/Nautilus/). A graphical browser makes local notes discoverable without remembering a path, at the cost of an additional application, possible recent-file metadata and a larger closure. The application also supports remote locations; no new mount service or remote account is configured here. Use only local test documents. Revert E to Kitty and remove the package declaration together to undo. Keep Super+R as the independent fallback.

Office and System now launch installed software directly. The [application record](apps.md) distinguishes desktop entry dispatch, mapped windows and unverified services. The [candidate manifest](candidate.json) adds 32 package entries to the [reference](base.json) without changing system.stateVersion. Files is 51.1, GPL-3.0-or-later on [this input](https://github.com/NixOS/nixpkgs/blob/58ac2f0e900fb9d4929b18f4e4c5864aeabeb978/pkgs/by-name/na/nautilus/package.nix). Check GTK portal and colour preferences, drafts, existing user overrides, service integration and recovery before adopting. The lab bundle is not an installed OS upgrade.
