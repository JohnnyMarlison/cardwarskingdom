# PROJECT 360° — reconciliation of checkpoints 1–5

**Rule:** a report or an implementation diff alone does not close a checkpoint. Statuses below are assigned against exact evidence available on CI or explicit gaps. The new uncommitted worktree changes are not credited as runtime-tested.

| Checkpoint | Original scope | Current status | Verified evidence | Errors / remaining acceptance criteria |
|---|---|---|---|---|
| 1 — baseline, matrix, blockers, Mesa | Baseline the project; build requirements/blocker registries; diagnose and repair visual-smoke | **IN PROGRESS — NOT CLOSED** | Branch baseline captured; Godot 4.4.1 CI established; matrix/blocker docs and CP2–4 audits committed at `3fc28fb`. Earlier `bc78d97` scene/export/native passed. | Run `50685509798` exposed Mouse walkthrough timeout (124) on `3fc28fb`; Mesa job was still in progress at the last snapshot. Earlier `bc78d97` Mesa failed with `!is_inside_tree()` → `Transform2D()` at gesture 51. Run `50685509788` JCK headless checks failed before dependent matrix/Journey/save-process steps. Root causes open; targeted log annotations are in the next unverified workflow edit. |
| 2 — PHASE D–G gaps, army sizes, content mapping, seven reference cards, 100 card slots | Close Alpha Ruleset and semantics against active JCK, not legacy `battle.gd` | **PARTIAL — NOT CLOSED** | `ALPHA_CHECKPOINT_2_AUDIT.md` records source mapping, 20-creature/100-slot distinctions and unapproved Alpha interpretations. On tested HEAD `9c27560`, JCK workflow `50684251250` passed existing JCK checks and the duel scene. | The expanded PHASE D–G changes and targeted effects are still worktree-only. No CI evidence for that diff; reference mapping/acceptance gaps and all-100 semantic/runtime/UI checks remain. The legacy `battle.gd` suite is not evidence for JCK. |
| 3 — world, towns, army, progression, strategic AI, battles, endings | Validate map generation, fair-information AI, economy, battle simulations, victory/defeat | **PARTIAL — NOT CLOSED** | On tested HEAD `9c27560`, `journey_alpha_check.gd` passed; faction matrix passed **48** games; CI annotations report `FACTION_MATRIX_OK games=48 ... limit=0`. | Worktree now schedules 320 cases and adds detailed diagnostics, but those changes were not part of run 50684251250. The 320 target and map-seed expansion have not yet been measured. No full human campaign. |
| 4 — save/load, legacy, restart, E2E, four factions, win/loss | Prove persistent strategic state across actual process exit/restart; corruption, migration, battles and replayed rewards | **INCOMPLETE — NOT CLOSED** | Current worktree has a scratch-only process harness and stricter save/load/migration code. Static lint passed in prior local checks. | Harness is uncommitted and has not run under Godot. No confirmed process-boundary result, legacy-fixture matrix, battle-checkpoint/retry/duplicate-reward proof, UI E2E or four-faction genuine endings. No real player saves were used. |
| 5 — runtime UI, visual regression, current CI, Windows export, RC, instructions | Full UI/visual QA, exact-HEAD build, package, release candidate and human-ready instructions | **INCOMPLETE — NOT CLOSED** | `9c27560` Godot workflow: replay, animation, world RNG, Mouse walkthrough, native campaign/balance, AI sandbox, Godot Windows export and native EXE verification passed. Windows artifact existed at run `50684251259`. | Mesa remains failed. Those artifacts do not include the uncommitted code overlay. No final package verification, end-user instructions, successful whole-project visual gate or human acceptance. |

## Gate status

- Gate A — implementation complete: **NOT ESTABLISHED**; requirements and source mapping remain open.
- Gate B — integration complete: **NOT ESTABLISHED**; no end-to-end terminal campaign proof.
- Gate C — automated QA: **PARTIAL**; core CI is working, but exact active worktree is pending and Mesa is failing.
- Gate D — visual QA: **FAILED / OPEN** because Mesa smoke reports a real Godot error.
- Gate E — build ready: **PARTIAL**; current baseline exported and launched on Windows; current worktree not yet built.
- Gate F — human acceptance: **NOT REVIEWED**; no human playtest or user acceptance.

Current release label per the source Alpha completion plan: **ALPHA 0.1.0 — INTERNAL TEST BUILD**, not RC1 and not stable Alpha.
