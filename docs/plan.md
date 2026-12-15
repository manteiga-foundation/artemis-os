# Artemis Cyber Defense: design plan

A desktop operating system for cyber defense, designed the way the Artemis console was: the
interface first, on emulated data, driven to a finished state; the functionality attaches later
to shapes that already exist. This plan divides the work into parts. Each part gets its own
brief, the maintainer's questions answered, candidates rendered in context and picked, then the
build with tests. One part at a time, in order, so each gets the effort it deserves.

Status: Parts 1 (the header), 2 (Start) and 3 (the Glass) are built (2026-12-13; what was picked
and what was left out is in `docs/status.md`). The Glass now shows the real machine; the header
and Start still show the emulated estate. Later parts are outlined and get their own detailed
plan when their turn comes.

## 1. What the system is

The operator defends an estate (hosts, identities, networks, cloud accounts) together with
Artemis, the integrated AI. The desktop is not a wallpaper with a taskbar: it is the instrument.
At rest it shows the state of the estate; when something happens it shows what, where, and what
can be done; applications open over it when deeper work needs them.

Screen, back to front:

1. The Glass: the desktop itself, a living holographic dashboard of the estate (the maintainer's
   direction). A three-dimensional picture of the estate in the centre, instruments around it,
   a bezel holding them. It rests (stills, lowers its frame rate) when windows cover it.
2. Windows: applications, including the Artemis console as an application.
3. Shell surfaces: the header (top), the command card (autohide, bottom right), Artemis's
   presence, alerts, the Start panel.
4. Overlays: lock screen, greeter, and a full takeover reserved for a confirmed critical event.

## 2. Lineage: what we carry from our own work

- Artemis console: the vocabulary discipline (views, lenses, layers, the command card), Player
  Two (Artemis as a co-operator who marks the same surfaces the operator uses, in her own
  colour), Arwes frames and motion (assemble, decipher, flicker), per-view palettes, sounds by
  action, and the method: emulate, test, render candidates, the maintainer picks.
