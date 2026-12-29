# Monorepo migration

Last updated: 2026-12-29. All stages are done on the local branch `monorepo-migration`.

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
| branch `monorepo-migration` | The finished monorepo |
| branch `monorepo-stage-5-wip` | Stage 5 before its builds were checked; no longer needed |

All of them are local; none is pushed.

## Stages

| Stage | Work | State |
| --- | --- | --- |
| 0 | Baseline and checkpoint | Done |
| 1 | Workspace root, project moved to `apps/admin` | Done, `3da926c` |
| 2 | `packages/boraq_shared` and `packages/boraq_test_support` | Done, `6d1736a` |
| 3 | `apps/super_admin` | Done, `5101bf1` |
| 4 | `apps/assistant` | Done, `5f44183` |
| 5 | `apps/customer` | Done |
| 6 | Documents, formatting and final checks | Done |

The commands for each app are in `CLAUDE.md`.

## What differs from before

- Import addresses, and the blank lines and line breaks that the formatter wants around them.
- The user renamed the entry files `main_super_admin.dart`, `main_assistant.dart` and `main_customer.dart` to `main.dart`, so each app runs without `-t`. The demo entry files keep their names.
- The test date `designDate` has its own file in `boraq_test_support`.
- The customer APK is about 16 MB smaller, because it no longer includes the ticket scanner. It also lost the permission `ACCESS_NETWORK_STATE`, which came only from a Google library inside the scanner; none of the customer app's plugins use it. `compare_apks.sh` therefore still reports that one line.

## Still to be done by the user

1. Install both APKs over the current ones and try them on the phone.
2. Decide about `first_company.sql` (below) before any push.
3. Decide when to merge into `main`, and whether to keep `tools/monorepo` and the wip branch.

## Suggested improvements, none of them done

1. **Super Admin web page:** `web/` is a copy of the dashboard's, so the browser shows the dashboard's title and description. Give it its own.
2. **Files used by one app:** eight files in `boraq_shared/lib/core` serve one app only: `current_company`, `percent`, `boraq_date_time_field`, `boraq_switch_field`, `boraq_period`, `boraq_period_menu` and `boraq_select_menu` (dashboard), and `boraq_note` (customer). They could move there.
3. **Unused dependencies:** no code uses `cupertino_icons` or imports `flutter_localizations` directly. Check, then remove.
4. **Package name:** the dashboard is still called `boraq_project`; `boraq_admin` would match the others.
5. **Android namespace:** the customer app's internal namespace is still `com.boraq.assistant`. Its published id is right, so this is tidiness only.
6. **Unused platforms:** `apps/admin` holds iOS, macOS, Linux and Windows folders that no app uses.
7. **Tracked local files:** nine files in `supabase/.temp` are in Git although `.gitignore` excludes them.
8. **Automatic checks:** run the analysis and tests on GitHub for every push.
9. **Release signing:** both Android apps still use the test key.

## Checks

- `verify_src.py` compares every Dart file with the tag. It allows only import addresses and the layout of import lines to differ, and each must still reach the same file. Four expected exceptions: `design_date.dart` is new, and `assistant_app.dart`, `customer_app.dart` and `fake_dashboard_repository.dart` in the test helpers use it.
- `check.sh` runs the analysis and all tests; `build.sh ADMIN SUPER_ADMIN ASSISTANT CUSTOMER` (the four app folders) builds the apps and compares the APKs with `tools/monorepo/baseline`. Logs go to `build/monorepo`.
- The computer has 16 GB of memory and nearly ran out when more ran at once. Keep the APK builds one at a time.
- Drive D had 6.3 GB free after the stage 4 builds. Old output in the `build` folders can be regenerated, but the root `build` also holds the user's older files: ask before deleting it.

Sizes in bytes:

| Build | Before | After |
| --- | --- | --- |
| Dashboard, `main.dart.js` | 4,115,331 | 4,115,000 |
| Super Admin, `main.dart.js` | 3,433,600 | 3,433,269 |
| Assistant APK | 71,258,957 | 71,259,120 |
| Customer APK | 75,148,425 | 59,040,261 |

## Before any push

`supabase/setup/first_company.sql`, with the user's real details, is already on GitHub in `origin/main` and its history. The user was told on 2026-12-29 and has not yet decided what to do. Ask before pushing: cleaning the history rewrites it, so it is best done first.
