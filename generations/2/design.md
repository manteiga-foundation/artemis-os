# A desktop that gets out of the way

The operator's words on 22 December: the title bar and the blurred shadow looked terrible; the desktop had too many elements and little use; the top bar and the pointer were too small.

| Before | Now | Why |
| --- | --- | --- |
| 36-unit blue bar, coloured marks, a second header under it in GTK applications | 30-unit bar on the window's own ground, three grey marks, one header a window | The bar belongs to the window, not to the desktop |
| Two-unit gradient edge, blue shadow and glow | One-unit edge, black shadow falling 10 units | Depth without light on the work |
| Two wings of figures, bezel, honeycomb, three modes | Open windows, one sentence, one row | The figures repeated the header and Start. They are one press away in Machine |
| Bar 30 units, up to eight readouts | Bar 44 units, flush with the screen: Start, condition, controls, clock | Fewer things, each large enough to press. The corner itself opens Start |
| Adwaita pointer, 24 units | A folded arrow drawn for this desktop, 32 units, 40 on a large screen | One shape language, legible on night and on white |
| Start listed 21 defense tools, 10 of them plans | Start lists what opens | A menu is not a roadmap |

**Returning to work.** Three returns were considered: names on the rail (Generation 1), live pictures along the rail, and windows around the core. The third was built. It keeps each window recognisable and needs no pointing. The rail remains. This was not a side-by-side trial with recordings; the operator's review decides.

**One picture.** The greeter, the desktop and the lock place the core with the same arithmetic, so it does not move between them.

---

# Earlier study: keep the centre in sight

[Restart confirmation](confirm.png) at 1440 × 900, full shell with a private fixture and dry session actions. The action name remains at the left beside the Escape instruction while the selected button changes to Confirm. Gold is confined to that button in the footer. The capture contains 255 near-gold pixels in the footer region (RGB distance below 32 from the console gold, summed over channels).

**ARM follow-up:** [Office](office.png), [System](system.png), [Calculator search](search.png). These are 1600 × 1000 captures of the actual candidate Quickshell shell under isolated headless Sway, with software OpenGL, a fixture identity and no network. The sample shift and AI dialogue remain simulated. The right wing now preserves eight stable shortcuts and exposes All. The search panel folds above the centre. These are not the release gallery or proof of Hyprland login.

Find the editor during a watch, then return to the Glass. Give the keyboard a steady starting point. Let the search get out of the way as the question narrows.

[1280 × 800](lookup-1280.jpg) · [1440 × 900](lookup-1440.jpg) · [Motion study: A, B, C](lookup.mp4)

These are Qt studies, **not a recording of a booted candidate**. Each uses the same published Generation 1 Glass still, with the matching QML header and interactive menu above it. The background readings and rail are static. The application entries are synthetic, the launch signal is intercepted and the software renderer omits shader glows, including the vertical lettering. Inspect on the guest before judging light, motion speed or legibility. The 78-frame H.264 comparison plays at 12 fps; it does not measure latency. The three rows show calm, developing and containing, all simulated, not real confirmations.

- A: original Start has strong groups and identity but `editor` leads to a fictional tool. The 800 × 620 panel covers 48.4% at 1280.
- B: the local shelf keeps the top edge, moves pins above results and removes fictional proposals from the search. Cool marks denote shortcuts; a white edge and heavier face hold selection independently of hover. A four-app shelf takes 34.7%; a single result takes 24.5%. The lower edge retreats to reveal the hologram and its reply. White on the sampled selected fill (10,31,100) is 15.1:1; mist on night is 10.5:1. These are solid-fill ratios, not antialiased glyph measurements.
- C: [Orbit](Orbit.qml) puts a single choice on the Glass axis and lets adjacent tools move into focus by pointer or arrow key. At 19.0% coverage its outline is smallest, but it hides the most valuable part of the Glass and makes neighbouring tools harder to compare.

**Recommendation: B**, implemented only on this branch. Use Super+A or Tab; Tab returns to the catalogue and Super+R remains independent. For the fixed-height shelf use the launcher checkpoint 5483e51 in a separate export. No maintainer selection is assumed. Before adoption compare compositor focus, long names, real icons, compact halo, panel resizing and GPU cost. Film the strongest real interaction only after that comparison and a privacy review; do not reuse this study as the gallery.

Reproduce with `uv run --no-project --with PySide6-Essentials==6.12.1 python generations/2/compare.py NEW_DIRECTORY`. The probe asserts all 18 lookups and the spatial pointer path. It caught a Qt-only equal-rank sort permutation (Text Editor appeared before Calculator); stable partition restored the original order. Whole-scene capture avoids stale software backing pixels; check the exposed region against the closed background. `tests/qt/launcher.py` checks that the keyboard guide stays inside the shortened panel; this supersedes the earlier fixed-height coordinates in launcher.md.
