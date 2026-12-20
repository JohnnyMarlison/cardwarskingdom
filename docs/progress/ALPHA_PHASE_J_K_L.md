# PLAYABLE ALPHA 0.1.0 — PHASE J / K / L status

**Branch:** `arena/8d63dd10-cardwarskingdom`

**Implementation commit:** `b47d776`; parity/RNG and documentation follow-up `9091a88`; final focused test corrections `e648a6d`–`9e3c180`.

**Latest CI evidence:** JCK rules run `50672714669` passed on `9e3c180`; Windows build run `50672714670` passed; Godot 3D replay run `50672714718` passed its scene/replay, native campaign/balance, AI sandbox, export and Windows verification jobs, but the Mesa visual-smoke job failed.

## What is implemented

### J — Strategic opponent

- Each new expedition now stores a separate `bot_ai` campaign state: faction, hero position, army and reserve, gold/resources, city development, owned sites, hero skills, level stats and artifacts. It is serialized with the existing Journey state.
- Ending the player's day advances one bounded AI turn. The AI uses the same 800 movement budget (900 with Endurance), terrain/road cost, skill rules, starting army/resources, gifts, 7-unit cap, 150-gold hire price, weekly reserve growth, building prices, income rules and recruit tiers. There is no difficulty slider or hidden starting bonus; only the explicit opponent gift selected in setup differs from the default.
- The AI pursues the currently visible active hero, moves over the existing A* map, records its own explored radius, collects sites once, earns recurring resources only from owned sites, develops owned cities, and hires from available weekly stock. City building/recruitment is bounded by the same map day, resource stock, costs and army capacity.
- If it reaches a guarded site or a garrisoned town, the AI runs a bounded AI-vs-AI match through the actual JCK rules engine, applies casualties and only claims the location on victory. If it reaches the player's position, it creates the ordinary pending hero encounter; the player can enter the normal card battle rather than having the AI silently decide the human battle.
- AI hero artifacts, attack and defense are passed into the real JCK battle engine. The player-side hero modifiers remain active as before. Neutral defenders receive no rival-hero bonuses.

### K — Hero progression and campaign consequences

- Existing +50 XP after a player battle win continues to produce levels and stat choices; attack/defense/artifact values affect actual JCK unit HP, attack, energy or damage mitigation. Tests now cover the enemy hero modifier path as well.
- AI gains the same battle XP for clearing guards and advances its attack stat on level thresholds. It gets no XP for merely moving or for capturing an unguarded site.
- Captured towns change owner; enemy AI can contest player garrisons with a real rules-engine siege simulation. Resources, mines, relics, banks, academy payment, casualties and site ownership are applied to the relevant side once.
- New AI skills and an artifact gift are rolled after map generation so AI setup does not shift the existing procedural map-generation random stream. Player starting skills are rolled before the AI skills.

### L — End conditions, results and replay

- **Victory:** defeat the rival hero in the real map encounter. The hero is removed, the occupied enemy town changes owner if the fight took place there, and the saved campaign enters terminal `victory`.
- **Defeat:** the active hero has no remaining army at the start/end of a turn or loses a battle with no survivors. The saved campaign enters terminal `defeat`.
- Both terminal states prevent further day/resource ticks and show a campaign results panel with **New Game** and **Main Menu** actions. A finished save no longer offers the broken “Continue” action. Starting another expedition replaces the prior Journey state with a fresh day-one state.
- Existing battle-result tickets still reject stale/replayed battle resolutions; the terminal state is stored in the same Journey save dictionary.

## Automated checks and results

- JCK workflow `50672714669` on `9e3c180`: lint, JCK rules, the four-faction battle matrix, **Strategic AI and campaign end-state checks** (including equal faction-specific starting reserve counts), duel scene bot duel, and reference AI sandbox all passed.
- `journey_alpha_check.gd` checks day progression and income, AI movement/reveal, city upgrades and recruitment, one-time resource pickup, bounded JCK AI-vs-neutral combat, real hero encounter construction with AI modifiers, victory/defeat terminal locks, and starting a clean new expedition.
- `jck_check.gd` checks enemy strength/vitality/artifact modifiers in live battle calculations.
- Godot 3D replay run `50672714718`: native scene replay, campaign/balance checks, AI-vs-AI sandbox, Windows export and native Windows verification passed. Sculpt validation passed.
- Mesa `visual-smoke` in that same run **failed**. Its annotations confirm the test reached match startup, border generation, portrait setup, hub hiding and panel display; the exact failing assertion is not available from the hosted step log in this environment. This is a known remaining visual-test blocker, not a pass.
- Local `.venv/bin/gdlint` passed for the changed scripts. `PYTHONPATH=. .venv/bin/pytest -q` passed **138 tests** (reference Python tests; they are not a human campaign playthrough).

## Remaining limitations — do not mark the whole milestone complete

- No manual end-to-end human campaign was played. The new tests call the same Journey and JCK logic, but do not prove a player can complete a full map from fresh start to the terminal screen through normal mouse/keyboard interaction.
- Mesa live-match visual smoke remains failed; victory/defeat result panels were implemented but not visually captured in a successful smoke run.
- Strategic AI is a deterministic rules-based pursuer, not a broad opponent planner: it pursues the visible active hero, collects sites along that route and develops towns it owns; it does not independently optimize every map objective or use a difficulty policy.
- AI-vs-neutral and AI-vs-garrison battles are automated on both sides. They establish rule-engine resolution and casualty persistence, but do not constitute human playtest evidence.
- The larger alpha remains blocked by the documented PHASE D–G Alpha Ruleset discrepancies, incomplete Corn Lab integration/art, and manual playtest gaps. The map-generation algorithm and source creature `def` values were not retuned in this phase.
