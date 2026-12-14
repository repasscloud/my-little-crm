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
| [#106](https://github.com/repasscloud/my-little-crm/pull/106) | fix: recoverable startup, pre-migration backups and error logging (#72, #80, #79) | `overnight/a3-recoverable-startup` | `overnight/a2-atomic-writes` | CLEAN @cd882bb | 1 fail; 3 pass |
| [#111](https://github.com/repasscloud/my-little-crm/pull/111) | feat: undo party delete and merge; never resurrect deleted interactions (#81, #103) | `overnight/a4-party-undo` | `overnight/a3-recoverable-startup` | CLEAN @b4b77d7 | 1 fail; 3 pass |
| [#115](https://github.com/repasscloud/my-little-crm/pull/115) | feat: portable local backup and validated restore (#44) | `overnight/a5-backup-restore` | `overnight/a4-party-undo` | CLEAN @d878fdb | 1 fail; 3 pass |
| [#122](https://github.com/repasscloud/my-little-crm/pull/122) | feat: record when a follow-up was completed (schema v5) (#101) | `overnight/a6-completed-at` | `overnight/a5-backup-restore` | CLEAN @df275c6 | 1 fail; 3 pass |
| [#95](https://github.com/repasscloud/my-little-crm/pull/95) | fix: refresh overdue badge and follow-up groups as time passes (#68) | `overnight/b1-follow-up-clock` | `main` | CLEAN @82becb4 | 4 pass |
| [#100](https://github.com/repasscloud/my-little-crm/pull/100) | feat: undo, open and review completed follow-ups (#82) | `overnight/b2-follow-up-actions` | `overnight/b1-follow-up-clock` | CLEAN @953a424 | 4 pass |
| [#108](https://github.com/repasscloud/my-little-crm/pull/108) | feat: offline follow-up reminders with local notifications (#43) | `overnight/b3-reminders` | `overnight/b2-follow-up-actions` | CLEAN @9d4d78c | 4 pass |
| [#121](https://github.com/repasscloud/my-little-crm/pull/121) | feat: option to hide details in reminders (#109) | `overnight/b4-reminder-privacy` | `overnight/b3-reminders` | CLEAN @cb90baa | 4 pass |
| [#99](https://github.com/repasscloud/my-little-crm/pull/99) | feat: adaptive shell that preserves navigation and drafts across resizes (#64) | `overnight/c1-adaptive-shell` | `main` | CLEAN @7d45fe6 | 4 pass |
| [#105](https://github.com/repasscloud/my-little-crm/pull/105) | feat: flexible list/detail panes for Split View and folds (#66) | `overnight/c2-split-panes` | `overnight/c1-adaptive-shell` | CLEAN @63e1b7a | 4 pass |
| [#112](https://github.com/repasscloud/my-little-crm/pull/112) | feat: iPhone Duo closed-display navigation with safe fallback (#65) | `overnight/c3-compact-duo` | `overnight/c2-split-panes` | CLEAN @522758c | 4 pass |
| [#117](https://github.com/repasscloud/my-little-crm/pull/117) | feat: Material 3 light/dark theme, clearer timelines, empty states and accessibility (#70, #84, #83) | `overnight/c4-visual-refresh` | `overnight/c3-compact-duo` | CLEAN @1cc3c6b | 4 pass |
| [#120](https://github.com/repasscloud/my-little-crm/pull/120) | feat: desktop keyboard shortcuts, unsaved-changes guard and date picker fixes (#71, #89) | `overnight/c5-desktop-keys` | `overnight/c4-visual-refresh` | CLEAN @3ba3c10 | 4 pass |
| [#123](https://github.com/repasscloud/my-little-crm/pull/123) | feat: editor keyboard action bar and fold-aware layout (#67) | `overnight/c6-tabletop-editor` | `overnight/c5-desktop-keys` | CLEAN @55f0c7c | 4 pass |
| [#107](https://github.com/repasscloud/my-little-crm/pull/107) | perf: debounced, paged search with clear states and lazy history lists (#69, #87) | `overnight/d1-search` | `overnight/c1-adaptive-shell` | CLEAN @d272f1e | 4 pass |
| [#110](https://github.com/repasscloud/my-little-crm/pull/110) | feat: party list filter, interaction counts and empty-party delete (#88) | `overnight/d2-party-list` | `overnight/d1-search` | CLEAN @4a09360 | 4 pass |
| [#96](https://github.com/repasscloud/my-little-crm/pull/96) | feat: bold metadata labels in PDF exports (#59) | `overnight/e1-pdf-labels` | `main` | CLEAN @612e6ce | 4 pass |
| [#104](https://github.com/repasscloud/my-little-crm/pull/104) | fix: party export keeps follow-up times, readable labels and dated file names (#86, #85) | `overnight/e2-export-fixes` | `overnight/e1-pdf-labels` | CLEAN @94e2034 | 4 pass |
| [#98](https://github.com/repasscloud/my-little-crm/pull/98) | ci: platform validation matrix, format checks and CI/doc drift fixes (#73, #90) | `overnight/f1-ci-matrix` | `main` | CLEAN @d4567fc | 2 fail; 10 pass |
| [#94](https://github.com/repasscloud/my-little-crm/pull/94) | chore(deps): refresh dependencies within current constraints | `overnight/g1-deps` | `main` | CLEAN @bf0d0bb | 4 pass |
| [#114](https://github.com/repasscloud/my-little-crm/pull/114) | test: end-to-end journeys, large-ledger bounds and demo isolation checks | `overnight/h1-integration-tests` | `main` | CLEAN @21ff00a | 4 pass |
| [#119](https://github.com/repasscloud/my-little-crm/pull/119) | fix: multi-word search on Android (FTS4) and journey failures (#118) | `overnight/i1-android-search` | `main` | CLEAN @d05c2e2 | 4 pass |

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
- Filed #76–#93, #101, #103, #109, #113 from code review; commented the extended queue on #75 and the encryption split on #44.
- Chain roots opened: A1 #97, B1 #95, C1 #99, E1 #96, F1 #98, G1 #94. Stacked so far: A2 #102, B2 #100, E2 #104.
- Codex: #95 had 1 finding (boundary computed from a fresh clock read), fixed in 82becb4 and resolved; all others clean on first round.
- Disk filled (~170 MB free) mid-run; freed space by deleting this run's regenerable `build/` outputs only; agents now delete `build/` after builds. No user data touched.
- `iphone_duo` 0.6.0 adopted in C3 (#112) after spike: closed-Duo side column verified on the iPhone Duo simulator (iOS 27.2); open Duo / rotation not drivable (no Simulator.app in this Xcode install) — tracked in #113.
- Codex findings so far: #95 (1), #105 (1), #106 (1), #107 (2), #108 (3 across rounds), #111 (1 P1) — all fixed with regression tests and threads resolved.
- All implementation PRs Codex-clean as of 06:15 ACDT: chains A (#97→#102→#106→#111→#115→#122), B (#95→#100→#108→#121), C (#99→#105→#112→#117→#120→#123), D (#107→#110), E (#96→#104), F1 #98, G1 #94, H1 #114, I1 #119.
- #118 (Android multi-word search broken on released builds) discovered by the new platform matrix; fixed in #119.
- Integration platform-matrix run 49368167012 showed core_journey failures on Linux/Windows/Android on the integration branch — under investigation.
