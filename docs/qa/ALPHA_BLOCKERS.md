# Alpha 0.1.0 — blocker register (PROJECT 360° first report)

This registry separates confirmed defects from acceptance gaps. Do not interpret “open” gaps as proven gameplay defects. The register references exact commits/runs and is updated as evidence changes.

## BLOCKER-001 — Mesa visual-smoke engine error

- **Category:** P0-REGRESSION
- **Description:** Mesa visual-smoke reaches mouse gesture 51 and emits a Godot transform error.
- **Reproduction:** `Godot 4.4.1` in `.github/workflows/godot.yml`, `LIBGL_ALWAYS_SOFTWARE=1`, `xvfb-run -a`, `--check-input --capture`.
- **Expected:** exit 0, `INPUT_OK`, no Godot `ERROR:`; all required screenshots present.
- **Actual:** run `50684251259`, commit `9c27560`, failed `visual-smoke` with `Condition "!is_inside_tree()" is true. Returning: Transform2D()` around `VISUAL_GESTURE_BEGIN id=51 position=(640.0, 668.0)`.
- **Root cause:** OPEN. Test instrumentation currently traverses visible Controls, but it is not proven whether that scan or the underlying input route triggers the engine error.
- **Fix:** diagnostic markers and filtered step-summary/annotation output added in `13ccc25` and `bc78d97`; not a fix claim.
- **Regression test:** complete Mesa visual-smoke on exact new commit, same assertions and screenshots.
- **Status:** OPEN; latest trace run pending inspection.
- **Commit:** `9c27560` failing evidence; `13ccc25` diagnostics; `bc78d97` annotation export.

## BLOCKER-002 — GDScript compile error in input diagnostics (fixed)

- **Category:** P0-CRASH
- **Description:** Inferred type failed for `controls` in `input_check.gd`, preventing a test path from compiling.
- **Reproduction:** JCK duel scene / mouse workflow at commit `4971a0b`.
- **Expected:** dependent scripts compile and viewport walkthrough runs.
- **Actual:** CI annotation reported `Cannot infer the type of "controls" variable` at `res://input_check.gd:96`; mouse test timed out (124), JCK duel scene failed.
- **Root cause:** untyped dynamic call combined with inferred `:=` declaration.
- **Fix:** explicit `var controls: Array` in `9c27560`.
- **Regression test:** JCK duel scene and Mouse walkthrough passed on `9c27560`; reproduced passing again on `13ccc25`.
- **Status:** FIXED, monitored.
- **Commit:** `9c27560`; passing runs `50684251250`, `50684251259`, `50684674786`, `50684674772`.

## BLOCKER-003 — Save/load process-boundary acceptance gap

- **Category:** P0-INTEGRATION (acceptance gap, not a confirmed corruption bug)
- **Description:** No completed evidence yet that a campaign survives writer-process exit and loads/continues in a distinct fresh process.
- **Reproduction:** Not yet run. A scratch-only harness exists in the current worktree; it is not in remote HEAD.
- **Expected:** isolated process A starts and saves; process A exits; process B loads and continues; process C verifies the continued state and RNG; corruption does not alter another test profile.
- **Actual:** no Godot runtime result for this harness. Prior CI only runs the preexisting Journey Alpha logic test.
- **Root cause:** this checkpoint's implementation/test change has not yet been integrated into a tested commit.
- **Fix:** commit the current save work and isolated test runner; run in Godot 4.4.1 CI; add legacy and battle retry/reward fixtures.
- **Regression test:** `tools/check_journey_process_save.sh` plus migration and result-idempotency fixtures.
- **Status:** OPEN.
- **Commit:** pending; `godot/journey_save_process_check.gd` is in the worktree only.

## BLOCKER-004 — Expanded strategic test matrix not run

- **Category:** P0-INTEGRATION (evidence gap)
- **Description:** Current tested baseline schedules 48 faction games, while the active worktree test change targets 320 seeded encounters and 100 map seeds.
- **Reproduction:** current tested JCK run `50684251250` prints `FACTION_MATRIX_OK games=48 wins=[14, 12, 13, 9] limit=0`.
- **Expected:** exact active source runs 320 scheduled cases (16 ordered faction pairs × 20 seeds) and reports no errors/hangs/limits; map seed suite reports 100 seeds with zero failures.
- **Actual:** 48 cases on baseline; new target is not in CI evidence yet.
- **Root cause:** expanded changes remain uncommitted/unrun.
- **Fix:** integrate test changes and run the JCK workflow; inspect cases/seed diagnostics, not just terminal marker.
- **Regression test:** exact markers from `ALPHA_CHECKPOINT_3_AUDIT.md`.
- **Status:** OPEN.
- **Commit:** baseline `9c27560`; target matrix changes are in the worktree.

## BLOCKER-005 — Active worktree differs from CI-tested HEAD

- **Category:** P0-INTEGRATION
- **Description:** The working tree contains a substantial uncommitted PHASE D–M code/test overlay. Green CI at `9c27560`/`13ccc25` does not include it.
- **Reproduction:** compare `git diff`/`git status` with the workflow's checkout SHA.
- **Expected:** latest integrated code is committed to the fixed branch and run through JCK/Godot/Windows workflows.
- **Actual:** CI tests only committed checkout; pending code cannot be called runtime verified.
- **Root cause:** earlier turns left changes unstaged/uncommitted.
- **Fix:** review and commit intended source/docs/test changes (exclude unrelated binary ZIP), then rerun CI on resulting SHA.
- **Regression test:** required workflows green at resulting exact SHA; preserve run IDs.
- **Status:** OPEN.
- **Commit:** current branch HEAD is tracked in `docs/review/01_PROJECT_BASELINE.md`.

## BLOCKER-006 — Full natural campaign and human acceptance absent

- **Category:** P0-INTEGRATION
- **Description:** No proven start→normal movement→battle→persisted consequence→terminal state→restart route through the complete game has been completed by a player.
- **Reproduction:** Not run; the existing `journey_alpha_check.gd` sets some outcomes directly in model tests, and that is not equivalent to gameplay.
- **Expected:** automated E2E using real game commands/UI without direct winner assignment, battle debug mutation or hero teleport; separately a human playtest with user results.
- **Actual:** battle/model and menu walkthroughs cover pieces; no full human route.
- **Root cause:** end-to-end automation and manual acceptance remain pending.
- **Fix:** build and run a complete real gameplay route after CP4; provide the human playtest guide and await user confirmation.
- **Regression test:** separate automated E2E and human-acceptance record; do not merge the two claims.
- **Status:** OPEN.
- **Commit:** none; evidence refs in `docs/review/02_CHECKPOINT_RECONCILIATION.md`.
