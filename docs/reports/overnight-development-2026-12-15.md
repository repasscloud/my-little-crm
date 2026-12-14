# Overnight development report — 2026-12-15

> Living document, updated after each PR and milestone. Status: **IN PROGRESS**.

## Executive summary

| Item | Value |
|---|---|
| Starting version / commit | 1.1.2+18 · `faffeb9` |
| Final integration commit | _pending_ |
| Issues reviewed | 31 open issues (all of #75's queue, epics #41–#51, #56, #43, #44, #7, #26) |
| New issues filed | 18 (#76–#93) |
| PRs created | _pending_ |

## Mandatory PR merge order

_Interim snapshot — final ordered table at the end of the run._

| PR | Title | Source branch | Target branch | Codex | CI |
|---|---|---|---|---|---|
| [#97](https://github.com/repasscloud/my-little-crm/pull/97) | fix: validate ledger imports before writing (#63, #77) and align memory repositories (#78) | `overnight/a1-import-validation` | `main` | CLEAN @8785ca7 | 4 pass |
| [#102](https://github.com/repasscloud/my-little-crm/pull/102) | fix: atomic party+interaction writes, consistent snapshots and preserved party dates (#74, #76) | `overnight/a2-atomic-writes` | `overnight/a1-import-validation` | CLEAN @b90ebfd | 4 pass |
| [#95](https://github.com/repasscloud/my-little-crm/pull/95) | fix: refresh overdue badge and follow-up groups as time passes (#68) | `overnight/b1-follow-up-clock` | `main` | CLEAN @82becb4 | 4 pass |
| [#100](https://github.com/repasscloud/my-little-crm/pull/100) | feat: undo, open and review completed follow-ups (#82) | `overnight/b2-follow-up-actions` | `overnight/b1-follow-up-clock` | CLEAN @953a424 | 4 pass |
| [#99](https://github.com/repasscloud/my-little-crm/pull/99) | feat: adaptive shell that preserves navigation and drafts across resizes (#64) | `overnight/c1-adaptive-shell` | `main` | CLEAN @7d45fe6 | 4 pass |
| [#96](https://github.com/repasscloud/my-little-crm/pull/96) | feat: bold metadata labels in PDF exports (#59) | `overnight/e1-pdf-labels` | `main` | CLEAN @612e6ce | 4 pass |
| [#104](https://github.com/repasscloud/my-little-crm/pull/104) | fix: party export keeps follow-up times, readable labels and dated file names (#86, #85) | `overnight/e2-export-fixes` | `overnight/e1-pdf-labels` | CLEAN @94e2034 | 4 pass |
| [#98](https://github.com/repasscloud/my-little-crm/pull/98) | ci: platform validation matrix, format checks and CI/doc drift fixes (#73, #90) | `overnight/f1-ci-matrix` | `main` | PENDING @896c73b | 6 pass; 6 pending |
| [#94](https://github.com/repasscloud/my-little-crm/pull/94) | chore(deps): refresh dependencies within current constraints | `overnight/g1-deps` | `main` | PENDING @bf0d0bb | 4 pass |

## Codex review results

_Pending._

## Platform validation matrix

_Pending._

## Build artefacts

_Pending._

## Remaining work

_Pending._

## Release recommendation

_Pending._

## Log

- Plan approved. Baseline on `main` @ `faffeb9`: format clean, `flutter analyze` clean, `flutter test` 120 passed.
- Filed #76–#93, #101, #103 from code review; commented the extended queue on #75 and the encryption split on #44.
- Chain roots opened: A1 #97, B1 #95, C1 #99, E1 #96, F1 #98, G1 #94. Stacked so far: A2 #102, B2 #100, E2 #104.
- Codex: #95 had 1 finding (boundary computed from a fresh clock read), fixed in 82becb4 and resolved; all others clean on first round.
