# PROJECT 360° — requirements traceability matrix

**Scope:** canonical list ALPHA-001…ALPHA-040 from PROJECT 360° §05. Machine-readable files:

- [`reports/project_review/requirements_matrix.json`](../../reports/project_review/requirements_matrix.json)
- [`reports/project_review/requirements_matrix.csv`](../../reports/project_review/requirements_matrix.csv)

Each row records source, expected and observed behavior, separate implementation/integration/test/runtime/UI/visual/persistence/human/art statuses, files, scenes, tests, commit evidence, remaining gap, proposed action, dependencies and acceptance criteria.

## Snapshot rules and totals

- Evidence baseline is exact runtime-tested commit `9c27560`; it does **not** include the current uncommitted PHASE D–M overlay.
- `13ccc25` adds only diagnostic changes; its latest Mesa evidence must be read before updating the relevant row.
- Counts below are statuses assigned per requirement, **not a completion percentage**.
- Implementation: 18 `IMPLEMENTED`, 22 `PARTIAL`.
- Integration: 35 `CONNECTED`, 4 `VERIFIED`, 1 `ISOLATED`.
- Logic tests: 31 `PASSED`, 8 `NOT_TESTED`, 1 `FAILED`.
- Runtime tests: 29 `VERIFIED`, 10 `NOT_TESTED`, 1 `FAILED`.
- UI tests: 20 `PASSED`, 19 `NOT_TESTED`, 1 `FAILED`.
- Visual: 1 `FAILED` (ALPHA-030), 38 `NOT_TESTED`, 1 `NOT_APPLICABLE`.
- Persistence: all 40 rows are `NOT_TESTED` as a separately audited cross-restart property. Existing terminal and day logic tests do not prove persistence.
- Human acceptance: all 40 `NOT_REVIEWED`.

## Interpretation

The existing project has real implementation and CI evidence: 4.4.1 JCK/runtime suites and full scene workflow passed on `9c27560`; the Mesa visual-smoke failed. “Implemented” means code exists, not that all acceptance criteria are met. “Runtime verified” means a named test exercised that subsystem on the cited commit; it is not a full user campaign. `NOT_TESTED` is retained when available evidence does not cover the criterion. No all-clear or release state is implied.

## High-priority open rows

- **ALPHA-024 / 037:** save/load process restart and legacy compatibility — no runtime result yet.
- **ALPHA-030:** Mesa visual smoke — confirmed failed at gesture 51; exact root still open.
- **ALPHA-034:** full campaign — not executed through normal UI to a natural terminal state.
- **ALPHA-040:** release candidate — not prepared or accepted.
- **ALPHA-015 / 017 / 039:** some creature identity/art mapping and full 100-slot semantics remain unresolved.
- **ALPHA-018 / 031:** tested faction matrix is 48 games on baseline; the 320-case target in the current worktree is not run on the committed source.

Use the JSON file as the canonical field-level record. Update each row only when there is new exact-commit evidence; do not bulk-convert statuses based on a green unrelated workflow.
