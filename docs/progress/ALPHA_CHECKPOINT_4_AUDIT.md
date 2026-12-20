# Alpha 0.1.0 — Checkpoint 4 audit: Phase M Save and Load

**Status: INCOMPLETE — the scratch-only process harness has not yet executed successfully.** Local Godot is unavailable, but remote Godot 4.4.1 CI is working. On run `50686862780`, earlier Journey Alpha assertions failed before the workflow reached `Cross-process campaign save/load smoke test`; therefore this checkpoint is not passed and the harness has not demonstrated a real process restart.

## Changes in this checkpoint

- `godot/journey.gd` validates current and legacy save structures before loading, migrates supported older state with defaults for absent fields, preserves a backup before migration, tracks deterministic RNG state, and rejects unsupported/corrupt data without loading partial state.
- Save writes are staged and verified before replacement. Existing saves are copied to a `.previous` backup; if a previously rejected save is replaced, a `.rejected.*.bak` copy is required first. Failed writes report an error instead of silently claiming success.
- `godot/hub.gd` surfaces corruption, compatibility, migration, and write errors to the user.
- `godot/journey_save_process_check.gd` plus `tools/check_journey_process_save.sh` exercise a fixed-seed campaign in separate writer, resume, verify, and corrupt-file processes. The runner uses a disposable `mktemp` directory and never targets the player's profile. The JCK workflow now runs this harness and preserves its log.

## Checks actually run

- `.venv/bin/gdlint godot/journey.gd godot/hub.gd godot/journey_save_process_check.gd godot/journey_alpha_check.gd` — passed.
- `bash -n tools/check_journey_process_save.sh` — passed.
- `git diff --check` — passed.
- `PYTHONPATH=. .venv/bin/python -m pytest -q` — **138 passed**. These Python tests are not evidence for the Godot Journey runtime.
- Godot 4.4.1 process-boundary harness — **not reached** in `50686862780`: the preceding strategic Journey audit raised a script error, causing dependent steps (including the process runner) to skip. Thus there is still no evidence that separate writer/resume/verify/corrupt-file processes ran.
- Local `godot`/`godot4` is still unavailable; remote Actions is the supported runtime verification path.

## Still required before passing Checkpoint 4

- Execute the new four-process harness under Godot 4.4.1 and fix any runtime/parser/type errors it reveals.
- Verify supported legacy versions with fixture-based migration tests, missing-field defaults, and corrupt/unsupported-format preservation under the runtime.
- Complete an automated UI-driven campaign route using real UI/game commands: start, move through the map normally, save, terminate, relaunch, load, continue, and finish.
- Audit persisted strategic state and one-time battle rewards across restart, including before-battle checkpoints, retry/abandon behavior, and ensuring unfinished battles are not resumed as completed.
- Run real victory and defeat paths for each of the four factions without forcing outcomes, teleporting the hero, or mutating combat results through debug hooks.
- Do not describe automated checks as a human playtest. No manual playtest was performed here.
