# Monorepo migration: state and remaining stages

Last updated: 2026-12-29. Paused by the user after stage 4. To go on, ask Claude: "Continue the monorepo migration from `docs/monorepo-migration.md`".

## Rules from the user

- Move files, do not rewrite them: only import addresses and configuration change. No renaming, refactoring or changes in behaviour.
- `supabase/` is not touched.
- Work in small stages. Before each, say what changes; after each, report the results. Stop at anything unexpected.
- The user chose option B on 2026-12-29: four apps and one shared package.
- Improvements come as a separate list, for approval.
- Nothing is pushed or merged without the user asking.

## Where things are

| Name | What it holds |
| --- | --- |
| tag `pre-monorepo` | The project before the migration; the same as `main` |
| branch `monorepo-migration` | Stages 1 to 4, finished |
| branch `monorepo-stage-5-wip` | One commit on top of stage 4: the customer app moved, not fully checked |

All of them are local; none is pushed.

## Stages

| Stage | Work | State |
| --- | --- | --- |
| 0 | Baseline and checkpoint | Done |
| 1 | Workspace root, project moved to `apps/admin` | Done, `3da926c` |
| 2 | `packages/boraq_shared` and `packages/boraq_test_support` | Done, `6d1736a` |
| 3 | `apps/super_admin` | Done, `5101bf1` |
| 4 | `apps/assistant` | Done, `5f44183` |
| 5 | `apps/customer` | Moved on `monorepo-stage-5-wip`; analysis and tests pass, builds not done |
| 6 | Documents and final checks | Not started |

Until stage 5 is merged in, the customer app is still built from `apps/admin`.

## Commands for now

Run `flutter pub get` once in the repository root. Run each app from its folder:

```
cd apps/admin        flutter run -d chrome
cd apps/super_admin  flutter run -d chrome -t lib/main_super_admin.dart
cd apps/assistant    flutter run --flavor assistant -t lib/main_assistant.dart
cd apps/admin        flutter run --flavor customer -t lib/main_customer.dart
```

After stage 5 the last one runs from `apps/customer`. Supabase commands run from the root, as before.

## Stage 5: what remains

Already on the branch: the customer code, tests and Android project in `apps/customer`; Android, `default-flavor` and the unused dependencies (`qr`, `mobile_scanner`, `url_launcher`, `shared_preferences`) removed from `apps/admin`.

1. Check that the working tree is clean, then: `git switch monorepo-migration`, `git merge --squash monorepo-stage-5-wip`, `flutter pub get`.
2. `apps/admin/android` may stay behind with generated files only (`.gradle`, `gradlew`, `local.properties`). Look inside, then delete it.
3. `python tools/monorepo/verify_src.py`
4. `bash tools/monorepo/check.sh`. Expected: 190 admin, 52 customer, 21 assistant, 21 super_admin and 25 shared tests, 309 in all; 88 database tests.
5. `bash tools/monorepo/build.sh apps/admin apps/super_admin apps/assistant apps/customer`
6. The customer APK should get smaller and hold 0 scanner files, because it no longer includes `mobile_scanner`. Its id, label and permissions must stay the same, without the camera. If scanner files remain, the workspace is leaking plugins between apps: stop and report.
7. Commit on `monorepo-migration`. Delete the wip branch only after the user agrees.

## Stage 6: documents and final checks

1. `.gitignore`: the `/apps/*/android/app/...` lines were set in stage 1; confirm that no generated file shows in `git status`.
2. `CLAUDE.md`: commands, architecture, test helpers, status, branches and next steps. Also correct what was already out of date: the repository has a remote, and the work is merged into `main`.
3. `README.md`, `docs/database.md`, `supabase/README.md` and `writing-block.md`: look for old paths and commands. A change inside `supabase/` needs the user's approval, and `verify_src.py` would report it.
4. Repeat every check of stage 5.
5. Open the demo versions of both web apps (`main_demo.dart`, `main_super_admin_demo.dart`) and look at them.
6. The user installs both APKs over the current ones and tries them.
7. Give the user the separate list of suggested improvements.
8. Ask whether to keep `tools/monorepo`, which is only needed for the migration.

## Checks

- `verify_src.py` compares every Dart file with the tag. It allows only import addresses to differ, and each must still reach the same file. Four expected exceptions: `design_date.dart` is new, and `assistant_app.dart`, `customer_app.dart` and `fake_dashboard_repository.dart` in the test helpers use it.
- `check.sh` runs the analysis and all tests; `build.sh` builds the four apps and compares the APKs with `tools/monorepo/baseline`. Logs go to `build/monorepo`.
- The computer has 16 GB of memory and nearly ran out when more ran at once. Keep the APK builds one at a time.
- Drive D had 6.3 GB free after the stage 4 builds. Old output in the `build` folders can be regenerated, but the root `build` also holds the user's older files: ask before deleting it.

Sizes in bytes:

| Build | Before | After stage 4 |
| --- | --- | --- |
| Dashboard, `main.dart.js` | 4,115,331 | 4,115,331 |
| Super Admin, `main.dart.js` | 3,433,600 | 3,433,269 |
| Assistant APK | 71,258,957 | 71,259,120 |
| Customer APK | 75,148,425 | 75,148,588 |

## Before any push

`supabase/setup/first_company.sql`, with the user's real details, is already on GitHub in `origin/main` and its history. The user was told on 2026-12-29 and has not yet decided what to do. Ask before pushing: cleaning the history rewrites it, so it is best done first.
