# Build the next generation

This is the standing work order for an AI coding agent given the Artemis OS repository and the prompt **Build the next generation**. It also applies to equivalent wording in other languages. The deliverable is a working, tested Artemis OS release candidate. Do not stop at a roadmap, a version bump, a package list or a model evaluation. You are the builder, not the AI on watch. Build the product; do not replace the operator.

## Start or resume

From a trusted checkout with full Git history and release tags, Python 3.9+ and Git, run:

```sh
python3 genome/next.py start
```

Change to the absolute `workspace` in the JSON. Do all work there. It is a sibling worktree on `generation/<number>`, not a sandbox or a second OS. Artemis OS begins at **Generation 1**. The committed `GENERATION` on main sets the baseline. The first full build targets **Generation 2**, with a ledger in `generations/2/plan.json`. Retries, small fixes, model swaps, Git tags, NixOS generations and the genome schema version never advance this number. Repeating the prompt resumes the existing candidate. Never start a second writer on that branch.

The base is the committed HEAD, not uncommitted work. A local candidate takes precedence over the local `origin/generation/<target>` tracking ref; `start` never fetches. On a different machine first obtain the trusted candidate branch, history and tags, and check for newer remote checkpoints before continuing. If `sourceDirty` is true, inspect what is excluded; never stash, copy or discard another person's work. If `sourceDiverged` is true, inspect new source commits against `base` and reconcile deliberately before release. Do not restart the plan. If the original worktree disappeared, recover the candidate branch and its committed ledger. An agent without Git or file access cannot execute this mandate; state the missing prerequisite.

Read every file in `read`, the ledger in `plan`, previous `generations/*/handoff.md`, recent Git history, and the actual code named in `inventory`. Read Spanish as well as English. Use `python3 genome/genome.py context` for the compact identity, not as a substitute for the repository. The ten runtime-model questions are **not** the build. The constitution is a draft: preserve the stated intent; do not ratify it or ease the criteria to pass. Record possible amendments separately.

## Discover what exists

1. Reconstruct the operator's journey from login through a change of watch. Compare the current build, docs, design candidates, outstanding work and earlier rejected alternatives. Distinguish **observed / declared / simulated / proposed / unknown**. Source and repeatable measurements take precedence over stale roadmap entries. At the founding baseline the Glass reads the machine, the conversation is scripted and Start's catalogue is not proof of installation. Recheck every generation.
2. Inventory the actual target architecture, boot environment, persistent state, active NixOS generation, nixpkgs revision, packages, apps, services and shell. Compare configured, installed and launchable. Use only authorized lab data. Record gaps instead of inventing versions. Capture baseline tests, screenshots and timings before changing the product.
3. Use current official NixOS migration notes and upstream release notes for supported targets. Record dated sources, compatibility, licensing, support horizons and measured costs. Verify what is available for the target architecture. Prefer a supported coherent stack over the newest individual package. If network access is unavailable, continue local work and mark freshness unverified.

## Make the plan operational

`generations/<target>/plan.json` is the durable queue. The starting areas in `genome/campaign.json` are a floor, not a feature list or a ceiling. For each, record a concrete `finding` with source, `action` with affected files and user benefit, and observable `acceptance` before implementing. Include trade-offs, migration and recovery in the plan or linked notes. Add smaller rows for discoveries: unique lowercase `id`, `goal`, the three fields above, `depends` (IDs), `status`, `evidence` (relative file names under the generation folder), and `next`. Keep the original IDs. Order by dependency, operator impact, risk and effort. Commit the plan, then immediately start implementation.

- Build the OS and application changes, not just their menu entries. Test the path from install through first launch, theme, search, pin, reopen and uninstall. Test existing preferences across upgrades. Do not install a tool just because it appears in a mockup.
- Use the whole design plan. Improve the desktop as a single instrument, including installation, recovery, accessibility, reliability, energy use, information hierarchy and transitions. Seek improvements nobody specified. Preserve the meaning of the Glass and the operator's control. A decision to keep something requires comparative evidence, not inertia.
- If a task is blocked, put the precise missing dependency and next action in `next`, mark `blocked`, then continue independent work. Do not invent a solution that needs new authority. No silent omissions. Bound the campaign by documented acceptance criteria; carry genuinely new nonessential ideas into the successor handoff.

## Make Artemis more beautiful in every generation

Preserve the identity. Challenge the implementation. Surpass the previous generation.

