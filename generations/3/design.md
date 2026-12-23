# A desktop that gets out of the way

The maintainer's words on 22 December: the title bar and the blurred shadow looked terrible; the desktop had too many elements and little use; the top bar and the pointer were too small, and the pointer was the default one. On 23 December: keep CYBER DEFENSE on the bar.

## The desktop

| Generation 2 | Generation 3 |
| --- | --- |
| ![Generation 2: a curved display with two wings of small figures around a scripted conversation.](before-desktop.jpg) | ![Generation 3: four open windows around the core, one sentence and a row of applications.](after-desktop.jpg) |

## Windows

| Generation 2 | Generation 3 |
| --- | --- |
| ![Generation 2: thick blue title bars, a second header under them and a blue glow.](before-windows.jpg) | ![Generation 3: one slim bar a window on its own ground, a hairline edge and a neutral shadow.](after-windows.jpg) |

Both pairs were taken on the same guest with the same four windows open, at 2560 x 1600 and a scale of 1.6. For the first of each pair the shell and the compositor files of `38f86e7` were laid over the new system; the applications' night palette and the pointer are the new ones in both.

## What changed and why

| Before | Now | Why |
| --- | --- | --- |
| 36-unit blue bar, coloured marks, a second header under it in GTK applications | 30-unit bar on the window's own ground, three grey marks, one header a window | The bar belongs to the window, not to the desktop |
| Two-unit gradient edge, blue shadow and glow | One-unit edge, black shadow falling 10 units | Depth without light on the work |
| Two wings of figures, bezel, honeycomb, three modes | Open windows, one sentence, one row | The figures repeated the header and Start. They are one press away in Machine |
| Bar 30 units, up to eight readouts | Bar 44 units, flush with the screen: Start with ARTEMIS and CYBER DEFENSE, the condition, controls, clock | Fewer things, each large enough to press. The corner itself opens Start |
| Adwaita pointer, 24 units | A folded arrow drawn for this desktop, 32 units, 40 on a large screen | One shape language, legible on night and on white |
| Start listed 21 defense tools, 10 of them plans | Start lists what opens | A menu is not a roadmap |

**What survives.** The night palette, Titillium Web and JetBrains Mono, chamfered or square corners, gold only for what needs the operator, red only for a confirmed incident, purple for Artemis. The core is still the centre of the picture. Super+G still means "show me the machine, then give me back my work".

**One picture.** The greeter, an empty desktop and the lock place the core with the same arithmetic. With windows open it rises a little to make room for them. The boot splash shows the mark, not the core.

## Returning to work

Three returns were considered: names on the rail (Generations 1 and 2), live pictures along the rail, and windows around the core. The third was built, because it keeps each window recognisable and needs no pointing. The rail remains, with its names and previews.

This was a choice made in the design, not a trial of three working versions side by side. The film shows the one that was built. The maintainer saw it on their own machine before asking for its release.

**What it costs.** On the desktop the shell uses 9 percent of one core, against 13 to 16 before. Under windows it rests. Memory rises by about 6 MB. See [baseline](baseline.md).

**To undo it.** Open Machine for the detailed view, or go back one NixOS generation; the desktop's files follow. See [recovery](recovery.md).

## Smaller studies

- **CYBER DEFENSE.** An early version of the shorter bar left the words out on a real machine. They returned at the maintainer's request. Beside them the bar still fits a layout 1,280 pixels wide without giving anything up.
- **Seven windows.** At most seven stand around the core. The count under the front one says how many there are in all.
- **The lock.** It draws nothing of the session, not even blurred: a lock should not show the shape of the work behind it. A check holds the source to that.

## The gallery

The film follows one journey: four windows, the desktop, two turns of the ring, into a window, the watch, and back. It was chosen over the core alone because it shows what the desktop is for. The stills show the ring, the windows, the watch, Start and the sign-in screen. All were taken on a disposable guest with a throwaway account and example files, and the film was reviewed for private data in contact sheets.

## Awaiting judgment

The size of the bar and the pointer on small screens, the wording of the sentence, and whether the detailed view should keep the curved display of the earlier generations.
