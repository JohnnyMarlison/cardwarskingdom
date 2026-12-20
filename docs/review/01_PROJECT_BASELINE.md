# PROJECT 360° — baseline

## Repository snapshot

- Branch: `arena/8d63dd10-cardwarskingdom` (active; branch name fixed).
- Latest completed CI source at snapshot: `1a4d2a8` (`Correct targeting cost assertion and locate Mesa frame error`). JCK, 320-game matrix, Journey, and process-save passed before JCK duel hit a test-harness `g.cards` lookup error; latest local edit corrects it to `g.data.cards` and labels the input-test phase for gesture 51.
- Base/task movement: `b10bc14` → `4971a0b` (fast-forward adding the full PROJECT 360° task) → `9c27560` (fix parser failure) → `13ccc25` (Mesa context instrumentation) → `bc78d97` (export selected trace lines in GitHub annotations).
- The newest ten commits at this point are `bc78d97`, `13ccc25`, `9c27560`, `4971a0b`, `b10bc14`, `d90f2e1`, `5aac575`, `021e7bd`, `789d536`, `58315b1`.
- Working tree is **not clean**. The 360° source task is committed. The PHASE D–M changes, save-process test harness and audit reports were committed together at `3fc28fb` and therefore are exercised by its newly triggered CI. A separate pre-existing untracked Windows HUD ZIP remains intentionally untouched.
- An unrelated existing untracked Windows HUD ZIP is intentionally not included in audit changes or commits.

## Runtime and tools

| Item | Observed baseline | Evidence / limits |
|---|---|---|
| Godot | 4.4.1 stable, official build `49a5bc7b6` | Installed by the existing GitHub Actions workflows from `godotengine/godot-builds`; CI verified the install step. Local `godot`/`godot4` and executable searches under `/home/user`, `/usr/local`, `/opt` found none. |
| Download trust | Official GitHub release URL plus downloaded `SHA512-SUMS.txt` and `sha512sum -c` in `godot.yml` | Do not disable TLS verification. A prior local release-asset fetch failed TLS, but remote CI is available, so that is not a runtime-testing blocker. |
| Renderer | Godot `GL Compatibility` / `gl_compatibility` | `godot/project.godot`; Mesa visual workflow forces software GL with `LIBGL_ALWAYS_SOFTWARE=1` and uses `xvfb-run`. |
| Export templates | Fetched by CI; Windows export and native launch ran there | No verified local template installation. |
| Python | 3.11.2 (system and `.venv`) | Python suite has 138 tests in historical reports; those tests do not execute Godot. |
| Python dependencies | `pygame-ce==2.5.8`, `pytest>=8,<10`; CI Windows workflow also installs PyInstaller | `requirements.txt`; Godot runtime checks use GDScript and do not depend on Python as a game runtime. |
| Main project scene | `res://jck_duel.tscn` | `godot/project.godot` `run/main_scene`; startup wires `hub.gd`, Journey and JCK. |
| Replay/reference scene | `res://arena.tscn` | Existing Godot 3D replay workflow exercises it. It is not the campaign's main scene. |
| Relevant workflows | `.github/workflows/godot.yml`, `jck.yml`, `windows.yml` | `godot.yml`: replay, animation, RNG/fog, input walkthrough, native campaign, sandbox, export, Windows verify, Mesa. `jck.yml`: lint, JCK, faction matrix, Journey, duel scene. `windows.yml` is a separate Python/PyInstaller app build and is not proof of Godot export. |

## Verified CI baseline before the uncommitted PHASE changes

