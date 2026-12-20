# Alpha 0.1.0 — Checkpoint 3: strategic mode completion audit

**Status: PARTIAL — CI proves the 100-seed map audit and 320-game matrix; remaining campaign checks fail.** This is not a pass report. Godot 4.4.1 runtime evidence exists from run `50686862780` on `908a4d3`; the independent local Godot executable is still unavailable.

## Findings and changes

### Strategic AI visibility

The previous `_bot_move()` selected `state.pos` as its target on every day. It therefore pursued the player even when the hero was outside the AI's vision. It also used the complete map's wall and road dictionaries while planning and calculating movement costs.

The AI now:

- pursues the hero only when the hero tile is in `bot_ai.seen`;
- chooses known, visible targets for `develop` and `collect_resource` tasks;
- otherwise chooses a frontier for `scout` or centerward `search_opponent`;
- records sites, roads, and walls only when revealed by its own vision;
- plans over unseen cells as presumed open instead of reading hidden walls, and learns a hidden wall only by physically hitting it;
- receives the road movement discount only for roads in its known-road set.

The audit also found that AI capture of a mine left the mine in the player's income list. AI captures now remove the previous player's ownership. City upgrades/district levels are copied across both player and AI city captures; hiring in a player-captured town remains delayed until the next day.

### Automated coverage added

- `godot/journey_alpha_check.gd`: generates 100 reproducible maps (`731000..731099`), checking the four fixed cities, start-zone resources, every generated town's regional route, each base-to-gate route, and every gate-to-center route. Failures print the exact seed and failed predicates.
- The same check now covers AI no-vision target stability and planning around unknown information; task categories for scouting/searching, resource collection, development, and visible-hero pursuit; construction caps and tiers; captured city development and income; hire/garrison transfers; weekly reserve growth; once-only capture rewards; battle-result replay rejection; hero XP/stat/skill advancement; and actual attack/defense damage changes.
- `godot/faction_matrix_check.gd`: expanded from 48 to **320 scheduled encounters** (4 × 4 ordered faction pairs × 20 seeds). It emits a start and result line per encounter with replay seed, battle seed, winner, turns, actions, and limit status, plus pair/aggregate stats, errors, stalls, and elapsed time. A hang log identifies the current pair and seeds even if a per-battle call stops progressing.
- `.github/workflows/jck.yml`: allows time for the larger matrix and uploads its logs plus the strategic audit log as a 30-day CI artifact.

## Verification actually performed

- `.venv/bin/gdlint godot/journey.gd godot/journey_alpha_check.gd godot/faction_matrix_check.gd` — **passed** on the workspace sources; lint is not Godot runtime proof.
- `git diff --check` — **passed**.
- `PYTHONPATH=. .venv/bin/pytest -q` — **138 passed**. These Python tests do not execute the Godot strategic runtime.
- Godot 4.4.1 JCK workflow `50686862780` on `908a4d3`: **100 seeded maps** generated, `sites=16300`, `failures=0`; map/reachability and AI no-hidden-info/task checks passed. **320/320** faction encounters completed, wins `[110,53,41,116]`, zero errors/hangs/round-limit, maximum 323 actions and turn 47. This exact matrix is successful evidence.
- On `784dd63`, lint, headless checks, 320 encounters, Journey strategic checks, and cross-process scratch-only save/load passed. JCK duel/native campaign again failed the campaign balance walkthrough at `Stage locked 4 hero 1`; the earlier `foes[0]` crash is absent from surfaced diagnostics, but the duel did not pass the balance gate. CP3 remains partial. Mouse walkthrough passed; Mesa failed during T32 hero meeting/transfer. Surface trace again ended at `world-refresh-begin`; markers immediately before `_world()`, after the T32 gesture, and around the T33 town rebuild are now local and await CI.

## Acceptance evidence still required

Rerun the corrected JCK workflow and require both `CHECKPOINT3_MAP_SEEDS generated=100 ... failures=0` and a `JOURNEY_ALPHA_OK` **without any `SCRIPT ERROR`/`ERROR:` output**, then complete the subsequent save-process and remaining JCK steps. Review per-pair matrix outcomes and a successful headless run still does not replace a visual/full-campaign smoke test.