- The QRL glass (the head of /metrics): the curved bezel; a central hologram with nodes as
  diamonds and callouts on leader lines (a name, then two lines of microcopy such as "READY //
  SCORE 93"); slanted label tabs ("QRL // METRICS"); the date stamp "10 DEC // 23:41 UTC"; a
  legend whose chips filter the hologram; "new since I last looked"; one palette module as the
  only place that names a colour.
- The QRL report voice: states named in the reader's words (Exposed, At risk), never letter
  grades and never alarmism; always one next step.
- Spike 002 (this repository): the header and card already run natively in Quickshell, within a
  few levels per pixel of the console.

## 3. Principles, from The New Media Reader

The Reader (Wardrip-Fruin and Montfort, MIT Press, 2003) collects the writing that invented the
interactive medium. Each principle below names its source and what it means on this screen.

1. Symbiosis, not automation. Licklider, "Man-Computer Symbiosis" (1960): people set goals, frame
   hypotheses, choose criteria and evaluate; the machine does the routine work that prepares
   the decision. Artemis prepares, proposes and does routine work; decisions with consequences
   stay the operator's and are shown as the operator's.
2. Limits of delegation. Weizenbaum, Computer Power and Human Reason (1976): judgment is not
   calculation. Destructive or irreversible actions are never taken by Artemis alone; she can
   prepare and simulate them.
3. Trails. Bush, "As We May Think" (1945): the memex links records by association into trails
   that can be kept and passed on. Every investigation is a trail: each step, query and finding
   linked to its evidence, replayable, handed over at shift change.
4. Views of one structure. Engelbart, Augmenting Human Intellect (1962) and the 1968 research
   centre paper: the same material seen through many views, under the user's control. One
   estate model; every surface is a view or lens on it; every number opens the view that
   explains it.
5. Direct manipulation. Shneiderman (1983): the objects stay visible, actions are pointing rather
   than syntax, and operations are rapid, incremental and reversible, their effect visible at
   once. Containment is previewed on the glass (what it cuts off) before it is committed, with
   a window to undo.
6. Plans are resources. Suchman, Plans and Situated Actions (1987): a plan guides action but the
   situation decides. Playbooks appear as checklists the operator and Artemis adapt, never as
   wizards that force a path; Artemis shows what she believes the situation is so it can be
   corrected.
7. Design for breakdown. Winograd and Flores, Understanding Computers and Cognition (1986): a tool
   becomes visible when it breaks, and work is coordinated through requests and promises.
   Sensor gaps and failed actions are shown plainly; what Artemis was asked and what she
   committed to are kept in a ledger with their states.
8. Pointing and speaking. Bolt, "Put-That-There" (1980): voice and gesture together. "Isolate
   that" while pointing at a node is a complete command.
9. A responsive environment. Krueger, "Responsive Environments" (1977): the space answers the
   person in it. The desktop is quiet when nothing needs the operator and gathers itself around
   what does.
10. Four kinds of information traffic. Bordewijk and van Kaam (1986): allocution (a centre
    broadcasts), conversation (two parties exchange), consultation (one asks a store),
    registration (a centre gathers from many). Each surface has one: alerts are allocution,
    Artemis is conversation, search is consultation, telemetry on the glass is registration.
    Mixing them is what makes consoles noisy.
11. Forking paths. Borges, "The Garden of Forking Paths" (1941): time branches. An incident's
    hypotheses are branches of its timeline, kept side by side until evidence closes them.
12. Time drawn as space. McCloud, "Time Frames" (1993): panels turn time into space, and the gap
    between panels is the reader's inference. The incident timeline is drawn as panels; what
    happened between them is marked as inferred.
13. Capture. Agre, "Surveillance and Capture" (1994): a system that records activity reshapes it.
    The system records the operator's own actions for the record, shows that record to them,
    and masks the defended people's personal data by default.
14. Theatre. Laurel, Computers as Theatre (1991): action comes first; character, language, pattern
    and spectacle serve it. The hologram moves only when the estate changes; motion and sound
    encode state; Artemis is a character with a consistent voice.
15. Cardboard first. Ehn and Kyng, "Cardboard Computers" (1991): working mock-ups before
    machinery, built with the people who will use them. This plan's method.

Janet Murray, who opens the Reader, names four properties of the digital medium (in Hamlet on
the Holodeck): procedural, participatory, spatial, encyclopedic. The system is all four: its
processes are visible as they run, the operator acts within it, the estate is a space to move
through, and it holds what is known about the estate.

## 4. The emulated world

Every part draws from one deterministic world, as the console's emulated network fed every
console surface:

- Estate: a neutral fixture organisation (`estate.example`): about 400 assets (servers,
  workstations, identities, services, cloud accounts, sensors) with owners, exposure and
  criticality.
- Scenarios on a clock: quiet day; an exposed service found; phishing to credential theft to
  lateral movement; a ransomware precursor; benign noise. The player runs live, faster, paused
  or scrubbed, so each surface can be rendered at the same moments (calm, developing,
  containing) for candidates and tests.
- Artemis's emulated behaviour: what she watches, the leads she follows, her proposals, her
  commitments.
- Shape: plain ECMAScript modules (`.mjs`) that QML imports directly and that Bun tests on the
  Mac, so models are tested without the desktop and rendered by it unchanged.

Proposed vocabulary (fixed after the maintainer's review, then kept): Estate, Asset, Signal (raw
telemetry), Detection (a signal judged suspicious), Case (an incident under work), Trail,
Posture, Condition (the estate's current state word), Containment, Playbook, Commitment,
Watch (a shift), Operator, Artemis.

## 5. How each part is worked

1. Brief: what the part is, what it shows, its emulated data, its states.
2. The maintainer's questions answered (listed in each part's plan).
3. Candidates rendered in context on the VM, at the scenario's three moments, as a contact sheet;
   the maintainer picks.
4. RED: tests first: model tests in Bun; desktop checks over SSH (surfaces mapped, geometry,
   pixels, input through a virtual pointer).
5. GREEN: build on emulated data; screenshots confirmed by measurement; docs and one commit per
   slice.

## 6. The parts

| Part | Surface | In one line |
|---|---|---|
| 1 | Header | The instrument strip: Start, condition, readouts, pulse, Artemis, watch, clock |
| 2 | Start | The panel the Start button opens: modes, applications, search, a line to Artemis |
| 3 | The Glass | The desktop as a living holographic dashboard of the estate |
| 4 | Artemis | Her presence: proposals, marks on the glass, voice, the commitments ledger |
| 5 | Command card | Defense commands by context (isolate, trace, hunt, contain), denser glass |
| 6 | Alerts | Detections arriving: one severity grammar, a triage queue, the critical takeover |
| 7 | Case | The incident workspace: timeline panels, trail, forking hypotheses, evidence in place |
| 8 | Windows | Chamfered title bars, mouse handling, minimise to the dock |
| 9 | Applications | GTK and Qt colours, terminal, browser, the console as an application |
| 10 | Arrival | Lock screen, greeter, boot splash, the installable image |
| 11 | Sound and motion | Bleeps by action, ambient states, the three-step text cursor |

Order rationale: the header is the smallest complete instrument and fixes the language (words,
readouts, Artemis's states) every later part reuses; Start completes the header's main action;
the Glass is the largest part and benefits from both; Artemis and alerts then live on it.

## 7. Part 1: the header (detailed)

Outcome (2026-12-13): the maintainer picked Start A, ladder A and readout set A, took the PANELS
switch out of the header and asked for the network in SYS. The text below is the plan as it was
proposed; `docs/status.md` describes the header as built, and the branch `header-candidates`
keeps every candidate.

### What changes

Today the header is the console's: brand, view badge, FPS, CPU, ARTEMIS, MEM, LINKS, NODES, a
frame-rate graph, SIM SETTLED, PANELS, settings, sound, clock. Those are a web console's
readouts. On this system the header is the estate's instrument strip, read in one glance:

| Zone | Today | Proposed |
|---|---|---|
| A. Start | Logo, ARTEMIS, CYBER DEFENSE badge | One button: the mark, ARTEMIS, CYBER DEFENSE. Opens Start (Part 2; a framed placeholder panel in Part 1). Super key opens it too. |
| B. Condition | (none) | The estate's state as one word on a ladder, coloured, deciphering to a new word when it changes. |
| C. Readouts | FPS, CPU, ARTEMIS, MEM, LINKS, NODES | Four to six defense readouts, each a door to the view that explains it (inert in Part 1). |
| D. Pulse | Frame-rate graph | Signals per minute over the last hour, detections as gold ticks on the line, Artemis's own work as amber ticks. |
| E. Artemis | (none) | Her presence: a purple mark, her state word, the number of proposals waiting for the operator. |
| F. Watch | SIM SETTLED | The watch: who is on and for how long, or sensor health (412/415 reporting). |
| G. System | PANELS, settings, sound | PANELS (the card's switch), network state (including an isolated mode), sound, settings, and a SYS cell that unfolds CPU, memory and network on hover. |
| H. Time | 18:41 | The glass's stamp: "13 DEC // 18:41 UTC", local time beneath or on hover. |

### Candidates (rendered for the pick)

- Condition ladders, five words each: A. CALM, WATCH, ALERT, ENGAGED, CONTAINING; B. CLEAR,
  GUARDED, ELEVATED, ACTIVE, CRITICAL; C. a numbered level (5 to 1) with the word beside it.
- Readout sets: A. CASES (open), DETECTIONS (24 h), EXPOSURE (internet-facing weaknesses),
  COVERAGE (assets reporting); B. A plus IDENTITIES AT RISK and TIME TO CONTAIN (median);
  C. the operator's day: WAITING ON YOU, MY CASES, DUE TODAY, NEW SINCE LAST WATCH.
- Start button forms: A. the current mark and words as one chamfered button; B. the glass's
  slanted tab "ARTEMIS // CYBER DEFENSE"; C. the mark alone, the words shown on hover.
- Artemis's state words: WATCHING, HUNTING, THINKING, ACTING, WAITING ON YOU (n).

Each candidate is rendered in the header on the VM at three moments of the scenario (calm,
incident developing, containing), so the pick is made on how it reads when it matters.

### Emulated data

A header model derived from the world (section 4): condition, readouts, the pulse series with
its ticks, Artemis's state and proposals, the watch, sensor health. A slice of the estate and
one scenario (phishing to lateral movement) are enough for Part 1; later parts extend the same
world.

### Behaviour and motion

- Assemble on load (as today). When the condition changes: the word deciphers to the new one,
  the header's line colour shifts toward the condition's colour, one soft sound.
- The pulse scrolls once per minute; a new detection lands as a tick with a short glow.
- The Artemis mark breathes while she works and holds still while she waits on the operator.
- Every state is also in words, never in colour alone. Each cell takes keyboard focus.
- Widths: the header is checked at 1280, 1845 (the VM today) and 2560 logical pixels; cells give
  way in a defined order (SYS folds first, then the pulse narrows, then readout labels shorten).

### Tests (written first)

- Model (Bun): condition derives from the scenario at each moment; readouts count what the
  world holds; pulse ticks fall where detections happened.
- Desktop (SSH): Start opens and closes its placeholder (layer mapped and unmapped) by pointer
  and by Super; the condition word and its colour follow the scenario clock (pixels sampled on
  the word); the Artemis cell shows the waiting count; nothing overflows at the three widths.

### Questions for the maintainer before the candidates

1. Is Quickshell confirmed as the shell technology? Part 1 moves spike 002 into `shell/` and
   builds there.
2. Fonts: the console's Titillium Web and JetBrains Mono, or the Montserrat and Fira Code that
   this repository's AGENTS.md names?
3. Clock: UTC first (the defense convention), local first, or both?
4. Keep machine figures (CPU, memory) visible, fold them into SYS, or drop them?
5. Does Artemis live in the header (zone E), or only in her own surface (Part 4)?
6. Anything in the current header to keep exactly as it is?

### Done when

The maintainer has picked the ladder, the readout set and the Start form from rendered
candidates; the header runs on the emulated world at the three moments; the tests above pass;
screenshots and docs/status.md are updated; one commit per slice.

## 8. Later parts (outlines)

### Part 2: Start

Outcome (2026-12-13): built on the maintainer's direction, which replaced the outline below: a
usual panel with a vertical band reading ARTEMIS OS, the tools in groups (defense, offense,
office, system) with icons and a hue for each group, search across tools, the estate and the
cases, a line to Artemis, her suggestions for the moment. The modes (Watch, Hunt, Case, Review)
were not built. `docs/status.md` describes it as built.

Opens from the header's Start button. Modes (Watch, Hunt, Case, Review), applications, a search
that is consultation (assets, cases, trails), and a line to Artemis (conversation). The last
trails and the cases waiting on the operator. Questions: what the modes are, whether Start is a
panel or a full-screen layer over the glass.

### Part 3: the Glass

Outcome (2026-12-13): built twice. The spike chose Qt Quick 3D inside the shell (a web layer
cost five times the processor and memory). The first Glass drew the emulated estate as below;
on review the maintainer turned it to the computer itself, on its real figures, in the Quantum
Ready Labs glass's curved form: a hologram of the machine in the middle, what it is doing in one
wing, applications and actions in the other. That is what main carries (`docs/status.md`); the
estate's Glass is on the branch `glass-estate`, for when the estate's data is real.

The desktop as a living holographic dashboard (the maintainer's direction), the QRL glass grown
into a whole screen: the estate as a hologram in the centre (assets as nodes, criticality as
height, exposure as glow, live traffic as moving light), instruments in the bezel (posture over
time, detections by kind, coverage, cases by stage), callouts for what matters now, a legend
that filters, "new since your last watch", time scrubbing back through the day. Artemis's marks
in amber on the same hologram. Opens with a spike: the QRL glass (three.js) as a background web
layer against a native Qt Quick 3D port, measured on the VM's GPU, because the centrepiece
carries the most rendering cost. Rests when windows cover it.

### Part 4: Artemis

Her presence across the shell rather than a chat window: proposals drawn as ghosted actions on
the glass that the operator accepts or declines (direct manipulation, symbiosis), her trail and
reticle in amber, her words in a panel when asked, voice with pointing (Put-That-There), the
commitments ledger (asked, promised, done, overdue). Her colours stay the console's: purple for
her, amber for her marks, red only for a confirmed hostile.

### Part 5: Command card

The card's commands become defense commands for the current context (an asset selected, a case
open): isolate, trace, hunt, contain, collect, hand to Artemis. Containment previews its reach
on the glass before commit. Denser glass over windows (about 97%, as the console's panels over
a page). Keyboard letters kept.

### Part 6: Alerts

One severity grammar for every surface; detections arrive as allocution (a quiet entry, not a
modal); a triage queue; the full takeover only for a confirmed critical event; nothing that
interrupts typing.

### Part 7: Case

The incident workspace: the timeline as panels with inferred gaps marked, the trail of every
step, hypotheses as branches kept until evidence closes them, evidence shown in place and always
linked to its source record, the hand-over summary for the next watch.

### Part 8: Windows

Built (2026-12-13, ahead of Parts 4 to 7 at the maintainer's ask; `docs/status.md`): a title
bar on every window with minimise, maximise and close (the hyprbars plugin, styled; spike 004),
moved by its bar and resized from its edges, two presses to maximise; minimise as a workspace
nobody looks at; and the rail along the bottom, every window by the workspace it is on, each
shown live when pointed at, with the key that parts the windows to show the Glass. Open: the
cut corner on a window's frame (a plugin of our own), floating by default, the rail's form.

### Part 9: Applications

GTK and Qt themes in the palette (Firefox and the GNOME applications are light today), the
terminal, the browser, and the Artemis console as an application on the desktop.

### Part 10: Arrival

Lock screen, greeter, boot splash and boot menu in the same language; then the flake and the
installable image.

### Part 11: Sound and motion

The bleep set by action (the console's soft family as the target voice), ambient states by
condition, the three-step text cursor (to be shown by the maintainer first), a motion grammar
shared by every part.
