# Alpha 0.1.0 — Checkpoint 4 audit: Phase M Save and Load

**Status: PARTIAL — isolated cross-process smoke passes; full persistence acceptance remains open.** Local Godot is unavailable, but remote Godot 4.4.1 CI is working. In runs `50687448666` (`c1fff39`) and `50687744183` (`7e1d297`), the `Cross-process campaign save/load smoke test` step passed after the strategic Journey checks. This confirms the scratch-profile writer/resume/verify/corrupt stages execute in separate processes; it does not prove legacy-fixture coverage, UI-driven continue/finish, battle checkpoint semantics, or full campaign persistence acceptance.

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
- Godot 4.4.1 cross-process harness step — **PASSED** in sixteen runs (`50687448666`, `50687744183`, `50689152847`, `50689731547`, `50690034956`, `50690315360`, `50690649935`, `50691001313`, `50691313495`, `50691650013`, `50692005393`, `50692494386`, `50693234669`, `50693550077`, `50693850125`, `50694200768`); process restart/reload/continuation and corrupted-profile isolation ran against an explicit temporary scratch path. It did not use or alter the user's save profile.
- Save-load smoke success is not a manual campaign playtest or proof of all legacy/current-save compatibility requirements.
- Local `godot`/`godot4` is still unavailable; remote Actions is the supported runtime verification path.

## Still required before passing Checkpoint 4

- Execute the new four-process harness under Godot 4.4.1 and fix any runtime/parser/type errors it reveals.
- Verify supported legacy versions with fixture-based migration tests, missing-field defaults, and corrupt/unsupported-format preservation under the runtime.
- Complete an automated UI-driven campaign route using real UI/game commands: start, move through the map normally, save, terminate, relaunch, load, continue, and finish.
- Audit persisted strategic state and one-time battle rewards across restart, including before-battle checkpoints, retry/abandon behavior, and ensuring unfinished battles are not resumed as completed.
- Run real victory and defeat paths for each of the four factions without forcing outcomes, teleporting the hero, or mutating combat results through debug hooks.
- Do not describe automated checks as a human playtest. No manual playtest was performed here.