Treat aesthetic evolution as its own design assignment, even when the usability tests pass. Walk from boot and login through the Glass, application launch, focused work, an interruption and the return to work. Look for an opportunity in composition, typography, light, depth, motion, sound or the interaction itself. Choose one and state what the operator should see or feel differently.

Render three versions of the same journey in context: the current design, a careful refinement and an original alternative that questions the existing form. For example, test whether returning to a task directly through the Glass feels more natural than finding its window on the rail. Make the alternatives usable enough to judge the interaction, not just the still image. Retain the intent behind earlier decisions, not their exact pixels.

Compare matched scenes and scales. Use short recordings for motion. Check focus, readability, keyboard access, reduced motion, semantic colour and performance. Measurements catch regressions; they do not decide beauty. If neither proposal improves the experience, keep the stronger original and iterate elsewhere. Implement the strongest improvement reversibly in the candidate. Keep the alternatives for the maintainer's choice before adoption.

## Work for as many sessions as necessary

```sh
python3 genome/next.py status
```

Choose `next`, respecting dependencies once planning is complete. Set `active`. Reproduce the gap with a failing test, implement the smallest coherent change, verify, improve and document. Capture commands, outcomes, relevant excerpts, before/after comparisons and the reason for the decision in local evidence files. Use sanitized fixtures and keep private state out of Git and Nix. Update the ledger, `docs/status.md` and, when user-visible, the README. Mark `done` only with evidence and completed dependencies. Commit one coherent slice at a time, then run `status` and continue. A commit is a checkpoint, not a stopping condition.

Before a context reset, time limit or handoff, record the exact next test, failed attempts, pending experiments and artifact locations. Preserve unfinished work on the candidate branch as clearly marked checkpoints. On resumption, inspect `git status`, the last commits and ledger; verify the last result before moving on. A missing ledger is a recovery problem, not permission to overwrite work. The host agent must supply execution time, tools and any restart policy. The repository starts no daemon and cannot keep a terminated model running. Reissue the same prompt to continue.

## Build and verify in isolation

The normal development commands target the maintainer's VM. **Do not run live deployment or desktop tests against that VM as part of a generation.** Use a disposable, operator-approved target, with isolated SSH configuration for the project's `nixos-vm` alias, no real user profiles or private data, and snapshots before changes. Verify the target independently before using project helpers. A worktree shares Git metadata and host permissions. Run untrusted code in isolation. Do not publish, switch the operator's generation, change live permissions, spend money or transfer private material under this order.

For the existing aarch64 Linux lab profile, export reviewed tracked `nixos/`, `home/`, `shell/` and `genome/candidate.nix` from the chosen commit into a clean directory on the builder. From that directory:

```sh
nix-instantiate --eval --strict --json -E '(import ./genome/candidate.nix {}).manifest'
nix-build --no-out-link genome/candidate.nix -A bundle
```

Use a verified pinned nixpkgs source (`-I nixpkgs=/absolute/path/to/source` on both commands) for reproducible comparisons. The default uses the builder's `<nixpkgs>`; it is not pinned. A channel switch or a change to `system.stateVersion` is not a release mechanism. Preserve the compatibility value unless a separately reviewed migration demands otherwise. Change inputs deliberately, record exact revisions and hashes and rebuild. Compare package names, versions **and store paths**; duplicates and versionless entries exist. Inspect the full closure separately. Prove the intended executables run, not just that evaluation passed.

The lab bundle links the NixOS system, home and shell trees and a manifest. It does not install the home or shell files. Preserve the output with a GC root or export a retrievable closure before relying on it. Lab hardware IDs, local accounts, administrative access and Parallels assumptions are not distribution defaults. For a distributable release build a portable profile and installable image without those settings, with the desktop integrated. Boot it in a fresh VM. A path in the Nix store is not a boot test.

Run `bun test tests/model`, `python3 -m unittest discover -s tests -v` on the isolated harness, and the semantic and Nix checks in `genome/protocol.md`. Preserve baseline gates outside the candidate's control. Add tests for new functionality. Exercise boot, login, real launches, suspend/resume where supported, AI unavailable, interrupted upgrade, recovery of mutable data and rollback. Compare screenshots in calm, attention and confirmed states at multiple scales with keyboard and pointer. Keep visual alternatives for the maintainer; make a reversible recommendation in the candidate and continue. Do not claim a human preference or sign-off.

## Renew the public gallery

