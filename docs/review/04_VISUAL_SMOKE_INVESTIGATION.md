# PROJECT 360° — Mesa visual-smoke investigation

## Current result

**Mesa visual-smoke PASSED on `7a6ec25`; full Godot 3D replay FAILED at campaign balance.** The Mesa test ran under Godot 4.4.1/Xvfb, not skipped. The prior `!is_inside_tree()` error is resolved in the Mesa job by deferring the town UI refresh outside drag-release dispatch. Campaign acceptance remains blocked separately.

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
| Exact assertion/failure | Historical Mesa error: Godot `Condition "!is_inside_tree()" is true. Returning: Transform2D()` during gesture 51; not reproduced in Mesa check on `7a6ec25` |
| Expected vs actual | `visual-smoke` on `7a6ec25` passed and uploaded artifacts; full Godot workflow failed separately at native campaign balance |
| Scene/UI state | Gesture 51/T32 enters town/hero transfer; `7a6ec25` visual smoke passed after deferred redraw |
| Renderer / viewport | Mesa software GL under Xvfb; requested input run uses 1680×720 in the shared workflow and screenshot plan includes multiple menu/board states |
| Parent visibility / canvas layers | Not proven at exact prior call; avoid inferring from startup messages |
| Screenshot before/at error | `7a6ec25` visual-smoke uploaded artifacts successfully; artifact content not inspected here |
| Primary root cause | Synchronous town screen rebuild during drag release was the callback path implicated by stage markers; one-frame deferred refresh correlates with Mesa pass |
| Fix | Defer the post-transfer town refresh by a process frame; Mesa regression job passed on `7a6ec25` |
| Regression test | Mesa `visual-smoke` check passed on `7a6ec25`; the overall scene/campaign gate is still failed |

## Required next action

1. Prior trace narrowed the Mesa issue to `T33 drag-release-push-begin` on `78dafa4`. `Rank._drop_data()` emitted `transfer`; `Hub._transfer()` updated the model and synchronously called `_town(castle)` during release dispatch, detaching the dragged controls. Deferring that refresh by one process frame in `7a6ec25` correlated with a passing Mesa visual-smoke job and uploaded artifacts. Do not remove error assertions.
2. Investigate and fix the independent campaign balance blocker `Stage locked 4 hero 1`; latest summary is `[1, 0, 0]` wins in 100 level-5 trials. The local Ice King rush-cadence experiment is unvalidated and must not be treated as an acceptance pass.
3. Rerun the complete Godot 3D and JCK workflows. Track Mesa, campaign balance, Python sandbox skips, save/load smoke, and Windows build separately. Maintain no release-readiness claim until open checkpoints, persistence, and gameplay smoke/playthrough are independently accepted.
4. Push only to `arena/8d63dd10-cardwarskingdom`; preserve error detection and do not force UI state or weaken thresholds as a workaround.