| Run / commit | Workflow result | Confirmed facts |
|---|---|---|
| `50684251250` / `9c27560` | JCK rules **PASSED** | Godot install and lint passed; headless JCK checks passed; faction matrix **48** scheduled games completed with no round-limit result; Journey Alpha checks passed; JCK duel scene passed; reference Python AI sandbox passed. This is not the requested expanded 320-game matrix. |
| `50684251259` / `9c27560` | Godot 3D replay workflow **FAILED overall** | The `scene` job passed replay, animation, fog/RNG, Mouse walkthrough, native campaign/balance, sandbox, export, ClamAV, pack and native Windows verification. The separate Mesa `visual-smoke` job failed with `Condition "!is_inside_tree()" is true. Returning: Transform2D()` during diagnostic gesture 51 at `(640, 668)`. |
| `50684251195` / `9c27560` | Windows build **PASSED** | Workflow built artifact `PathToJake-Windows` (15,156,623 bytes); unrelated to the Godot Windows export. |
| `50684047912` / `4971a0b` | JCK rules **FAILED** | JCK headless, 48-game matrix and Journey tests passed; duel scene failed to compile `input_check.gd:96` (`Cannot infer the type of "controls"`). |
| `50684047957` / `4971a0b` | Godot 3D replay workflow **FAILED** | Replay, animation and fog/RNG passed; Mouse walkthrough timed out (124) after the same GDScript compile failure. |
| `50684047959` / `4971a0b` | Windows build **PASSED** | Godot workflow exported and natively verified the Windows game; artifacts included `Valley-Beta-Windows` (76,584,673 bytes) and `Valley-Godot-4.4.1-Pack` (42,485,155 bytes). |
| `50684674772` / `13ccc25` | Godot 3D replay **FAILED overall** | Scene job passed all replay/input/campaign/export/native steps; Mesa still failed the transform condition. |
| `50684674786` / `13ccc25` | JCK rules **PASSED** | Lint, headless JCK, 48-game matrix, Journey, duel scene and Python sandbox passed. |
| `50684674775` / `13ccc25` | Windows build **PASSED** | Python/PyInstaller application build; not Godot export evidence. |
| `50684958906` / `bc78d97` | Godot 3D replay **FAILED overall** | Scene/export/native Windows job passed. Mesa job failed again; annotations expose Control scan paths and the repeated `!is_inside_tree()` error, but not the call stack. |
| `50684958860` / `bc78d97` | JCK rules **PASSED** | Lint, JCK, Journey, duel scene and 48-game matrix passed. |
| `50684958867` / `bc78d97` | Windows build **PASSED** | Separate Python/PyInstaller build. |
| `50685509788` / `3fc28fb` | JCK rules **FAILED** | Godot install and lint passed; `jck_check.gd` reported `FAIL H/I haste overrides slow action lock on the same tick` (`JCK_FAIL 1`), so faction matrix, Journey, CP3 cross-process save/load, duel, and sandbox steps were skipped. Failure annotation is check `156400589230`. |
| `50685509798` / `3fc28fb` | Godot 3D replay **FAILED** | Replay, animation, visual fog/RNG passed; Mouse walkthrough timed out with exit 124 after 90 seconds. Failure annotations revealed the underlying GDScript parser error in `jck_duel.gd:556`: could not infer `source_blocked` type. Native campaign/export steps were skipped. The separate Mesa job remained in progress at last API poll and is not evidence of success. |
| `50685509836` / `3fc28fb` | Windows build **PASSED** | Python suite/build/smoke test passed; not a Godot export. |
| `50686514627` / `95806df` | JCK rules **FAILED** | JCK headless assertions and lint passed; the 320-case faction matrix uncovered GDScript syntax error at `faction_matrix_check.gd:65` (missing indentation under the card-validation `if`), so campaign/end-state and cross-process save/load steps were skipped. Check `156403726743`. |
| `50686514611` / `95806df` | Godot 3D replay **FAILED** | Replay, animation, fog/RNG passed. Mouse walkthrough stopped at parse errors: campaign `battle.gd` failed to load, cascading into `checks.gd` unresolved-script/type errors. Mesa render also failed; exact summary not yet independently available. Scene checks after mouse were skipped. Check `156403726544`. |
| `50686514617` / `95806df` | Windows build **PASSED** | Python suite/build/smoke passed; not Godot export evidence. |
| `50686862780` / `908a4d3` | JCK rules **FAILED after partial success** | JCK checks passed; 320/320 faction matrix passed (wins `[110,53,41,116]`, zero round-limit/hang/error, max 323 steps, max turn 47). Strategic Journey then emitted `Invalid access ... 'districts'` at `journey_alpha_check.gd:270`; its final marker still printed, so the workflow correctly failed. Save-process and later tests were skipped. Check `156404825530`. |
| `50686862762` / `908a4d3` | Godot 3D replay **FAILED** | Replay, animation, and fog/RNG passed. Mouse revealed `battle.gd` type-inference errors at lines 106 (`filler_index`) and 147 (`index`) which cascaded into input script compilation failure. Mesa also failed, but root cause remains unknown. Check `156404825860` for scene; visual job `156404825458`. |
| `50686862804` / `908a4d3` | Windows build **PASSED** | Python suite/build/smoke passed; not Godot export evidence. |
| `50687147767` / `2d9d52b` | JCK rules **FAILED after new assertions** | JCK, 100-seed map audit, and 320-game matrix passed. Journey strategy assertions reported `garrison=false` and hero-damage test failure; scratch save-process step was skipped. No personal profile was used. Check `156405740017`. |
| `50687147754` / `2d9d52b` | Godot 3D replay **FAILED** | Replay/fog passed; Mouse walkthrough exited 1 during match-route diagnostics without a surfaced assertion in annotations. Mesa failed again; no root-cause trace surfaced. Checks `156405740302` and `156405740226`. |
| `50687147823` / `2d9d52b` | Windows build **PASSED** | Python suite/build/smoke passed; not Godot export evidence. |
| `50687448666` / `c1fff39` | JCK rules **FAILED after advanced checks** | JCK, 100-seed map tests, 320-game matrix, Journey strategic assertions, and isolated cross-process save/load all passed. `JCK duel scene` then failed its `Campaign check failed: elimination` assertion (check `156406687051`); Python AI sandbox was skipped. |
| `50687448696` / `c1fff39` | Godot 3D replay **FAILED** | Replay, animation, fog/RNG passed. Mouse walkthrough stopped at `T22` because the test expected a unit not to be `tired` after one basic attack, contrary to the current one-attack-per-turn rule. Mesa run also failed at the same input gate (`T22`); no gesture-51 transform trace occurred before abort. Check-runs `156406687587` (scene), `156406687241` (Mesa). |
| `50687448701` / `c1fff39` | Windows build **PASSED** | Python suite/build/smoke passed; not Godot export evidence. |
| `50687744183` / `7e1d297` | JCK rules **FAILED at duel regression** | JCK, 100-seed maps, 320 encounters, Journey audit, and cross-process save/load passed. JCK duel scene then failed `Campaign check failed: elimination`; Python sandbox skipped. Check `156407636774`. |
| `50687744200` / `7e1d297` | Godot 3D replay **FAILED after Mouse walkthrough passed** | Native campaign/balance stopped on the same elimination check. Mesa reached gesture 51; annotation ordering shows `VISUAL_SCAN_BEGIN` for `.../@Button@8712` followed by `!is_inside_tree()` before any scan-rect output. This implicates the diagnostic `get_global_rect()` call but is not yet proven. Check-runs `156407636940`, `156407636762`. |
| `50687744256` / `7e1d297` | Windows build **PASSED** | Python suite/build/smoke passed; not Godot export evidence. |
| `50688077911` / `8b445ac` | JCK rules **FAILED at elimination regression** | JCK, 100-seed maps, 320 encounters, Journey strategic checks, and cross-process save/load passed. JCK duel still failed `Campaign check failed: elimination`; later smoke was skipped. Check `156408689959`. |
| `50688077987` / `8b445ac` | Godot 3D replay **FAILED** | Mouse walkthrough passed; native campaign failed the same elimination check. Mesa error remained at gesture 51 after per-Control global-rect query had already been replaced by local position/size reads; therefore the cause is not yet isolated to `get_global_rect()`. Check-runs `156408690522`, `156408690145`. |
| `50688077884` / `8b445ac` | Windows build **PASSED** | Python suite/build/smoke passed; not Godot export evidence. |
| `50688461831` / `363acbb` | JCK rules **FAILED at targeting regression** | JCK, 100-seed maps, 320 encounters, Journey audit, and cross-process save/load passed; JCK duel then failed `Campaign check failed: targeting`. Check `156409911895`. |
| `50688461849` / `363acbb` | Godot 3D replay **FAILED after Mouse walkthrough passed** | Native campaign stopped at same targeting check. Mesa still emitted gesture-51 transform errors after enumeration and viewport input stage markers were added; a stage-correlated error annotation is being added now. Check-runs `156409912326`, `156409912540`. |
| `50688461820` / `363acbb` | Windows build **PASSED** | Python suite/build/smoke passed; not Godot export evidence. |
| `50689152847` / `1a4d2a8` | JCK rules **FAILED at test-harness property lookup** | Lint, JCK, 320 encounters, Journey, and cross-process save/load passed. JCK duel then raised `Invalid access ... 'cards'` at `checks.gd:217`; fixed locally to `g.data.cards`. |
| `50689152832` / `1a4d2a8` | Godot 3D replay **FAILED** | Mouse walkthrough passed; Native campaign stopped at the targeting test's invalid property lookup. Mesa still failed: stage-correlated annotation locates the Transform2D errors after `settle-frame-end`; scene snapshot was hub visible, panel hidden, chapter 4, lesson 0. Exact caller remains unresolved. |
| `50689152858` / `1a4d2a8` | Windows build **PASSED** | Python suite/build/smoke passed; not Godot export evidence. |
| `50689574322` / `9e87719` | JCK rules **FAILED in duel bot** | Lint, headless checks, 320 encounters, Journey, and cross-process save/load passed. Duel logs show repeated `Out of bounds get index '0' (on base: 'Array')` at `battle.gd:838` when the bot indexes `foes[0]`; local fix skips tactical target selection when no foes remain. Python sandbox skipped. |
| `50689574421` / `9e87719` | Godot 3D replay **FAILED** | Replay/animation/fog passed; Mouse walkthrough passed, but native campaign failed with the empty-foe `foes[0]` bot error; Mesa later failed. |
| `50689574361` / `9e87719` | Windows build **PASSED** | Python suite/build/smoke passed; not Godot export evidence. |
| `50689731547` / `cdb5373` | JCK rules **FAILED at campaign balance gate** | Lint, headless checks, 320 encounters, Journey strategic checks, and cross-process save/load passed. Duel check recorded `Stage locked 4 hero 1` after 100 attempts; Python sandbox was skipped. The prior `foes[0]` error no longer appears in this run’s surfaced failure, but duel acceptance is not confirmed. |
| `50689731536` / `cdb5373` | Godot 3D replay **FAILED** | Replay, animation, fog/RNG and Mouse walkthrough passed. Native campaign failed at `Stage locked 4 hero 1`. Mesa failed on gesture 51 in T32 (“hero meeting and transfer”): input push/frame markers completed; `!is_inside_tree()` appeared at gesture end. Hub visible, panel hidden, chapter 4, lesson 0; 44 Controls enumerated. Local investigation found `_swap`/`_relic` synchronously rebuild the screen in the pressed signal; refresh is now deferred, pending CI confirmation. |
| `50689731582` / `cdb5373` | Windows build **PASSED** | Python suite/build/smoke passed; not Godot export evidence. |
| `50690034956` / `0b67456` | JCK rules **FAILED at campaign balance gate** | Lint, headless checks, 320 encounters, Journey strategic checks, and cross-process save/load passed. Duel check again reported `Stage locked 4 hero 1` after 100 attempts; Python sandbox skipped. |
| `50690034914` / `0b67456` | Godot 3D replay **FAILED** | Replay, animation, fog/RNG, and Mouse walkthrough passed. Native campaign again stopped at `Stage locked 4 hero 1`. Mesa still failed at gesture 51/T32 with the same `!is_inside_tree()` at gesture end, despite the prior `call_deferred` screen refresh; this disproves that as a sufficient fix. Local code now waits a process frame before rebuilding the exchange/world view. |
| `50690034901` / `0b67456` | Windows build **PASSED** | Python suite/build/smoke passed; not Godot export evidence. |