Treat the README as part of the product. Choose the most beautiful working interaction from this generation, not necessarily the hologram. Film it on the actual desktop, then show at least three distinct new screenshots of the strongest surfaces. Check for private data in all frames, remove metadata, distinguish live features from simulations and describe each view in alt text. Keep the motion preview above the screenshots. Replace `docs/readme/artemis.mp4` (H.264), its inline `artemis.gif` loop and the PNGs. Keep each video or loop under 10 MB and each still under 2 MB. Update the title to `# Artemis OS · Generation N`, replace stale copy and recheck GitHub rendering on mobile and desktop. A GitHub-hosted player must point at the new film; never reuse the previous generation's attachment. Use local media until authorized to upload. Document the selection in `design.md` and run `python3 -m unittest discover -s tests -p test_showcase.py`.

## Record the full changelog

As each task lands, record actual outcomes in its `changes` array in `plan.json`. Use one entry per distinct effect, including removals, changed defaults and migration steps. Do not describe a plan as delivered. For example:

```json
{"changes": [
  {"kind": "improved", "summary": "The rail now restores keyboard focus to the last active window."},
  {"kind": "removed", "summary": "Removed the redundant window picker. Use the rail instead."}
]}
```

Use `added`, `improved`, `changed`, `fixed`, `deprecated`, `removed`, `breaking`, `security`, `performance`, `design` or `known`. Give the replacement or upgrade action for a breaking change. Use `[]` for a review that changed nothing. Entries link to the task's evidence. Review the entries against the entire diff, including reversions and late fixes.

**Beauty and visual evolution opens the report.** For every aesthetic improvement, add a `beauty` entry to the relevant task. At least one is required. Name the surface, describe the previous and new appearance, then explain why the change makes the experience more beautiful. Be specific about composition, light, type, motion or the feeling of using it. Avoid claims like “polished the UI.” Link matching before/after views or recordings from `design.md`. Keep rejected explorations in the design report, not the list of delivered changes. Example format:

```json
{"kind": "beauty", "surface": "Window focus",
 "before": "A wide blue halo spilled across adjacent windows.",
 "after": "A narrow white edge fades into a soft blue shadow.",
 "why": "The eye finds the active window without a pool of light competing with the text."}
```

Save the evaluated manifest from the exact base as `base.json` and the final build as `candidate.json` beside the ledger, using the manifest command above on each checkout with its corresponding pinned inputs. Commit both after privacy review. They cover configured system packages, not the transitive closure. Never substitute invented versions or package lists. Keep the root `CHANGELOG.md` and `generations/<number>/CHANGELOG.md` for the generator; edit source notes instead.

## Deliver a candidate, not a promise

Commit these files beside the ledger:

- `release.md`: changes by user journey, old/new packages and OS inputs, known limits, installation and release scope.
- `design.md`: link to the matching baseline, refinement and alternative renders; explain what changed, which principle survives, what was rejected, measured trade-offs, how to try or undo the recommendation and what awaits human judgment.
- `verification.md`: exact source commit tested, build command, platform, retrievable artifact location and hash, independent test results, proof of boot, performance and visual comparisons. Keep large binaries outside Git.
- `recovery.md`: migration, rollback and state restoration with rehearsal results.
- `handoff.md`: decisions and alternatives, unresolved risks, next opportunities and the first command for a successor.

Preview the report without writing files with `python3 genome/next.py changelog` on the clean, complete candidate. After `check` and independent verification, run `python3 genome/next.py finish`. It writes `generations/<number>/CHANGELOG.md`, updates the root `CHANGELOG.md` index and advances `GENERATION` once. Review and commit those three files together, then run `check` again. Late changes invalidate the report: commit the corrected inputs and rerun `finish`. Regeneration preserves earlier generations and does not increment twice. Nothing is published automatically. Start the next cycle from main after adoption. Use `generation-N` as the release tag only when approved.

Run `python3 genome/next.py check` in the candidate worktree. Exit 2 means malformed or missing state; 1 means incomplete; 0 means **structurally ready for review only**. This checks the ledger, tracked evidence, delivery documents, clean tree and a product diff. It cannot validate the truth of reports, the quality of a design, the artifact or its boot. Have an independent reviewer reproduce the results against the recorded source and original requirements. Report the candidate branch, commit, artifact, verification, recovery and remaining human decisions. If evidence or lab access is missing, report an incomplete build and exact resume point. Never tag, publish, activate or promote a release without a separate instruction.
