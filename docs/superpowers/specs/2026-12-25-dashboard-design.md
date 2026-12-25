# Boraq Company Dashboard Design

## Intent

Build the first company administration screen for Boraq as a Flutter Web dashboard. The `design ui ux/boraq_2` screen is the visual source of truth for this page; `boraq_3` and later screens remain the intended follow-on sequence.

## Goals

- Match the reference's Arabic-first RTL shell, navy sidebar, light canvas, KPI cards, weekly activity chart, activity feed, bookings table, and upcoming trip cards.
- Use a feature-based clean architecture: domain entities and repository contract, data implementation, and presentation widgets in separate areas.
- Display dashboard metrics required by the SRS: trips, bookings, passengers, revenue, and expenses, plus useful schedule and booking detail.
- Keep demo data behind a repository interface so a future Supabase implementation can replace it without moving UI concerns into the domain.
- Support desktop layout and responsive drawer/card/table behavior on smaller screens.

## Non-goals

- Implementing the other screens in this pass.
- Connecting Supabase or implementing authentication, booking actions, or live data.
- Building a real analytics or charting backend.

## Constraints and calls

- The current app is the generated Flutter counter app. The provided modular Flutter starter is reference material, not integrated project code.
- Follow the supplied palette, typography intent, RTL layout, spacing, and card treatment from the UI/UX files.
- Bundle IBM Plex Sans Arabic Regular, Medium, SemiBold, and Bold, plus IBM Plex Mono Medium, in `assets/fonts` and load them locally for offline rendering.
- The SRS specifies SYP only, while the database notes and screenshots contain USD. This dashboard follows the SRS and shows SYP only.
- Sample values must be visibly identified as demo data until a real repository is connected.
- Use Flutter Material widgets and a small custom chart; avoid adding a chart package.

## Approaches

- Copy the starter wholesale: quickest visual start, but couples placeholder content and screen composition and includes requirements conflicts.
- Build a reduced custom dashboard: smallest code surface, but loses the supplied screen's layout and UX.
- Adapt the reference within a clean architecture feature: preserves the selected UI while isolating data and keeping the scope to this first screen. This is the chosen approach.

## Dashboard structure

The dashboard has an RTL admin shell with a right navigation rail on desktop and drawer on narrow widths. The content starts with a greeting/date and primary trip action, followed by six KPIs (today's trips, active trips, bookings, passengers, revenue in SYP with today's expenses beneath it, available buses), a weekly trip chart and activity feed, recent bookings, and upcoming trips. Demo values live only in the data implementation; the signed-in session is a separate demo value in `lib/app`.

The sixth card is available buses, as in `boraq_2`. Expenses, required by SRS section 14, take the line where the mockup shows a USD amount. The chart total is computed from its bars (270), because the mockup's printed 264 does not match them. The mockup's live-update label is omitted until data is live.

## Open for later work

The database schema and SRS disagree about currency and some storage details. The dashboard uses the SRS currency rule; data integration should resolve the wider schema differences before connecting production queries.