The 4971 parser error was corrected by explicit `Array` annotation in `9c27560`; Godot runtime is available through CI, but not installed locally. On `cdb5373`/`0b67456`, Mesa annotations identify gesture 51 as T32 (“hero meeting and transfer”) and report `!is_inside_tree()` at gesture end, after the input and settle stages. Moving redraws to `call_deferred` did not change the failure on `0b67456`, so that timing change was insufficient. Local code now delays the exchange/world refresh by one complete process frame; this hypothesis awaits a new CI run. Campaign balance acceptance remains failed at `Stage locked 4 hero 1` after 100 attempts. Not release-ready.

## Evidence access boundary

`gh api` can read run/job/check annotations. Downloading the visual job artifact through the documented GitHub API URL redirects to `productionresultssa19.blob.core.windows.net`, which returned `EOF` in this sandbox. `gh run view --log-failed` similarly redirected to `results-receiver.actions.githubusercontent.com` and returned `EOF`. Both hosts are outside the sandbox's outbound-host allowlist. This blocks local retrieval of complete hosted logs/screenshots, **not** execution of workflows. The visual workflow was updated to surface filtered failure context in the GitHub Step Summary; confirm that summary is exposed before treating it as a sufficient replacement for the full artifact.

## Important distinction

CI results above are attached to exact commits and do not test the current uncommitted PHASE D–M source changes. Once those changes are committed to this active branch, run the JCK and Godot workflows again and update this baseline with those new run IDs. Do not treat the prior Windows artifact as a build of the uncommitted source overlay.
