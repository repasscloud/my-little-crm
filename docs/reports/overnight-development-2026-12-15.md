# Overnight development report — 2026-12-15

> Status: **COMPLETE, with open items** (see [Remaining work](#remaining-work)). Nothing has been merged, released, tagged, signed, uploaded or deployed.

## Executive summary

| Item | Value |
| --- | --- |
| Starting version / commit | 1.1.2+18 · `faffeb9` (unchanged; CHANGELOG entries are under `[Unreleased]`) |
| Final integration commit | `27c4ded` on `overnight/integration-2026-12-15` (pushed; no PR; never merge it) |
| Issues reviewed | 31 open issues (#75's whole queue, epics #41–#51, #56, #43, #44, #7, #26) |
| New issues filed | 26: #76–#93, #101, #103, #109, #113, #116, #118, #125 |
| PRs opened | 24 implementation PRs + this report PR (Z) |
| Codex | Every PR reviewed by Codex; 17 findings across 10 PRs, all fixed with regression tests and threads resolved. Status per PR is in the [Codex table](#codex-review-results). |
| Tests | `flutter test` on the integration branch: **627 passed, 1 skipped** (baseline on `main`: 120) |
| Platform CI on integration | Linux, Windows, macOS, Android API 34 and API 35 integration journeys pass. iOS simulator: ⚠️ CI run: the test tool never connects to the app (bisected to B3's notification-delegate line, #125). Locally on iOS 27.2: core_journey 6/6 passes |

What changed, by area:

- **Data integrity (chain A).** Imports are validated before any write. Writes are atomic. Startup can recover after an error, without ever resetting the database. Each schema upgrade first makes an automatic single-file copy of the database. Party delete and merge can be undone. Portable `.crmbackup` backups, with a restore that is validated before it swaps anything in and rolls back on failure. Schema v5 records when each follow-up was completed.
- **Follow-ups (chain B).** The overdue badge and the follow-up groups refresh as time passes, with no polling. Completing a follow-up can be undone, completed follow-ups can be opened, and there is a "Recently completed" list. Offline reminders through local notifications, with an option to hide record details in them.
- **Layout and iPhone Duo (chains C and D).**
  - The adaptive shell keeps your place across resizes.
  - List and detail panes adjust to Split View.
  - On the iPhone Duo closed display, navigation sits in the side column (`iphone_duo` 0.6.0).
  - New Material 3 light and dark theme, plus accessibility fixes.
  - Desktop shortcuts and a warning before discarding unsaved edits.
  - Editor keyboard bar and fold-aware layout.
  - Debounced, paged search; lazy lists; the party list gains a filter and counts.
- **Export (chain E).** Bold labels in PDFs. Party exports keep follow-up times and get readable labels and dated file names.
- **Platform and CI (F1, H1, I1, G1).**
  - New platform matrix covering Windows, Linux, macOS, the Android emulator and the iOS simulator.
  - New journey tests, large-ledger tests and demo-isolation tests.
  - The matrix found **#118**: multi-word search was broken on Android in released builds. Fixed in #119.
  - Dependencies refreshed.

## Mandatory PR merge order

Merge **in this order, using merge commits (not squash)**. The order is the one the integration branch used. Every conflict between chains has already been resolved once there, and `docs/reports/INTEGRATION-NOTES.md` on that branch records each resolution. Where a later PR conflicts with `main`, use the integration branch's version of the file as the reference.

| Merge order | PR | Title | Source branch | Target branch | Depends on | Codex status | CI status | Issues addressed |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | [#97](https://github.com/repasscloud/my-little-crm/pull/97) | fix: validate ledger imports before writing (#63, #77) and align memory repositories (#78) | `overnight/a1-import-validation` | `main` | — | ✅ clean @`8785ca7` | ✅ pass | Closes [#63](https://github.com/repasscloud/my-little-crm/issues/63), Closes [#77](https://github.com/repasscloud/my-little-crm/issues/77), Closes [#78](https://github.com/repasscloud/my-little-crm/issues/78) |
| 2 | [#102](https://github.com/repasscloud/my-little-crm/pull/102) | fix: atomic party+interaction writes, consistent snapshots and preserved party dates (#74, #76) | `overnight/a2-atomic-writes` | `overnight/a1-import-validation` | [#97](https://github.com/repasscloud/my-little-crm/pull/97) | ✅ clean @`b90ebfd` | ✅ pass | Closes [#74](https://github.com/repasscloud/my-little-crm/issues/74), Closes [#76](https://github.com/repasscloud/my-little-crm/issues/76) |
| 3 | [#106](https://github.com/repasscloud/my-little-crm/pull/106) | fix: recoverable startup, pre-migration backups and error logging (#72, #80, #79) | `overnight/a3-recoverable-startup` | `overnight/a2-atomic-writes` | [#102](https://github.com/repasscloud/my-little-crm/pull/102) | ✅ clean @`72464b4` | ✅ pass | Closes [#72](https://github.com/repasscloud/my-little-crm/issues/72), Closes [#79](https://github.com/repasscloud/my-little-crm/issues/79), Closes [#80](https://github.com/repasscloud/my-little-crm/issues/80) |
| 4 | [#111](https://github.com/repasscloud/my-little-crm/pull/111) | feat: undo party delete and merge; never resurrect deleted interactions (#81, #103) | `overnight/a4-party-undo` | `overnight/a3-recoverable-startup` | [#106](https://github.com/repasscloud/my-little-crm/pull/106) | ✅ clean @`5557cb4` | ✅ pass | Closes [#81](https://github.com/repasscloud/my-little-crm/issues/81), Closes [#103](https://github.com/repasscloud/my-little-crm/issues/103) |
| 5 | [#95](https://github.com/repasscloud/my-little-crm/pull/95) | fix: refresh overdue badge and follow-up groups as time passes (#68) | `overnight/b1-follow-up-clock` | `main` | — | ✅ clean @`82becb4` | ✅ pass | Closes [#68](https://github.com/repasscloud/my-little-crm/issues/68) |
| 6 | [#100](https://github.com/repasscloud/my-little-crm/pull/100) | feat: undo, open and review completed follow-ups (#82) | `overnight/b2-follow-up-actions` | `overnight/b1-follow-up-clock` | [#95](https://github.com/repasscloud/my-little-crm/pull/95) | ✅ clean @`953a424` | ✅ pass | Closes [#82](https://github.com/repasscloud/my-little-crm/issues/82), Refs [#68](https://github.com/repasscloud/my-little-crm/issues/68) |
| 7 | [#108](https://github.com/repasscloud/my-little-crm/pull/108) | feat: offline follow-up reminders with local notifications (#43) | `overnight/b3-reminders` | `overnight/b2-follow-up-actions` | [#100](https://github.com/repasscloud/my-little-crm/pull/100) | ✅ clean @`9d4d78c` | ✅ pass | Refs [#43](https://github.com/repasscloud/my-little-crm/issues/43) |
| 8 | [#99](https://github.com/repasscloud/my-little-crm/pull/99) | feat: adaptive shell that preserves navigation and drafts across resizes (#64) | `overnight/c1-adaptive-shell` | `main` | — | ✅ clean @`7d45fe6` | ✅ pass | Closes [#64](https://github.com/repasscloud/my-little-crm/issues/64), Refs [#56](https://github.com/repasscloud/my-little-crm/issues/56) |
| 9 | [#107](https://github.com/repasscloud/my-little-crm/pull/107) | perf: debounced, paged search with clear states and lazy history lists (#69, #87) | `overnight/d1-search` | `overnight/c1-adaptive-shell` | [#99](https://github.com/repasscloud/my-little-crm/pull/99) | ✅ clean @`d272f1e` | ✅ pass | Closes [#69](https://github.com/repasscloud/my-little-crm/issues/69), Closes [#87](https://github.com/repasscloud/my-little-crm/issues/87) |
| 10 | [#110](https://github.com/repasscloud/my-little-crm/pull/110) | feat: party list filter, interaction counts and empty-party delete (#88) | `overnight/d2-party-list` | `overnight/d1-search` | [#107](https://github.com/repasscloud/my-little-crm/pull/107) | ✅ clean @`4a09360` | ✅ pass | Refs [#7](https://github.com/repasscloud/my-little-crm/issues/7), Refs [#43](https://github.com/repasscloud/my-little-crm/issues/43), Refs [#88](https://github.com/repasscloud/my-little-crm/issues/88) |
| 11 | [#105](https://github.com/repasscloud/my-little-crm/pull/105) | feat: flexible list/detail panes for Split View and folds (#66) | `overnight/c2-split-panes` | `overnight/c1-adaptive-shell` | [#99](https://github.com/repasscloud/my-little-crm/pull/99) | ✅ clean @`63e1b7a` | ✅ pass | Closes [#66](https://github.com/repasscloud/my-little-crm/issues/66), Refs [#56](https://github.com/repasscloud/my-little-crm/issues/56) |
| 12 | [#112](https://github.com/repasscloud/my-little-crm/pull/112) | feat: iPhone Duo closed-display navigation with safe fallback (#65) | `overnight/c3-compact-duo` | `overnight/c2-split-panes` | [#105](https://github.com/repasscloud/my-little-crm/pull/105) | ✅ clean @`522758c` | ✅ pass | Closes [#65](https://github.com/repasscloud/my-little-crm/issues/65), Refs [#56](https://github.com/repasscloud/my-little-crm/issues/56) |
| 13 | [#96](https://github.com/repasscloud/my-little-crm/pull/96) | feat: bold metadata labels in PDF exports (#59) | `overnight/e1-pdf-labels` | `main` | — | ✅ clean @`612e6ce` | ✅ pass | Closes [#59](https://github.com/repasscloud/my-little-crm/issues/59) |
| 14 | [#104](https://github.com/repasscloud/my-little-crm/pull/104) | fix: party export keeps follow-up times, readable labels and dated file names (#86, #85) | `overnight/e2-export-fixes` | `overnight/e1-pdf-labels` | [#96](https://github.com/repasscloud/my-little-crm/pull/96) | ✅ clean @`94e2034` | ✅ pass | Closes [#85](https://github.com/repasscloud/my-little-crm/issues/85), Closes [#86](https://github.com/repasscloud/my-little-crm/issues/86) |
| 15 | [#94](https://github.com/repasscloud/my-little-crm/pull/94) | chore(deps): refresh dependencies within current constraints | `overnight/g1-deps` | `main` | — | ✅ clean @`bf0d0bb` | ✅ pass | — |
| 16 | [#114](https://github.com/repasscloud/my-little-crm/pull/114) | test: end-to-end journeys, large-ledger bounds and demo isolation checks | `overnight/h1-integration-tests` | `main` | — | ✅ clean @`21ff00a` | ✅ pass | Refs [#7](https://github.com/repasscloud/my-little-crm/issues/7) |
| 17 | [#98](https://github.com/repasscloud/my-little-crm/pull/98) | ci: platform validation matrix, format checks and CI/doc drift fixes (#73, #90) | `overnight/f1-ci-matrix` | `main` | — | ✅ clean @`d4567fc` | ✅ validation pass; ⚠️ label-matrix Android red at d4567fc = app bug #118 (fixed by #119; green on integration) | Closes [#73](https://github.com/repasscloud/my-little-crm/issues/73), Closes [#90](https://github.com/repasscloud/my-little-crm/issues/90), Refs [#7](https://github.com/repasscloud/my-little-crm/issues/7) |
| 18 | [#119](https://github.com/repasscloud/my-little-crm/pull/119) | fix: multi-word search on Android (FTS4) and journey failures (#118) | `overnight/i1-android-search` | `main` | — | ✅ clean @`d05c2e2` | ✅ pass | Closes [#118](https://github.com/repasscloud/my-little-crm/issues/118), Refs [#7](https://github.com/repasscloud/my-little-crm/issues/7) |
| 19 | [#115](https://github.com/repasscloud/my-little-crm/pull/115) | feat: portable local backup and validated restore (#44) | `overnight/a5-backup-restore` | `overnight/a4-party-undo` | [#111](https://github.com/repasscloud/my-little-crm/pull/111) | ✅ clean @`afbffae` | ✅ pass | Closes [#116](https://github.com/repasscloud/my-little-crm/issues/116), Refs [#44](https://github.com/repasscloud/my-little-crm/issues/44) |
| 20 | [#122](https://github.com/repasscloud/my-little-crm/pull/122) | feat: record when a follow-up was completed (schema v5) (#101) | `overnight/a6-completed-at` | `overnight/a5-backup-restore` | [#115](https://github.com/repasscloud/my-little-crm/pull/115) | ✅ clean @`a693213` | ✅ pass | Closes [#101](https://github.com/repasscloud/my-little-crm/issues/101) |
| 21 | [#121](https://github.com/repasscloud/my-little-crm/pull/121) | feat: option to hide details in reminders (#109) | `overnight/b4-reminder-privacy` | `overnight/b3-reminders` | [#108](https://github.com/repasscloud/my-little-crm/pull/108) | ✅ clean @`cb90baa` | ✅ pass | Closes [#109](https://github.com/repasscloud/my-little-crm/issues/109), Refs [#43](https://github.com/repasscloud/my-little-crm/issues/43) |
| 22 | [#117](https://github.com/repasscloud/my-little-crm/pull/117) | feat: Material 3 light/dark theme, clearer timelines, empty states and accessibility (#70, #84, #83) | `overnight/c4-visual-refresh` | `overnight/c3-compact-duo` | [#112](https://github.com/repasscloud/my-little-crm/pull/112) | ✅ clean @`1cc3c6b` | ✅ pass | Closes [#70](https://github.com/repasscloud/my-little-crm/issues/70), Closes [#83](https://github.com/repasscloud/my-little-crm/issues/83), Closes [#84](https://github.com/repasscloud/my-little-crm/issues/84), Refs [#56](https://github.com/repasscloud/my-little-crm/issues/56) |
| 23 | [#120](https://github.com/repasscloud/my-little-crm/pull/120) | feat: desktop keyboard shortcuts, unsaved-changes guard and date picker fixes (#71, #89) | `overnight/c5-desktop-keys` | `overnight/c4-visual-refresh` | [#117](https://github.com/repasscloud/my-little-crm/pull/117) | ✅ clean @`3ba3c10` | ✅ pass | Closes [#71](https://github.com/repasscloud/my-little-crm/issues/71), Closes [#89](https://github.com/repasscloud/my-little-crm/issues/89), Refs [#56](https://github.com/repasscloud/my-little-crm/issues/56) |
| 24 | [#123](https://github.com/repasscloud/my-little-crm/pull/123) | feat: editor keyboard action bar and fold-aware layout (#67) | `overnight/c6-tabletop-editor` | `overnight/c5-desktop-keys` | [#120](https://github.com/repasscloud/my-little-crm/pull/120) | ✅ clean @`55f0c7c` | ✅ pass | Refs [#56](https://github.com/repasscloud/my-little-crm/issues/56), Refs [#67](https://github.com/repasscloud/my-little-crm/issues/67) |
| 25 | [#124](https://github.com/repasscloud/my-little-crm/pull/124) | docs: overnight report, consolidated CHANGELOG and README (merge last) | `overnight/z-report` | `main` | all above | see PR | see PR | Refs #75 |

The Z report PR is merged last. Its CHANGELOG and README describe files that exist only after the other PRs merge.

## Dependency diagram

```mermaid
graph LR
  main((main))
  main --> A1["#97 A1 import validation"] --> A2["#102 A2 atomic writes"] --> A3["#106 A3 recoverable startup"] --> A4["#111 A4 party undo"] --> A5["#115 A5 backup/restore"] --> A6["#122 A6 completed_at v5"]
  main --> B1["#95 B1 follow-up clock"] --> B2["#100 B2 follow-up actions"] --> B3["#108 B3 reminders"] --> B4["#121 B4 reminder privacy"]
  main --> C1["#99 C1 adaptive shell"] --> C2["#105 C2 split panes"] --> C3["#112 C3 compact Duo"] --> C4["#117 C4 theme + a11y"] --> C5["#120 C5 desktop keys"] --> C6["#123 C6 keyboard bar / fold"]
  C1 --> D1["#107 D1 search + lazy lists"] --> D2["#110 D2 party list"]
  main --> E1["#96 E1 PDF labels"] --> E2["#104 E2 export fixes"]
  main --> G1["#94 G1 deps"]
  main --> H1["#114 H1 integration tests"]
  main --> F1["#98 F1 CI matrix"]
  main --> I1["#119 I1 Android search"]
  main --> Z["Z report + CHANGELOG/README (last)"]
```

## Merge, retarget and rebase guidance

- **Use merge commits.** Each stacked PR targets its parent's branch. When the parent merges into `main` and its branch is deleted ("Automatically delete head branches", or by hand), GitHub retargets the child PR to `main`. Because the parent's commits are then on `main` unchanged, the child's diff shows only its own commits and needs no rebase.
- **Before merging a retargeted child,** check that its base now reads `main`. If GitHub did not retarget it, which happens when the branch was not deleted, use **Edit → base → main**, or run `gh pr edit <N> --base main`.
- **Squash merging is not recommended.** It rewrites the parent's commits into one new commit, so every child still carries the original commits and shows them again, often with conflicts. If you squash anyway, rebase each child after its parent merges:
  ```sh
  git fetch origin
  git checkout overnight/<child>
  git rebase --onto origin/main origin/overnight/<old-parent> overnight/<child>
  git push --force-with-lease
  ```
  Example: `git rebase --onto origin/main origin/overnight/a1-import-validation overnight/a2-atomic-writes`. Then repeat for the next PR down that chain. Every squash merge also needs Codex and CI to run again on the rebased child.
- **Conflicts between chains.** Chains A, B, C, D and E all touch `app_database.dart`, `crm_service.dart`, `main.dart` and some screens. Merging in the table's order reproduces the integration branch's sequence. For each conflict:
  - Take the integration branch's resolution: `git checkout origin/overnight/integration-2026-12-15 -- <file>`.
  - Then run `flutter test`.
  - The integration-only fix commits (`67fb8f4`, `b751a45`, `19af30c`, `62d374f`, `ed5bf2a`, and `67fb49f` for the A3 test) contain test and API reconciliations that must come along with the conflicting merge. INTEGRATION-NOTES.md explains each one.
- **Never merge** the integration branch, and never merge its `ci(integration-only)` commit, which adds a push trigger to `platform-matrix.yml`.
- **Branch protection.** After F1 merges, consider making the four `Flutter validation` checks required. This is a repository setting, so I did not change it.
- **Release trigger.** None of these merges is a `release` commit, so merging does not publish anything. Version and tag remain your call.

## Codex review results

Codex (`chatgpt-codex-connector`) reviewed every PR. A PR counts as clean only when Codex's review-state marker names the PR's current head commit with no findings, and no review threads are unresolved.

| PR | Rounds | Findings | Resolved | Unresolved | Latest reviewed SHA | Status |
| --- | --- | --- | --- | --- | --- | --- |
| [#94](https://github.com/repasscloud/my-little-crm/pull/94) | 1 | 0 | 0 | 0 | `bf0d0bb` | ✅ CLEAN |
| [#95](https://github.com/repasscloud/my-little-crm/pull/95) | 2 | 1 | 1 | 0 | `82becb4` | ✅ CLEAN |
| [#96](https://github.com/repasscloud/my-little-crm/pull/96) | 1 | 0 | 0 | 0 | `612e6ce` | ✅ CLEAN |
| [#97](https://github.com/repasscloud/my-little-crm/pull/97) | 1 | 0 | 0 | 0 | `8785ca7` | ✅ CLEAN |
| [#98](https://github.com/repasscloud/my-little-crm/pull/98) | 2 | 1 | 1 | 0 | `d4567fc` | ✅ CLEAN |
| [#99](https://github.com/repasscloud/my-little-crm/pull/99) | 1 | 0 | 0 | 0 | `7d45fe6` | ✅ CLEAN |
| [#100](https://github.com/repasscloud/my-little-crm/pull/100) | 1 | 0 | 0 | 0 | `953a424` | ✅ CLEAN |
| [#102](https://github.com/repasscloud/my-little-crm/pull/102) | 1 | 0 | 0 | 0 | `b90ebfd` | ✅ CLEAN |
| [#104](https://github.com/repasscloud/my-little-crm/pull/104) | 1 | 0 | 0 | 0 | `94e2034` | ✅ CLEAN |
| [#105](https://github.com/repasscloud/my-little-crm/pull/105) | 2 | 1 | 1 | 0 | `63e1b7a` | ✅ CLEAN |
| [#106](https://github.com/repasscloud/my-little-crm/pull/106) | 3 | 1 | 1 | 0 | `72464b4` | ✅ CLEAN |
| [#107](https://github.com/repasscloud/my-little-crm/pull/107) | 2 | 2 | 2 | 0 | `d272f1e` | ✅ CLEAN |
| [#108](https://github.com/repasscloud/my-little-crm/pull/108) | 4 | 3 | 3 | 0 | `9d4d78c` | ✅ CLEAN |
| [#110](https://github.com/repasscloud/my-little-crm/pull/110) | 1 | 0 | 0 | 0 | `4a09360` | ✅ CLEAN |
| [#111](https://github.com/repasscloud/my-little-crm/pull/111) | 3 | 1 | 1 | 0 | `5557cb4` | ✅ CLEAN |
| [#112](https://github.com/repasscloud/my-little-crm/pull/112) | 1 | 0 | 0 | 0 | `522758c` | ✅ CLEAN |
| [#114](https://github.com/repasscloud/my-little-crm/pull/114) | 1 | 0 | 0 | 0 | `21ff00a` | ✅ CLEAN |
| [#115](https://github.com/repasscloud/my-little-crm/pull/115) | 4 | 3 | 3 | 0 | `afbffae` | ✅ CLEAN |
| [#117](https://github.com/repasscloud/my-little-crm/pull/117) | 1 | 0 | 0 | 0 | `1cc3c6b` | ✅ CLEAN |
| [#119](https://github.com/repasscloud/my-little-crm/pull/119) | 1 | 0 | 0 | 0 | `d05c2e2` | ✅ CLEAN |
| [#120](https://github.com/repasscloud/my-little-crm/pull/120) | 2 | 2 | 2 | 0 | `3ba3c10` | ✅ CLEAN |
| [#121](https://github.com/repasscloud/my-little-crm/pull/121) | 3 | 2 | 2 | 0 | `cb90baa` | ✅ CLEAN |
| [#122](https://github.com/repasscloud/my-little-crm/pull/122) | 2 | 0 | 0 | 0 | `a693213` | ✅ CLEAN |
| [#123](https://github.com/repasscloud/my-little-crm/pull/123) | 1 | 0 | 0 | 0 | `55f0c7c` | ✅ CLEAN |

Notable findings:
- **#111 (P1):** Undo after leaving the screen read state that had already been disposed.
- **#115 (P1):** `VACUUM INTO` fails on SQLite older than 3.27 (Android 7–10). A consistent fallback was added.
- **#115:** a structurally valid backup with an incomplete schema could replace a working ledger. Restore now validates the schema and the write path first.
- **#108:** three rounds on how Android delivers inexact reminders and handles capacity.
- **#121:** two rounds on races when saving settings.

## Platform validation matrix

Legend: ✅ verified · ⚠️ partial · ❌ not verified (no device, simulator or runner available, or not attempted).

| Platform | Build | Automated (unit/widget) | Integration | Visual | Limitations / remaining manual testing |
| --- | --- | --- | --- | --- | --- |
| Android | ✅ CI debug APK (run 49376657521) | ✅ host `flutter test` | ✅ CI emulator API 34 and 35: journey tests pass on integration `27c4ded` | ❌ no screenshots | Notification permission prompt and delivery on a device. Backup on Android 7–10: the fallback is unit-tested only (#116). Multi-word search fix (#119) verified only through the emulator journey. |
| iPhone | ✅ local and CI simulator builds | ✅ | ⚠️ local iOS 27.2 simulator: core_journey 6/6 on the integration code. ❌ CI (iOS 18.5): the tool never connects to the VM service; bisected to B3's notification-delegate line (#125) | ⚠️ C4 iPhone simulator screenshots, light and dark | Notification prompt and tap-to-open on a device. |
| iPhone Duo closed | ✅ simulator build (iOS 27.2 runtime) | ✅ Duo layout widget tests (C3, C6) | ❌ | ✅ simulator screenshots: side column (C3), editor with keyboard bar (C6) | Real device. |
| iPhone Duo open | ✅ (same build) | ✅ simulated fold tests | ❌ | ❌ Can't be driven: this Xcode 27.2 install has no Simulator.app, so no rotate or fold | #113 (open column and fold divider), #67 native acceptance. |
| iPad | ✅ (same as the iOS build) | ✅ split-pane and resize widget tests (C1/C2) | ❌ | ❌ The iPad simulator was deleted to free disk space | Split View and Slide Over by hand. |
| macOS | ✅ CI debug, unsigned, arm64 runner | ✅ | ✅ local (integration branch): core_journey 6/6, ledger_journeys 3/3. ✅ CI | ⚠️ widget-test captures at 1280×800 (C4) | Keyboard shortcuts by hand. Reminders on macOS (`reminders_native_test` not run, so as not to use the real app's notification identity). |
| Windows | ✅ CI unsigned | ✅ (on Linux and macOS hosts) | ✅ CI core_journey | ❌ | Reminders are best-effort and documented as such. Keyboard pass by hand. |
| Linux | ✅ CI bundle | ✅ | ✅ CI (xvfb) | ❌ | Same as Windows. |
| WebAssembly | ✅ local `scripts/web-demo.sh build` + `check-web-demo.sh` at `27c4ded`; CI web demo check | ✅ demo isolation tests (H1) | n/a | ❌ not loaded in a browser | Browser click-through. Shortcuts deliberately not registered on web (C5). |

## Build artefacts

All built from integration commit `27c4ded`. None are committed to git, and none are signed, notarised or uploaded.

| Artefact | Location | Notes |
| --- | --- | --- |
| Wasm web demo | `~/Developer/mlc-overnight-builds/27c4ded/web-demo-wasm.tar.gz` | Local build; passes `check-web-demo.sh` |
| Android debug APK | `~/Developer/mlc-overnight-builds/27c4ded/platform-matrix-android-debug-apk/` | CI run 49376657521; GitHub copy expires 2026-12-17 |
| macOS debug .app, unsigned | `~/Developer/mlc-overnight-builds/27c4ded/platform-matrix-macos-debug-unsigned/` | CI, arm64 |
| iOS simulator .app | `~/Developer/mlc-overnight-builds/27c4ded/platform-matrix-ios-simulator/` | CI |
| Windows, unsigned | `~/Developer/mlc-overnight-builds/27c4ded/platform-matrix-windows-unsigned/` | CI |
| Linux bundle | `~/Developer/mlc-overnight-builds/27c4ded/platform-matrix-linux/` | CI |
| Screenshots | `~/Developer/mlc-overnight-builds/screenshots/{e1,e2,c2,c3,c4,c6}/` | Fictional data only |

> ⚠️ **Data safety.** These native builds open your **real** ledger. On first launch they upgrade it to **schema v5**. A single-file copy, `crm.sqlite.pre-v4-<time>Z.bak`, is made first, but released 1.1.2 cannot open a v5 database. To try them safely, run with `--dart-define=DEMO_MODE=true` (rebuild from the integration branch), or make a `.crmbackup` / JSON export first. The overnight run never opened your real ledger.

Local app builds tonight: **59**, counted per agent: A 15, B 11, C 17, D/H/integration 9, E 2, F/G 4, orchestrator 1 (Wasm). The CI runner builds are not counted.

## Remaining work

1. **iOS simulator integration test on CI (release-relevant until explained).**
   - On the integration branch, the CI iOS job builds and launches the app, but `flutter test` never connects to the app's VM service. It times out with no test output.
   - Main-based code passes the same workflow.
   - Locally, on Xcode 27.2 / iOS 27.2, all 6 core_journey tests pass on the integration code. So the app starts and works.
   - The failure shows up only on the CI runner (Xcode 16.4 / iOS 18.5). **Cause isolated to B3 (#108)**: its one `AppDelegate.swift` line `UNUserNotificationCenter.current().delegate = self …` (the setup `flutter_local_notifications` recommends) is enough on its own to make the main-based F1 head fail the same way. Tracked in **#125**.
   - Bisect: the F1 head passes (run 49396519519). The F1 head plus only the delegate line fails (run 49399593943, commit 1f2a867). A+B and A–D fail. The A-only and A+B instrumented reruns were cancelled before testing, so they are inconclusive.
   - Next steps (#125): read `sim-json.log` from run 49399593943's `diag-ios` artifact, then try setting the delegate in `didInitializeImplicitFlutterEngine`. This needs a CI iOS run to confirm. Reminders still need a device check either way.
   - Diagnostic branches `overnight/integration-diag-*` exist only for this. Each holds one "do not merge" workflow commit; delete them when done.
2. **Manual device testing**, per the platform matrix:
   - notification permission and tap-to-open (Android, iOS, macOS);
   - iPhone Duo open, tabletop and book postures (#113, #67);
   - iPad Split View;
   - desktop keyboard pass (macOS, Windows, Linux);
   - Wasm demo click-through.
3. **Real-data upgrade rehearsal.** Before releasing, copy a real `crm.sqlite`, then open the copy with a demo-mode-off build in a scratch container or a different user account. Confirm the v4→v5 upgrade, that the pre-migration copy is created, and the backup/restore round trip. This run deliberately never touched real data.
4. **Open follow-up issues:**
   - #93: backup encryption.
   - #91: stricter lints; best done after the stack merges, because it touches every file.
   - #92: localisation.
   - #113: open-Duo column and fold divider.
   - #43 and #44 epics: further reminder and backup slices.
   - #7: acceptance evidence.
   - Suggested by the agents, not yet filed:
     - meta-line icons at large text sizes;
     - labels on the icon-only rail between 840 and 937 px;
     - contrast checks for the editor dialog;
     - Cmd/Ctrl+1–4 hints on the rail.
5. **`release.yml`.** The Windows job likely needs `subosito/flutter-action` v2.24.0 (windows-latest no longer ships `unzip`), and the release workflows run no analyze or tests. I did not touch these, per the brief.
6. **Branch protection.** Require the `Flutter validation` checks once #98 is merged.
7. **Housekeeping.**
   - Delete the `overnight/*` branches after merging.
   - Delete the local worktrees under `~/Developer/mlc-overnight/wt/` (`git worktree remove`).
   - Delete the disposable simulators named `MLC-Overnight-*`.
   - Delete `~/Developer/mlc-overnight-builds/` once you've finished with the artefacts.


## Release recommendation

**Don't release yet. Merge the stack, then cut a beta.**

- **Code.** The code is in good shape:
  - every PR is Codex-clean on its latest commit and green in CI;
  - the integration branch passes 627 passed, 1 skipped tests;
  - the journey tests pass on macOS, Windows, Linux and Android (API 34 and 35).
- **Why not release directly:**
  1. The iOS CI integration run fails once B3's notification-delegate line is in (#125; see Remaining work #1). The app works on iOS 27.2 locally, but the CI evidence is missing for iOS 18.5.
  2. This release upgrades every user's database to schema v5, which the released 1.1.2 cannot open. The upgrade is protected by the automatic pre-migration copy and has tests from v1–v4 fixtures, but it should still be rehearsed on a copy of real data.
  3. The new notification paths need a check on a real device.
- **Suggested path:**
  1. Merge in the table's order.
  2. Rerun the platform matrix on `main` (after #98 the workflow is dispatchable there).
  3. Do the manual checks above.
  4. Bump to 1.2.0 with a dated CHANGELOG heading, per the milestone-release convention.
  5. Ship to TestFlight and the Play internal track before the stores.
- **Fix needed before release, now done:** #118 (Android multi-word search broken in 1.1.2) is the one user-facing bug found in the released app. #119 is small and independent, so it could be merged and released as a 1.1.3 hotfix on its own if you want that out sooner.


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
- A3 journey test (#106) used `databaseFactory` before initialising it on Linux/Windows and FTS5 on Android; fixed (72464b4), merged down A4–A6, Codex re-reviewed clean on all four.
- Integration branch `27c4ded`: all 24 PRs merged; 627 tests pass; matrix 49376657521 passes Linux, Windows, macOS, Android 34/35; iOS CI harness issue under investigation.
- Final artefacts collected at `27c4ded` (Wasm local; others from CI).
- iOS CI bisect: B3's notification-delegate line alone breaks the test tool's VM-service attach on the iOS 18.5 CI simulator (run 49399593943); filed #125. Not reproducible on iOS 27.2 locally.
