# Boraq Company Dashboard Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build the first Boraq company admin dashboard to match the `boraq_2` reference using Flutter and clean architecture.

**Architecture:** Keep app bootstrapping and the reusable RTL shell under `lib/app` and `lib/core`. Keep dashboard entities and the repository contract in `features/dashboard/domain`, the sample repository in `data`, and the complete dashboard UI in `presentation`. The sample repository is replaceable and all sample-only values stay outside widgets.

**Tech Stack:** Flutter Material 3, Dart, built-in localization, and a custom Flutter chart built from standard widgets.

**Spec:** `docs/superpowers/specs/2026-12-25-dashboard-design.md`; visual reference `C:\Users\AliHlyl\Desktop\Boraq System\design ui ux\boraq_2`.

## Global Constraints

- Dashboard data belongs to the authenticated company only; future data integration must respect company isolation.
- Version 1 currency is SYP only.
- The admin dashboard is a Flutter Web screen.
- Arabic is the primary language and layout direction is RTL.
- IBM Plex Sans Arabic weights 400, 600, and 700 are bundled under `assets/fonts`; dashboard rendering must not require Google Fonts network access.
- Do not add a chart dependency; keep demo data behind the repository interface.
- Do not implement later screens in this dashboard pass.

## Review Focus

- Narrow viewport: sidebar becomes a drawer and cards reflow without horizontal page overflow.
- Long Arabic labels and route names: text wraps or truncates without breaking card/table layout.
- Missing or failed dashboard data: loading, empty, and retryable error states remain legible in RTL.
- Mixed Arabic and Latin identifiers: booking references, bus plates, and 24-hour times retain readable ordering.
- Data-state semantics: pending, confirmed, cancelled, and failed states use distinguishable labels and colors.

---

## File Structure

- `lib/main.dart`: application entry point only.
- `lib/app/boraq_app.dart`: Material app, Arabic locale, RTL, theme, and dashboard composition.
- `lib/core/theme/boraq_theme.dart`: Boraq palette and component theme.
- `lib/core/widgets/boraq_admin_shell.dart`: responsive sidebar, top bar, and content frame.
- `lib/features/dashboard/domain/entities/dashboard_snapshot.dart`: immutable dashboard data entities.
- `lib/features/dashboard/domain/repositories/dashboard_repository.dart`: dashboard data contract.
- `lib/features/dashboard/domain/use_cases/load_dashboard.dart`: application use case.
- `lib/features/dashboard/data/repositories/demo_dashboard_repository.dart`: explicit demo snapshot implementation.
- `lib/features/dashboard/presentation/dashboard_screen.dart`: loads domain snapshot and lays out the page.
- `lib/features/dashboard/presentation/widgets/`: dashboard header, KPI cards, weekly chart, activity feed, recent bookings, and upcoming trips.
- `pubspec.yaml` and lockfile: declare Flutter localization support only if not already present.

### Task 1: App foundation and clean architecture boundary

**Files:**
- Modify: `lib/main.dart`
- Create: `lib/app/boraq_app.dart`
- Create: `lib/core/theme/boraq_theme.dart`
- Create: `lib/core/widgets/boraq_admin_shell.dart`
- Create: `lib/features/dashboard/domain/entities/dashboard_snapshot.dart`
- Create: `lib/features/dashboard/domain/repositories/dashboard_repository.dart`
- Create: `lib/features/dashboard/domain/use_cases/load_dashboard.dart`
- Create: `lib/features/dashboard/data/repositories/demo_dashboard_repository.dart`
- Modify: `pubspec.yaml` to declare local fonts and localization
- Create: `assets/fonts/IBMPlexSansArabic-Regular.ttf`
- Create: `assets/fonts/IBMPlexSansArabic-SemiBold.ttf`
- Create: `assets/fonts/IBMPlexSansArabic-Bold.ttf`
- Create: `assets/fonts/OFL.txt`
- Create: `assets/fonts/README.md`

**Interfaces:**
- `DashboardRepository.loadDashboard()` returns `Future<DashboardSnapshot>`.
- `LoadDashboard` accepts a `DashboardRepository` and exposes `call()` returning `Future<DashboardSnapshot>`.
- `DashboardSnapshot` contains KPI values, weekly trip points, activity entries, recent bookings, and upcoming trips.

- [ ] Replace the generated counter bootstrap with `runApp(const BoraqApp())`.
- [ ] Configure Arabic locale, RTL direction, Material 3, and the reference palette.
- [ ] Implement the responsive shell: 260px desktop right rail, drawer below 1024px, top bar, title/breadcrumb, notifications affordance, and profile controls.
- [ ] Define immutable domain entities and the repository/use-case interfaces with no Flutter imports.
- [ ] Implement a demo repository using SYP-only values and explicit sample records.
- [ ] Configure the app to use the bundled Arabic font weights and verify the pubspec references each local file.

### Task 2: Dashboard sections and responsive presentation

**Files:**
- Create: `lib/features/dashboard/presentation/dashboard_screen.dart`
- Create: `lib/features/dashboard/presentation/widgets/dashboard_header.dart`
- Create: `lib/features/dashboard/presentation/widgets/dashboard_kpi_grid.dart`
- Create: `lib/features/dashboard/presentation/widgets/weekly_trips_chart.dart`
- Create: `lib/features/dashboard/presentation/widgets/recent_activity_card.dart`
- Create: `lib/features/dashboard/presentation/widgets/recent_bookings_table.dart`
- Create: `lib/features/dashboard/presentation/widgets/upcoming_trips_section.dart`

**Interfaces:**
- `DashboardScreen` accepts a `LoadDashboard` use case.
- Each presentation widget receives only the relevant immutable entity/value data.

- [ ] Load the snapshot through the use case and add loading, empty, and retryable error states.
- [ ] Implement the header and six KPI cards with SYP revenue/expense values.
- [ ] Draw the weekly trips chart with built-in widgets and accessible labels.
- [ ] Render activity feed, recent bookings, and upcoming trips using the reference's hierarchy and status colors.
- [ ] Keep the page RTL, adapt grids for desktop/tablet/mobile widths, and prevent content overflow on narrow screens.
- [ ] Show a clear demo-data marker until a live repository is connected.

### Task 3: Connect dashboard and review the first screen

**Files:**
- Modify: `lib/app/boraq_app.dart`
- Modify dashboard presentation files only if layout adjustments are needed

- [ ] Wire `DashboardScreen` to `LoadDashboard(DemoDashboardRepository())` at the app composition boundary.
- [ ] Compare the visible hierarchy, palette, and spacing against `boraq_2/screen.png` at desktop width.
- [ ] Review tablet and mobile breakpoints, RTL ordering, status labels, and demo-data labeling.
- [ ] Leave the other screens untouched; `boraq_3` is the next separately scoped screen.
