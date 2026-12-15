# Recovery • partial rehearsal

The [live preview](../../docs/live.md) runs from optical media with a volatile home. Power off and detach the ISO to leave it. There is no on-disk installer or migration. The separately requested desktop update preserved the prior system profile, a VM snapshot and the original desktop files; no rollback is implied by retaining them.

Generation 1 has no pin file. Generation 2 stores an explicit ID list under the Qt config location (`$XDG_CONFIG_HOME/artemis/pins.ini`, normally `~/.config/artemis/pins.ini` on Linux). The desktop source and Nix bundle must never include that directory. A missing app is hidden, not executed; restoring a file never automatically starts its apps. Unpin removes the selected ID. With the shell stopped, restore the previous private file, or move it aside for a clean start. Check ownership and permissions. No change to stateVersion.

`uv run --no-project --with PySide6-Essentials==6.12.1 python tests/qt/launcher.py`: in a temporary directory, pin the editor, inspect the INI for the exact ID and absence of the search word and the unrelated app, restart, launch by rail, unpin and verify the ID has gone. Restore original bytes and create a third Qt engine. One pin returns, no launch until Ctrl+1. The test first failed on a retained query and later on absent keyboard recall; both now pass. Local mode also omits the query from shell IPC. This does not protect raw captures, application drafts, sample searches or host details in the lab's diagnostic report. Do not publish them.

## Guest rehearsal still required

1. Use only an independently verified disposable guest. Take a powered-off snapshot. Record the previous bootable profile, trusted input and test fixture hashes. Keep an independent private copy of Hyprland, terminal and shell settings, pins, application data and the offline document, including permissions. Check the guest boot menu and restoration media first.
2. Run the untouched reference, then install only on the guest using its own hardware and accounts. Never apply the label-based build profile to an existing disk. Test interrupted installation and upgrade from a separate clone; preserve the prior boot entry and its closure.
3. Boot the prior generation. Restore the matching desktop and mutable data separately while logged out. Compare hashes, log in, reopen the note, check fonts, launch keys and window return. Restore the snapshot on any mismatch. Record boot IDs, measurements and recovery results after sanitization. Stop promotion until both recovery paths pass.
