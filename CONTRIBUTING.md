# Contributing to Artemis OS

Start with the [current build](docs/status.md), [design plan](docs/plan.md) and [working agreement](AGENTS.md). A small improvement to a single interaction is welcome. Describe the task, the friction and the outcome you expect. For a design proposal, show the same moment before and after, including how it works with the keyboard.

Run `bun test tests/model`, `python3 -m unittest discover -s tests -p 'test_gen*.py'` and `python3 -m unittest discover -s tests -p test_showcase.py`. The genome checks use temporary Git repositories. Use a clean disposable desktop for `tests/test_desktop.py`: those checks drive the pointer, open windows and change workspaces. State which checks you actually ran.

Use fictional data in fixtures. Review screenshots and recordings for names, device information and personal data. Do not include local machine profiles. For sensitive reports see [SECURITY.md](SECURITY.md).
