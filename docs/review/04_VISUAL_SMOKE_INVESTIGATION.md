# PROJECT 360° — Mesa visual-smoke investigation

## Current result

**FAILED / ROOT CAUSE NOT YET ESTABLISHED.** The Mesa test actually ran under Godot 4.4.1/Xvfb; this is not a skipped or missing runtime. The scene job was green, but the separate Mesa visual-smoke job failed on commit `9c27560`.

- Run: [`50684251259`](https://github.com/JohnnyMarlison/cardwarskingdom/actions/runs/50684251259)
- Exact commit: `9c27560694b9897381802786fa787946e30caba8`
- Mesa job: `visual-smoke`, check-run/job `156396567102`
- Command: `LIBGL_ALWAYS_SOFTWARE=1 timeout 420 xvfb-run -a Godot_v4.4.1 --audio-driver Dummy --path godot -- --check-input --capture`
- Expected: process exit 0, marker `INPUT_OK`, no Godot `ERROR:`, all requested screenshot files nonempty.
- Actual: `visual-smoke` failed due one or more Godot errors. The GitHub check annotations identify a repeated engine condition while processing diagnostic gesture 51:

```text
VISUAL_GESTURE_BEGIN id=51 position=(640.0, 668.0) target=(0.0, 0.0) button=1 caller=?:-1
ERROR: Condition "!is_inside_tree()" is true. Returning: Transform2D()
```

This is the exact observed failure, not yet the primary cause. The preceding gesture call had an incomplete caller marker; the annotation does not expose the native call stack or the complete scene state. Do not equate the diagnostic context with proof that the game itself, rather than the test's hit-control scan, raised the condition.

## Confirmed upstream failure and repair

Run [`50684047957`](https://github.com/JohnnyMarlison/cardwarskingdom/actions/runs/50684047957), commit `4971a0b`, had a different P0 compile failure at `godot/input_check.gd:96`: Godot could not infer the type of `controls`. This also caused the Mouse walkthrough to time out (exit 124). The fix `var controls: Array = ...` was committed as `9c27560`.

After that fix, run `50684251259` reported **Mouse walkthrough PASSED** and the entire Godot scene job passed (replay, animation, fog/RNG, campaign, AI sandbox, Windows export and native Windows verification). The Mesa-only `!is_inside_tree()` failure remained. Thus the original compile/timeout failure is fixed; the outstanding visual transform failure is separate.

## Diagnostics added; results pending

Commits `13ccc25` and `bc78d97`:

- mark each visible, attached Control immediately before and after `get_global_rect()` during gesture 51;
- filter invalid/queued-for-deletion/detached/invisible controls before the scan;
- try a Step Summary and emit selected trace lines as GitHub annotations without changing any acceptance assertion.

Exact results:

- `50684674772` Mesa failed; scene job passed.
- `50684958906`, visual job check-run `156398818828`, Mesa failed again; scene/export/native job passed.
- The check annotations expose scan paths under `/root/Duel/@CanvasLayer@52/@Control@201` (including a full-size Panel and nearby Button/Label) and repeat the same Transform2D error. This records which UI controls the scanner reaches; it does **not** identify the original caller or prove the scanner is the source.
- GitHub check-run output has no summary text; full artifact still cannot be downloaded from the allowed network. Current trace is insufficient to establish whether the failing transform is in hit-test position calculation, input processing, or diagnostic enumeration. Root cause remains **OPEN**.

No assertion was removed or weakened.

## Evidence retrieval boundary

The workflow uploaded artifact `Mesa-Visual-Diagnostics-50684251259` (artifact ID `17389975609`, 15,573,401 bytes), including `visual.log`, screenshots and failure JSON. `gh run download` failed after the API redirected to `productionresultssa19.blob.core.windows.net` (EOF); `gh run view --log-failed` similarly redirected to `results-receiver.actions.githubusercontent.com` (EOF). These endpoints are outside the configured network allowlist. `api.github.com` exposes check annotations. The Step Summary attempt returned null `output.summary` in the check-run API; selected trace annotations do return, but their count/order truncated the earlier stack line. This is an evidence-download restriction, not an explanation of the Godot error.

## Investigation status table

| Field | Current evidence |
|---|---|
| Exact assertion/failure | Godot `Condition "!is_inside_tree()" is true. Returning: Transform2D()` during gesture 51 |
| Expected vs actual | Visual route should finish with exit 0 / `INPUT_OK` and no engine errors; actual Mesa job failed with engine errors |
| Scene/UI state | The earlier run reached the live-match gesture route; exact gesture-51 scene state remains unavailable pending step summary |
| Renderer / viewport | Mesa software GL under Xvfb; requested input run uses 1680×720 in the shared workflow and screenshot plan includes multiple menu/board states |
| Parent visibility / canvas layers | Not yet proven at the exact failing call; do not infer from prior startup messages |
| Screenshot before/at error | Artifact upload confirmed; local artifact download blocked. New run summary/artifact is pending. |
| Primary root cause | **OPEN** |
| Fix | **Not yet established**; instrumentation commit is diagnostic only |
| Regression test | Existing Mesa workflow itself, unchanged assertions; a passing rerun at the fixed code is required |

## Required next action

1. Baseline `bc78d97` is complete; its run `50684958906` failed Mesa and annotations prove the scan executes, but no stack/caller is exposed and the root remains unknown. On `3fc28fb`, run `50685509798` found a GDScript parse error before the Mesa gate: `jck_duel.gd:556` could not infer `source_blocked`, so Mouse walkthrough timed out at 124 and later scene checks were skipped. The separate Mesa job status was still in progress at last API poll.
2. On `cdb5373` through `784dd63`, Mouse walkthrough passed and Mesa reached gesture 51, identified as T32 (“hero meeting and transfer”). Evidence: hub visible, panel hidden, chapter 4, lesson 0; 44 Controls enumerated; pressed/released input pushes, frames, and settle frame completed; repeated `!is_inside_tree()` errors surfaced at `gesture-end`. The capture’s GDScript call-stack marker was empty. Through `784dd63`, only `hero-transfer-ui world-refresh-begin` was reported; `_world` entry markers did not surface, so the exact call/return path remains unknown. Earlier `call_deferred` and one-frame-delay edits did not change the error and were reverted. Current local code adds a distinct marker immediately before `_world()`, a T32 post-gesture checkpoint, T33 entry plus `_town()` rebuild/frame markers, state/branch markers, and refresh substage boundaries. Error assertions remain enabled.
3. Once the actual caller is known, add a narrow regression assertion and repair that source. Do not remove the error detector, increase timeout as a workaround, force UI state, or claim a pass when the process lacks `INPUT_OK`.
4. Push only to `arena/8d63dd10-cardwarskingdom`; rerun the complete Godot 3D workflow and confirm Mesa `visual-smoke` success plus required screenshots.
