# Alpha 0.1.0 — Checkpoint 3: strategic mode completion audit

**Status: instrumentation and fixes implemented; runtime acceptance is pending.** This is not a pass report. No Godot executable was available in the workspace, so the new GDScript tests have not been run and there are no measured map-seed or 320-battle outcomes to report.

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

- `.venv/bin/gdlint godot/journey.gd godot/journey_alpha_check.gd godot/faction_matrix_check.gd` — **passed**.
- `git diff --check` — **passed**.
- `PYTHONPATH=. .venv/bin/pytest -q` — **138 passed**. These Python tests do not execute the Godot strategic runtime or certify the Alpha map/combat tests.
- Godot 4.4.1 download was attempted from the repository's CI release URL but failed during TLS connection to GitHub's release-asset host. No Godot runtime, map generation run, route measurement, strategic AI turn simulation, or 320-case combat matrix was executed locally.

## Acceptance evidence still required

Run the JCK workflow on this exact code and inspect/download `alpha-checkpoint-3-evidence`. Required successful markers are `CHECKPOINT3_MAP_SEEDS generated=100 ... failures=0`, `JOURNEY_ALPHA_OK`, and `FACTION_MATRIX_OK games=320 ... errors=0 hangs=0`. Review any `FACTION_CASE_ERROR`, `FACTION_CASE_HANG`, failed seed, round-limit count, and per-pair outcome before calling the checkpoint passed. A successful headless run still does not replace a visual/full-campaign smoke test.
