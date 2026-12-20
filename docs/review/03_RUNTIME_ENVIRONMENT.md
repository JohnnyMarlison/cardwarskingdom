# PROJECT 360° — Godot runtime testing environment

## Status

**Remote Godot 4.4.1 runtime testing is available and has been demonstrated.** The previous statement “runtime unavailable, so GDScript cannot be tested” is now superseded: GitHub Actions successfully installed and ran Godot 4.4.1. A local Godot executable remains unavailable. The access issue is therefore local-only; GitHub CI is the supported route for these tests.

## Exact runtime route

### JCK rules workflow

Workflow: `.github/workflows/jck.yml` (`workflow_dispatch`, `push`). It downloads the official Godot 4.4.1 Linux x86_64 build from `godotengine/godot-builds`, fetches `SHA512-SUMS.txt`, verifies the ZIP with `sha512sum -c`, extracts it, then executes `gdlint` and headless GDScript tests.

On `9c27560`, run [`50684251250`](https://github.com/JohnnyMarlison/cardwarskingdom/actions/runs/50684251250) completed **successfully**:

- Godot install — passed;
- JCK lint — passed;
- headless JCK tests — passed;
- faction matrix — **48** completed cases, no round-limit cases;
- Journey Alpha strategic/end-state checks — passed;
- actual JCK duel scene — passed;
- Python reference sandbox — passed.

This establishes a real Godot runtime path, but does not execute current uncommitted diffs and does not meet the worktree's expanded 320-case target.

### Godot 3D/replay and Mesa workflow

Workflow: `.github/workflows/godot.yml` (`workflow_dispatch`, `push`). The same checksum-verified Godot 4.4.1 binary runs replay, animated scene, fog/RNG, mouse walkthrough, native campaign/balance, AI sandbox, export, ClamAV, native Windows verification, and a separate Mesa/Xvfb visual-smoke job.

On `9c27560`, run [`50684251259`](https://github.com/JohnnyMarlison/cardwarskingdom/actions/runs/50684251259) finished with:

- scene job — **passed** replay, animation, world visual/RNG, mouse walkthrough, campaign/balance, sandbox, Windows export, ClamAV, pack checks and native Windows verification;
- `Valley-Beta-Windows` artifact — **76,584,673 bytes**, available for 14-day workflow retention;
- `Valley-Godot-4.4.1-Pack` artifact — **42,485,155 bytes**;
- separate `visual-smoke` job — **failed**, details in `04_VISUAL_SMOKE_INVESTIGATION.md`.

Diagnostic commit `13ccc25` runs `50684674772` (Godot), `50684674786` (JCK), and `50684674775` (Windows) completed: JCK and Windows passed; the Godot scene job passed all commands but Mesa failed again. The follow-up annotation-export commit `bc78d97` runs `50684958906` (Godot), `50684958860` (JCK), and `50684958867` (Windows) also completed: JCK and Windows passed; scene/export/native verification passed; Mesa failed again. Exact check-run `156398818828` emitted Control scan path and engine-error annotations, but no call stack. These runs test only committed diagnostics, not the uncommitted PHASE D–M overlay.

## Local limitations

- `godot` and `godot4` are absent from `PATH`; executable search under `/home/user`, `/usr/local`, and `/opt` found no Godot binary.
- Godot version in the project is 4.4 / GL Compatibility, so arbitrary third-party binaries or a different major/minor version are not suitable substitutes.
- Previous local download failed during TLS to GitHub release assets. Do not bypass TLS. CI succeeds using a checksum-verified official artifact.
- Full Actions logs and Mesa screenshots are uploaded, but the artifact/log download redirects to `productionresultssa19.blob.core.windows.net` / `results-receiver.actions.githubusercontent.com`, which are outside the sandbox egress allowlist and return `EOF`. The GitHub API itself remains accessible for run state, job steps, and check annotations. The visual workflow now also writes filtered diagnostics to the step summary; verify that output via check-run API on the new run.

## Reproduction commands

From GitHub Actions, choose the existing `JCK rules` or `Godot 3D replay` workflow and use branch `arena/8d63dd10-cardwarskingdom`. The equivalent CI commands include:

```sh
# JCK / campaign headless checks
"$RUNNER_TEMP/godot" --headless --path godot --script res://jck_check.gd
"$RUNNER_TEMP/godot" --headless --path godot --script res://faction_matrix_check.gd
"$RUNNER_TEMP/godot" --headless --path godot --script res://journey_alpha_check.gd

# Full Godot input/replay route (Mesa visual is a separate job)
"$RUNNER_TEMP/godot" --headless --path godot res://arena.tscn -- --check-replay
LIBGL_ALWAYS_SOFTWARE=1 xvfb-run -a "$RUNNER_TEMP/godot" \
  --audio-driver Dummy --path godot -- --check-input --capture
```

The uncommitted interprocess save test, when included in a commit, is run by `tools/check_journey_process_save.sh`; it writes only to a disposable `mktemp` directory. Do not run an unmodified game against a real user save as an audit test.

## Verification boundary

A green CI workflow proves only the commands that the workflow ran at that exact commit. It does not certify the large uncommitted PHASE D–M overlay, user acceptance, or a full campaign. Re-run all relevant workflows after integrating the pending code, and report each workflow separately.
